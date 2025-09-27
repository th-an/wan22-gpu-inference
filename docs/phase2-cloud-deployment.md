# Phase 2: Cloud Infrastructure & Deployment

This guide provides comprehensive documentation for Phase 2 of the Wan 2.2 deployment project - moving from local development to cloud-based GPU infrastructure.

## Overview

Phase 2 focuses on:
- Setting up high-performance GPU cloud infrastructure
- Installing and configuring the Wan 2.2 model environment
- Preparing for production deployment with proper monitoring and optimization

## Prerequisites

Before starting Phase 2, ensure you have completed:
- ✅ Phase 1: Local development environment setup
- ✅ GitHub repository with all project files
- ✅ Local UI testing and Docker validation
- ✅ Basic understanding of cloud GPU computing costs

## Infrastructure Requirements

### Minimum Requirements
- **GPU**: NVIDIA RTX 4090 (24GB VRAM) or equivalent
- **System RAM**: 32GB
- **Storage**: 150GB SSD (100GB for model + 50GB system)
- **Network**: 1Gbps+ for model downloads
- **OS**: Ubuntu 22.04 LTS with CUDA 12.1+

### Recommended Requirements  
- **GPU**: NVIDIA A100 80GB or H100 80GB
- **System RAM**: 64GB+
- **Storage**: 200GB+ NVMe SSD
- **Network**: 10Gbps+ for faster downloads
- **OS**: Ubuntu 22.04 LTS with latest CUDA drivers

### Performance Considerations
- **Model Loading Time**: ~2-5 minutes on A100 80GB
- **Video Generation**: 30-60 seconds per 720p video
- **Memory Usage**: 60-75GB GPU memory during inference
- **CPU Usage**: Moderate during preprocessing/postprocessing

## Cloud Provider Options

### Option 1: Thunder Compute (Original Plan)
```bash
# Status: CLI URLs need verification
# Expected cost: ~$3-5/hour for A100 80GB
# Pros: Potentially optimized for ML workloads
# Cons: CLI installation issues, limited documentation
```

**Setup Process:**
1. Create Thunder Compute account
2. Verify CLI installation method
3. Authenticate and test connection
4. Provision A100 80GB instance

### Option 2: RunPod (Recommended Alternative)
```bash
# Cost: ~$2-4/hour for RTX 4090, ~$4-6/hour for A100
# Pros: Easy setup, good documentation, competitive pricing
# Cons: Spot instances may be preempted
```

**Setup Process:**
1. Create RunPod account at https://runpod.io
2. Add payment method and credits
3. Select GPU template (PyTorch 2.0+ with CUDA)
4. Configure storage and network settings

### Option 3: Lambda Labs
```bash
# Cost: ~$1.50-3/hour for A100, reserved instances available
# Pros: Reserved instances, good for longer deployments
# Cons: Limited availability, longer setup
```

**Setup Process:**
1. Create Lambda Labs account
2. Request GPU quota if needed  
3. Launch instance with Ubuntu + CUDA
4. Configure SSH and firewall settings

### Option 4: Vast.ai
```bash
# Cost: ~$0.50-2/hour for RTX 4090, variable pricing
# Pros: Very competitive pricing, spot and reserved options
# Cons: More complex interface, varying hardware quality
```

**Setup Process:**
1. Create Vast.ai account
2. Browse available instances
3. Filter by GPU type and requirements
4. Launch and configure instance

### Option 5: Paperspace Gradient
```bash
# Cost: ~$3-8/hour for high-end GPUs
# Pros: Enterprise features, good integration
# Cons: Higher cost, complex pricing model
```

## Phase 2 Deployment Steps

### Step 1: Provider Selection and Setup (30 minutes)

**Choose Your Provider:**
```bash
# Recommended decision matrix:
# Budget-focused: Vast.ai
# Ease of use: RunPod  
# Enterprise: Lambda Labs/Paperspace
# Original plan: Thunder Compute (if available)
```

**Account Setup:**
1. Create account with chosen provider
2. Add payment method and initial credits
3. Verify account and GPU quota
4. Review pricing and billing options

### Step 2: Instance Provisioning (15-30 minutes)

**Instance Configuration:**
```yaml
GPU: NVIDIA A100 80GB (or RTX 4090 24GB minimum)
CPU: 8+ cores
RAM: 32GB+ (64GB recommended)
Storage: 150GB+ SSD
OS: Ubuntu 22.04 LTS
CUDA: 12.1+
Docker: Latest version
```

**Network Configuration:**
```bash
# Required ports:
- 22 (SSH)
- 7860 (Gradio interface)
- 8000 (Alternative web port)

# Firewall rules:
- Allow inbound SSH from your IP
- Allow inbound HTTP/HTTPS for web interface
- Allow outbound HTTPS for downloads
```

### Step 3: Environment Setup (45-60 minutes)

**System Updates:**
```bash
# Connect to your instance
ssh -i your-key.pem ubuntu@your-instance-ip

# Update system
sudo apt update && sudo apt upgrade -y

# Install essential packages
sudo apt install -y git curl wget htop nvtop python3-pip python3-venv
```

**CUDA and GPU Setup:**
```bash
# Verify GPU availability
nvidia-smi

# Check CUDA version
nvcc --version

# If CUDA is missing, install:
wget https://developer.download.nvidia.com/compute/cuda/12.1.1/local_installers/cuda_12.1.1_530.30.02_linux.run
sudo sh cuda_12.1.1_530.30.02_linux.run
```

**Repository Setup:**
```bash
# Clone your project
git clone https://github.com/th-an/wan22-deployment.git
cd wan22-deployment

# Create virtual environment
python3 -m venv venv
source venv/bin/activate

# Install PyTorch with CUDA support
pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu121
```

### Step 4: Wan 2.2 Model Setup (60-90 minutes)

**Clone Wan 2.2 Repository:**
```bash
# In a screen session for stability
screen -S wan22-setup

git clone https://github.com/Wan-Video/Wan2.2.git
cd Wan2.2

# Create model environment
python3 -m venv venv
source venv/bin/activate
```

**Install Dependencies:**
```bash
# Install requirements
pip install -r requirements.txt
pip install "huggingface_hub[cli]"

# Additional dependencies that might be needed
pip install xformers diffusers accelerate
```

**Download Model Weights:**
```bash
# This is the largest step - 80GB+ download
# Ensure you have good network connection
huggingface-cli download Wan-AI/Wan2.2-T2V-A14B --local-dir ./Wan2.2-T2V-A14B

# Monitor download progress
watch -n 10 'du -sh ./Wan2.2-T2V-A14B'
```

### Step 5: Integration and Testing (30 minutes)

**Path Configuration:**
```bash
# Update paths in your deployment app.py
# WAN_REPO_PATH = "/home/ubuntu/Wan2.2"  
# T2V_MODEL_PATH = "/home/ubuntu/Wan2.2/Wan2.2-T2V-A14B"
```

**Initial Model Test:**
```bash
cd ~/Wan2.2
source venv/bin/activate

# Test model with simple prompt
python generate.py \
    --task t2v-a14B \
    --size 1280*720 \
    --ckpt_dir ./Wan2.2-T2V-A14B \
    --prompt "A simple test video of a cat walking"
```

**Web Interface Setup:**
```bash
# Copy your app.py to the instance
cd ~/wan22-deployment
source venv/bin/activate

# Install Gradio in your deployment environment
pip install gradio psutil

# Update paths in app.py to match your setup
# Test the interface
python app.py
```

## Monitoring and Management

### Resource Monitoring
```bash
# GPU monitoring
watch -n 1 nvidia-smi

# System monitoring  
htop

# Storage monitoring
df -h
```

### Performance Optimization
```bash
# For maximum performance on A100:
export CUDA_VISIBLE_DEVICES=0
export PYTORCH_CUDA_ALLOC_CONF=max_split_size_mb:512

# Enable mixed precision if supported
export TORCH_CUDNN_V8_API_DISABLED=1
```

### Cost Management
```bash
# Set up automatic shutdown (example for 2 hours)
sudo shutdown -h +120

# Create snapshots/images after successful setup
# This varies by provider - check their documentation
```

## Common Issues and Solutions

### GPU Memory Issues
```bash
# If you get CUDA out of memory errors:
python generate.py --offload_model True --convert_model_dtype --t5_cpu

# Monitor memory usage:
nvidia-smi -l 1
```

### Download Interruptions
```bash
# Use screen/tmux for long downloads
screen -S download
huggingface-cli download Wan-AI/Wan2.2-T2V-A14B --local-dir ./Wan2.2-T2V-A14B

# Detach with Ctrl+A, D
# Reattach with: screen -r download
```

### Network Connectivity
```bash
# Test internet connection
curl -I https://huggingface.co

# Check firewall status
sudo ufw status

# Open required ports
sudo ufw allow 7860
sudo ufw allow 22
```

## Security Considerations

### SSH Security
```bash
# Use SSH keys instead of passwords
# Disable password authentication in /etc/ssh/sshd_config
PasswordAuthentication no

# Change default SSH port if desired
Port 2222
```

### Web Interface Security
```bash
# Use authentication for public deployment
# Consider using Cloudflare tunnels instead of direct exposure
# Implement rate limiting for API endpoints
```

### Data Security
```bash
# Don't store sensitive data in generated videos
# Regularly backup important configurations
# Use environment variables for sensitive settings
```

## Next Steps

After completing Phase 2:
1. **Phase 3**: Model deployment and optimization
2. **Phase 4**: Web interface deployment and testing  
3. **Phase 5**: Production deployment with public access

## Cost Estimation

**Phase 2 Setup Costs:**
- Setup and testing: 2-3 hours × $3-6/hour = $6-18
- Model download: 1-2 hours × $3-6/hour = $3-12  
- Initial testing: 1 hour × $3-6/hour = $3-6
- **Total Phase 2**: $12-36

**Ongoing Costs:**
- Development: $3-6/hour when active
- Production: $3-6/hour continuous (if always-on)
- Storage: Usually included in hourly rate

## Success Criteria

Phase 2 is complete when:
- ✅ GPU instance is provisioned and accessible
- ✅ CUDA and development environment working
- ✅ Wan 2.2 model downloaded and installed
- ✅ Basic model inference test successful
- ✅ Web interface connects to model backend
- ✅ Monitoring and management tools configured

**Ready to proceed to Phase 3: Production deployment and optimization!**