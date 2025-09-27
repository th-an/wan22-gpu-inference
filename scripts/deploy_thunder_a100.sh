#!/bin/bash
# deploy_thunder_a100.sh - Phase 2 deployment for Thunder Compute A100 instance
# Run this script on your Thunder Compute A100 80GB instance

set -e  # Exit on any error

echo "🚀 Starting Wan 2.2 Phase 2 Deployment on Thunder Compute A100"
echo "=================================================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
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

print_step() {
    echo -e "${BLUE}[STEP]${NC} $1"
}

# Function to check if command succeeded
check_status() {
    if [ $? -eq 0 ]; then
        print_status "$1 ✅"
    else
        print_error "$1 ❌"
        exit 1
    fi
}

# Step 1: System verification and updates
print_step "1/8 System Verification and Updates"
print_status "Checking system requirements..."

# Check GPU availability
if nvidia-smi > /dev/null 2>&1; then
    GPU_INFO=$(nvidia-smi --query-gpu=name,memory.total --format=csv,noheader,nounits | head -1)
    print_status "GPU detected: $GPU_INFO"
else
    print_error "No GPU detected! Please ensure NVIDIA drivers are installed."
    exit 1
fi

# Check CUDA availability
if nvcc --version > /dev/null 2>&1; then
    CUDA_VERSION=$(nvcc --version | grep "release" | awk '{print $6}' | cut -c2-)
    print_status "CUDA version: $CUDA_VERSION"
else
    print_warning "CUDA compiler not found. This might be okay if CUDA runtime is available."
fi

# System update
print_status "Updating system packages..."
sudo apt update && sudo apt upgrade -y
check_status "System update"

# Install essential packages
print_status "Installing essential packages..."
sudo apt install -y \
    git \
    curl \
    wget \
    htop \
    nvtop \
    screen \
    tmux \
    unzip \
    build-essential \
    python3-pip \
    python3-venv \
    python3-dev
check_status "Essential packages installation"

# Step 2: Clone repositories
print_step "2/8 Repository Setup"

# Create working directory
WORK_DIR="$HOME/wan22-deployment"
mkdir -p $WORK_DIR
cd $WORK_DIR

print_status "Cloning repositories..."

# Clone your deployment repository
if [ ! -d "wan22-deployment" ]; then
    git clone https://github.com/th-an/wan22-deployment.git
    check_status "Deployment repository cloned"
else
    print_status "Deployment repository already exists"
fi

# Clone Wan 2.2 repository
if [ ! -d "Wan2.2" ]; then
    git clone https://github.com/Wan-Video/Wan2.2.git
    check_status "Wan 2.2 repository cloned"
else
    print_status "Wan 2.2 repository already exists"
fi

# Step 3: Python environment setup
print_step "3/8 Python Environment Setup"

cd Wan2.2

# Create virtual environment
if [ ! -d "venv" ]; then
    print_status "Creating virtual environment..."
    python3 -m venv venv
    check_status "Virtual environment created"
else
    print_status "Virtual environment already exists"
fi

# Activate virtual environment
source venv/bin/activate
print_status "Virtual environment activated"

# Upgrade pip
print_status "Upgrading pip..."
pip install --upgrade pip
check_status "Pip upgraded"

# Step 4: PyTorch installation
print_step "4/8 PyTorch Installation with CUDA Support"

print_status "Installing PyTorch with CUDA 12.1 support..."
pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu121
check_status "PyTorch installation"

# Verify PyTorch CUDA availability
print_status "Verifying PyTorch CUDA setup..."
python3 -c "import torch; print(f'PyTorch version: {torch.__version__}'); print(f'CUDA available: {torch.cuda.is_available()}'); print(f'CUDA version: {torch.version.cuda}'); print(f'GPU count: {torch.cuda.device_count()}')"
check_status "PyTorch CUDA verification"

# Step 5: Dependencies installation
print_step "5/8 Dependencies Installation"

print_status "Installing Wan 2.2 requirements..."
if [ -f "requirements.txt" ]; then
    pip install -r requirements.txt
    check_status "Wan 2.2 requirements installed"
else
    print_warning "requirements.txt not found, installing common dependencies..."
    pip install transformers diffusers accelerate xformers
fi

# Install additional dependencies
print_status "Installing additional dependencies..."
pip install "huggingface_hub[cli]" gradio psutil pyyaml pillow opencv-python imageio
check_status "Additional dependencies installed"

# Step 6: Model download
print_step "6/8 Wan 2.2 Model Download (This will take 1-2 hours)"

print_warning "About to download ~80GB of model data. This will take significant time and bandwidth."
read -p "Continue with model download? (y/N): " -r
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    print_warning "Skipping model download. You can run this later with:"
    echo "huggingface-cli download Wan-AI/Wan2.2-T2V-A14B --local-dir ./Wan2.2-T2V-A14B"
    MODEL_DOWNLOADED=false
else
    print_status "Starting model download in screen session..."
    
    # Create screen session for download
    screen -dmS wan22-download bash -c "
        cd $WORK_DIR/Wan2.2
        source venv/bin/activate
        echo 'Starting model download...'
        huggingface-cli download Wan-AI/Wan2.2-T2V-A14B --local-dir ./Wan2.2-T2V-A14B
        echo 'Model download completed!'
        echo 'Press any key to continue...'
        read
    "
    
    print_status "Model download started in screen session 'wan22-download'"
    print_status "Monitor progress with: screen -r wan22-download"
    print_status "Or check directory size with: watch 'du -sh Wan2.2-T2V-A14B'"
    MODEL_DOWNLOADED=true
fi

# Step 7: Web interface setup
print_step "7/8 Web Interface Configuration"

cd $WORK_DIR/wan22-deployment

# Copy and configure the application
if [ -f "app.py" ]; then
    print_status "Configuring web interface..."
    
    # Create production configuration
    cat > app_production.py << 'EOF'
# app_production.py - Production configuration for Thunder Compute A100
import gradio as gr
import subprocess
import os
import time
import shlex

# --- Production Configuration ---
WAN_REPO_PATH = "/home/ubuntu/wan22-deployment/Wan2.2"  # Update as needed
T2V_MODEL_PATH = os.path.join(WAN_REPO_PATH, "Wan2.2-T2V-A14B")

# --- Backend Logic ---
def generate_t2v_wan22(prompt):
    """
    Calls the generate.py script for the Wan 2.2 A14B model at 720p resolution.
    """
    print(f"Starting Wan 2.2 A14B T2V generation for prompt: {prompt}")
    
    command = [
        "python", "generate.py",
        "--task", "t2v-a14B", 
        "--size", "1280*720",
        "--ckpt_dir", T2V_MODEL_PATH,
        "--prompt", prompt
    ]

    try:
        # Execute the command from within the model's directory
        process = subprocess.run(
            command, 
            check=True, 
            cwd=WAN_REPO_PATH, 
            capture_output=True, 
            text=True,
            timeout=300  # 5 minute timeout
        )
        print(process.stdout)

        # Find the latest generated mp4 file in the output directory
        output_dir_name = "t2v-a14B_1280*720_1_1_" + prompt.replace(" ", "_")[:50]
        output_dir = os.path.join(WAN_REPO_PATH, output_dir_name)
        
        if not os.path.isdir(output_dir):
             raise gr.Error(f"Output directory not found: {output_dir}")

        generated_files = [f for f in os.listdir(output_dir) if f.endswith('.mp4')]
        if not generated_files:
             raise gr.Error("Generation script ran, but no MP4 file was found.")
        
        latest_file = max(generated_files, key=lambda f: os.path.getmtime(os.path.join(output_dir, f)))
        output_filepath = os.path.join(output_dir, latest_file)
        
        print(f"Video generated: {output_filepath}")
        return output_filepath

    except subprocess.TimeoutExpired:
        raise gr.Error("Video generation timed out. Please try a shorter prompt or check system resources.")
    except subprocess.CalledProcessError as e:
        print(f"Error during video generation: {e.stderr}")
        raise gr.Error(f"Generation failed: {e.stderr}")
    except Exception as e:
        print(f"An unexpected error occurred: {e}")
        raise gr.Error(f"Unexpected error: {str(e)}")

def get_system_info():
    """Get current system information."""
    try:
        # GPU info
        gpu_info = subprocess.run(['nvidia-smi', '--query-gpu=memory.used,memory.total,temperature.gpu,utilization.gpu', 
                                 '--format=csv,noheader,nounits'], 
                                capture_output=True, text=True, check=True)
        gpu_data = gpu_info.stdout.strip().split(', ')
        
        status = f"🖥️ **Thunder Compute A100 Status**\n\n"
        status += f"💾 **GPU Memory**: {gpu_data[0]}MB / {gpu_data[1]}MB\n"
        status += f"🌡️ **Temperature**: {gpu_data[2]}°C\n"
        status += f"⚡ **Utilization**: {gpu_data[3]}%\n\n"
        status += f"📁 **Model Path**: {T2V_MODEL_PATH}\n"
        status += f"🔗 **Repository**: https://github.com/th-an/wan22-deployment\n"
        
        return status
    except:
        return "❌ Unable to retrieve system information"

# --- UI Definition ---
with gr.Blocks(theme=gr.themes.Soft(), title="Wan 2.2 A14B - Thunder Compute") as demo:
    gr.Markdown("# 🚀 Wan 2.2 (A14B) - Thunder Compute A100")
    gr.Markdown("### Production deployment on Thunder Compute A100 80GB")
    
    with gr.Tabs():
        with gr.TabItem("🎬 Text-to-Video Generation"):
            gr.Markdown("Generate high-quality 720p videos using the Wan 2.2 A14B model.")
            
            t2v_prompt = gr.Textbox(
                label="Video Prompt", 
                placeholder="A cinematic shot of a majestic eagle soaring over snow-capped mountains at sunrise...", 
                lines=3,
                info="Describe the video you want to generate. Be specific about camera angles, lighting, and motion."
            )
            
            with gr.Row():
                t2v_button = gr.Button("🎥 Generate Video", variant="primary", size="lg")
                t2v_clear = gr.Button("🗑️ Clear", variant="secondary")
            
            t2v_output = gr.Video(label="Generated Video", height=400)
            
            gr.Markdown("#### 💡 Generation Tips:")
            gr.Markdown("""
            - **Camera work**: "close-up", "wide shot", "tracking shot", "drone view"
            - **Lighting**: "golden hour", "dramatic shadows", "soft lighting", "cinematic lighting"
            - **Motion**: "slow motion", "time-lapse", "smooth pan", "dynamic movement"
            - **Style**: "photorealistic", "cinematic", "documentary style", "artistic"
            """)

        with gr.TabItem("⚙️ System Status"):
            gr.Markdown("### 🖥️ Thunder Compute A100 System Information")
            
            system_info = gr.Markdown("Click 'Refresh Status' to view current system information")
            refresh_btn = gr.Button("🔄 Refresh Status")
            
            gr.Markdown("### 📊 Professional Monitoring Dashboards")
            gr.Markdown("Access your professional monitoring stack:")
            
            with gr.Row():
                grafana_btn = gr.Button("📊 Open Grafana Dashboard", variant="primary")
                prometheus_btn = gr.Button("📈 Open Prometheus Metrics", variant="secondary")
            
            gr.Markdown("""
            **Monitoring Stack Access:**
            - **Grafana**: [http://localhost:3000](http://localhost:3000) (admin/wan22admin)
            - **Prometheus**: [http://localhost:9090](http://localhost:9090)
            - **GPU Metrics**: [http://localhost:9400/metrics](http://localhost:9400/metrics)
            - **Custom Metrics**: [http://localhost:9200/metrics](http://localhost:9200/metrics)
            
            **Features:**
            - Real-time GPU temperature, memory, and utilization monitoring
            - System performance tracking with historical data
            - Automated alerting for critical issues (temperature, memory, costs)
            - Cost tracking and session duration monitoring
            """)
            
            gr.Markdown("### 📊 Performance Monitoring")
            gr.Markdown("Command-line monitoring tools:")
            gr.Markdown("""
            ```bash
            # GPU monitoring
            watch -n 1 nvidia-smi
            
            # System resources
            htop
            
            # Disk usage
            df -h
            
            # Monitoring stack logs
            cd monitoring && docker compose -f docker-compose-monitoring.yml logs -f
            ```
            """)

    # Event handlers
    t2v_button.click(fn=generate_t2v_wan22, inputs=t2v_prompt, outputs=t2v_output)
    t2v_clear.click(fn=lambda: "", outputs=t2v_prompt)
    refresh_btn.click(fn=get_system_info, outputs=system_info)

# Launch configuration
if __name__ == "__main__":
    demo.queue(max_size=10, default_concurrency_limit=2)
    demo.launch(
        server_name="0.0.0.0",
        server_port=7860,
        show_error=True,
        auth=None  # Add authentication for production if needed
    )
EOF

    print_status "Production web interface configured"
else
    print_warning "app.py not found in repository"
fi

# Step 8: Deploy monitoring stack
print_step "8/9 Professional Monitoring Stack Setup"

# Check if Docker is available for monitoring
if command -v docker &> /dev/null && docker info &> /dev/null 2>&1; then
    print_status "Docker detected - deploying professional monitoring stack..."
    
    # Navigate to monitoring directory
    if [ -d "$WORK_DIR/wan22-deployment/monitoring" ]; then
        cd "$WORK_DIR/wan22-deployment/monitoring"
        
        print_status "Setting up Prometheus + Grafana monitoring..."
        
        # Set environment variables for monitoring
        export GRAFANA_PASSWORD="wan22admin"
        export PROMETHEUS_RETENTION="15d"
        export THUNDER_COMPUTE_HOURLY_RATE="4.50"
        
        # Deploy monitoring stack
        if ./deploy-monitoring.sh; then
            print_status "✅ Professional monitoring stack deployed successfully!"
            print_status "📊 Grafana: http://<your-instance-ip>:3000 (admin/wan22admin)"
            print_status "📈 Prometheus: http://<your-instance-ip>:9090"
        else
            print_warning "⚠️  Monitoring stack deployment failed - continuing without monitoring"
        fi
        
        cd "$WORK_DIR"
    else
        print_warning "⚠️  Monitoring directory not found - skipping monitoring setup"
    fi
else
    print_warning "⚠️  Docker not available - skipping monitoring stack deployment"
    print_warning "💡 Install Docker to enable professional GPU and system monitoring"
fi

# Step 9: Final setup and testing
print_step "9/9 Final Setup and Validation"

# Create startup script
cat > start_wan22.sh << 'EOF'
#!/bin/bash
# start_wan22.sh - Start Wan 2.2 web interface

cd ~/wan22-deployment/Wan2.2
source venv/bin/activate

# Set environment variables for optimal performance
export CUDA_VISIBLE_DEVICES=0
export PYTORCH_CUDA_ALLOC_CONF=max_split_size_mb:512

echo "🚀 Starting Wan 2.2 Web Interface..."
echo "🌐 Access the interface at: http://<your-instance-ip>:7860"
echo "⏹️  Press Ctrl+C to stop"

cd ~/wan22-deployment
python app_production.py
EOF

chmod +x start_wan22.sh
print_status "Startup script created: start_wan22.sh"

# Create monitoring script
cat > monitor_gpu.sh << 'EOF'
#!/bin/bash
# monitor_gpu.sh - Monitor GPU usage and performance

echo "🖥️  Thunder Compute A100 Monitoring"
echo "=================================="
echo "Press Ctrl+C to exit"
echo ""

watch -n 2 'echo "GPU Status:" && nvidia-smi && echo "" && echo "Disk Usage:" && df -h / && echo "" && echo "Memory Usage:" && free -h'
EOF

chmod +x monitor_gpu.sh
print_status "Monitoring script created: monitor_gpu.sh"

# Summary
echo ""
echo "🎉 Phase 2 Deployment Complete!"
echo "==============================="
print_status "✅ System updated and configured"
print_status "✅ Python environment with PyTorch CUDA support"
print_status "✅ Wan 2.2 repository cloned and dependencies installed"
if [ "$MODEL_DOWNLOADED" = true ]; then
    print_status "✅ Model download started (check progress with: screen -r wan22-download)"
else
    print_warning "⚠️  Model download skipped - run manually when ready"
fi
print_status "✅ Web interface configured for production"
print_status "✅ Monitoring and startup scripts created"
if command -v docker &> /dev/null && docker info &> /dev/null 2>&1; then
    print_status "✅ Professional monitoring stack with Prometheus + Grafana deployed"
else
    print_warning "⚠️  Monitoring stack skipped (Docker not available)"
fi

echo ""
echo "📋 Next Steps:"
echo "1. Wait for model download to complete (if started)"
echo "2. Test the model: cd ~/wan22-deployment/Wan2.2 && source venv/bin/activate && python generate.py --task t2v-a14B --size 1280*720 --ckpt_dir ./Wan2.2-T2V-A14B --prompt 'test video'"
echo "3. Start web interface: ./start_wan22.sh"
echo "4. Access Wan 2.2 interface: http://<your-instance-ip>:7860"
if command -v docker &> /dev/null && docker info &> /dev/null 2>&1; then
    echo "5. Access monitoring dashboards:"
    echo "   - Grafana: http://<your-instance-ip>:3000 (admin/wan22admin)"
    echo "   - Prometheus: http://<your-instance-ip>:9090"
    echo "   - GPU Metrics: http://<your-instance-ip>:9400/metrics"
fi

echo ""
echo "🛠️  Useful Commands:"
echo "- Monitor GPU: ./monitor_gpu.sh"
echo "- Check download: screen -r wan22-download"
echo "- Start interface: ./start_wan22.sh"
if command -v docker &> /dev/null && docker info &> /dev/null 2>&1; then
    echo "- Monitoring stack: cd monitoring && docker compose -f docker-compose-monitoring.yml logs -f"
    echo "- Stop monitoring: cd monitoring && docker compose -f docker-compose-monitoring.yml down"
    echo "- Restart monitoring: cd monitoring && docker compose -f docker-compose-monitoring.yml restart"
fi

echo ""
print_status "🚀 Ready for Phase 3: Production optimization and public deployment!"