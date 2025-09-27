#!/bin/bash
# Deployment script for Wan 2.2 on Thunder Compute

set -e  # Exit on any error

echo "🚀 Starting Wan 2.2 Deployment on Thunder Compute"

# Configuration
INSTANCE_NAME="wan22-a14b-deployment"
GPU_TYPE="a100xl"
DISK_SIZE="100"
WAN_REPO_URL="https://github.com/Wan-Video/Wan2.2.git"
MODEL_NAME="Wan-AI/Wan2.2-T2V-A14B"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

print_status() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if tnr CLI is available
if ! command -v tnr &> /dev/null; then
    print_error "Thunder Compute CLI (tnr) not found. Please install it first."
    exit 1
fi

# Step 1: Create Thunder Compute instance
print_status "Creating Thunder Compute instance..."
tnr create --gpu $GPU_TYPE --disk $DISK_SIZE --name $INSTANCE_NAME

# Get instance ID
INSTANCE_ID=$(tnr list | grep $INSTANCE_NAME | awk '{print $1}')
print_status "Instance created with ID: $INSTANCE_ID"

# Step 2: Wait for instance to be ready
print_status "Waiting for instance to be ready..."
while true; do
    STATUS=$(tnr status $INSTANCE_ID | grep "Status:" | awk '{print $2}')
    if [ "$STATUS" = "running" ]; then
        break
    fi
    echo "Instance status: $STATUS. Waiting..."
    sleep 30
done

print_status "Instance is ready!"

# Step 3: Setup environment on the instance
print_status "Setting up environment on the instance..."

# Create setup script
cat > /tmp/setup_wan22.sh << 'EOF'
#!/bin/bash
set -e

echo "Setting up Wan 2.2 environment..."

# Update system
sudo apt-get update
sudo apt-get install -y python3-pip git curl

# Clone Wan 2.2 repository
git clone https://github.com/Wan-Video/Wan2.2.git
cd Wan2.2

# Create virtual environment
python3 -m venv venv
source venv/bin/activate

# Install PyTorch with CUDA support
pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu121

# Install requirements
pip install -r requirements.txt
pip install "huggingface_hub[cli]"

# Download model weights
huggingface-cli download Wan-AI/Wan2.2-T2V-A14B --local-dir ./Wan2.2-T2V-A14B

echo "Setup completed successfully!"
EOF

# Upload and execute setup script
print_status "Uploading setup script..."
tnr upload $INSTANCE_ID /tmp/setup_wan22.sh /tmp/setup_wan22.sh
tnr exec $INSTANCE_ID "chmod +x /tmp/setup_wan22.sh && /tmp/setup_wan22.sh"

# Step 4: Upload application files
print_status "Uploading application files..."
tnr upload $INSTANCE_ID ../app.py /root/app.py
tnr upload $INSTANCE_ID ../requirements.txt /root/requirements.txt

# Step 5: Install additional dependencies for web app
print_status "Installing web application dependencies..."
tnr exec $INSTANCE_ID "cd /root && source Wan2.2/venv/bin/activate && pip install gradio psutil"

# Step 6: Run initial test
print_status "Running initial model test..."
tnr exec $INSTANCE_ID 'cd /root/Wan2.2 && source venv/bin/activate && python generate.py --task t2v-a14B --size 1280*720 --ckpt_dir ./Wan2.2-T2V-A14B --prompt "A test video of a cat walking"'

print_status "✅ Deployment completed successfully!"
print_status "Instance ID: $INSTANCE_ID"
print_status "To connect: tnr connect $INSTANCE_ID"
print_status "To start web app: cd /root && source Wan2.2/venv/bin/activate && python app.py"

# Clean up temp files
rm /tmp/setup_wan22.sh

echo -e "${GREEN}🎉 Wan 2.2 is ready to use!${NC}"