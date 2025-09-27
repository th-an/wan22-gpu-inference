# Wan 2.2 Deployment Guide

This comprehensive guide walks you through deploying the Wan 2.2 T2V-A14B model on Thunder Compute infrastructure.

## Prerequisites

- Thunder Compute account with API access
- Local development environment (macOS/Linux/Windows)
- Basic familiarity with command line operations

## Phase 1: Local Preparation (Offline)

### 1.1 Environment Setup

**Install Thunder Compute CLI:**
```bash
# Download and install tnr CLI
curl -L https://download.thundercompute.com/cli/latest/tnr-macos -o tnr
chmod +x tnr
sudo mv tnr /usr/local/bin/
```

**Authenticate:**
```bash
tnr login
# Enter your API token from Thunder Compute dashboard
```

**Clone this repository:**
```bash
git clone https://github.com/yourusername/wan22-deployment.git
cd wan22-deployment
```

### 1.2 Local Development Testing

**Test Gradio Interface Locally:**
```bash
# Create virtual environment for local testing
python3 -m venv local-test
source local-test/bin/activate

# Install minimal dependencies for UI testing
pip install gradio psutil

# Test the UI (without model backend)
python app.py
```

The web interface should be accessible at `http://localhost:7860` for UI validation.

## Phase 2: Instance Provisioning (Online - Low Cost)

### 2.1 Create Thunder Compute Instance

**Option 1: Automated Deployment**
```bash
cd scripts
chmod +x deploy.sh
./deploy.sh
```

**Option 2: Manual Deployment**
```bash
# Create instance
tnr create --gpu a100xl --disk 100 --name wan22-a14b-deployment

# Get instance ID
tnr list

# Connect to instance
tnr connect <instance-id>
```

### 2.2 Basic Environment Setup

```bash
# On the Thunder Compute instance
sudo apt-get update
sudo apt-get install -y python3-pip git curl

# Clone Wan 2.2 repository
git clone https://github.com/Wan-Video/Wan2.2.git
cd Wan2.2

# Create virtual environment
python3 -m venv venv
source venv/bin/activate
```

## Phase 3: Model Deployment (Online - High Cost)

### 3.1 Install Dependencies

```bash
# Install PyTorch with CUDA support
pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu121

# Install model requirements
pip install -r requirements.txt
pip install "huggingface_hub[cli]"
```

### 3.2 Download Model Weights

```bash
# Download the A14B model (this will take significant time - 80GB+)
huggingface-cli download Wan-AI/Wan2.2-T2V-A14B --local-dir ./Wan2.2-T2V-A14B
```

### 3.3 Initial Model Validation

```bash
# Test model with a simple prompt
python generate.py \
    --task t2v-a14B \
    --size 1280*720 \
    --ckpt_dir ./Wan2.2-T2V-A14B \
    --prompt "A photorealistic cinematic shot of a majestic eagle soaring over a snow-capped mountain range at sunrise"
```

## Phase 4: Web Interface Deployment (Online - Medium Cost)

### 4.1 Deploy Web Application

```bash
# Upload your customized app.py from local development
# Update paths in app.py to match instance structure

# Install Gradio
pip install gradio psutil

# Update WAN_REPO_PATH in app.py to /root/Wan2.2
# Update T2V_MODEL_PATH accordingly
```

### 4.2 Launch Web Interface

```bash
# Start the web application
python /root/app.py
```

The interface should be accessible on port 7860.

## Phase 5: Production Deployment (Online - Ongoing)

### 5.1 Containerization

```bash
# Build Docker image (optional)
docker build -t wan22-app .

# Run with GPU support
docker run -d -p 7860:7860 \
    -v /root/Wan2.2:/app/Wan2.2 \
    --gpus all \
    --name wan22-container \
    wan22-app
```

### 5.2 Public Access with Cloudflare Tunnel

```bash
# Install cloudflared
curl -L https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64 -o cloudflared
chmod +x cloudflared
sudo mv cloudflared /usr/local/bin/

# Authenticate
cloudflared tunnel login

# Create tunnel
cloudflared tunnel --url http://localhost:7860
```

## Cost Optimization Strategies

### Development vs Production
- Use smaller instances for development/testing
- Create snapshots after successful phases
- Schedule instance shutdown during inactive periods

### Batch Processing
- Complete multiple generations in batches
- Use instance scheduling to minimize uptime
- Consider spot instances for non-critical workloads

## Troubleshooting

### Common Issues

**GPU Memory Errors:**
```bash
# Check GPU memory usage
nvidia-smi

# Enable model offloading if needed
python generate.py --offload_model True --convert_model_dtype --t5_cpu
```

**Network Timeouts:**
```bash
# For large model downloads, use screen/tmux
screen -S model-download
huggingface-cli download Wan-AI/Wan2.2-T2V-A14B --local-dir ./Wan2.2-T2V-A14B
```

**Gradio Interface Issues:**
```bash
# Check if port is accessible
curl http://localhost:7860

# View application logs
tail -f /var/log/gradio.log
```

### Performance Optimization

**Multi-GPU Setup:**
```bash
# Install xfuser for multi-GPU inference
pip install "xfuser>=0.4.1"

# Run with multiple GPUs
torchrun --nproc_per_node=8 generate.py \
    --task t2v-a14B \
    --size 1280*720 \
    --ckpt_dir ./Wan2.2-T2V-A14B \
    --dit_fsdp \
    --t5_fsdp \
    --prompt "Your prompt here"
```

## Security Considerations

- Use environment variables for sensitive configurations
- Implement rate limiting for public access
- Regular security updates for system packages
- Monitor resource usage and costs

## Monitoring and Maintenance

```bash
# Monitor GPU usage
watch -n 1 nvidia-smi

# Check disk usage
df -h

# Monitor application logs
journalctl -u gradio-app -f
```

For additional support, refer to the [troubleshooting guide](troubleshooting.md) or create an issue in the repository.