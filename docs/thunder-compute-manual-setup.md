# Thunder Compute A100 Manual Setup Guide

This guide provides step-by-step instructions for manually setting up Wan 2.2 on your Thunder Compute A100 80GB instance.

## Prerequisites

- ✅ Thunder Compute A100 80GB instance running
- ✅ SSH access to the instance
- ✅ Basic Linux command-line knowledge

## Quick Start (Automated)

If you prefer automation, simply run the deployment script:

```bash
# Connect to your Thunder Compute instance
ssh ubuntu@<your-instance-ip>

# Download and run the automated script
curl -sSL https://raw.githubusercontent.com/th-an/wan22-deployment/main/scripts/deploy_thunder_a100.sh | bash
```

## Manual Setup Instructions

### Step 1: Connect to Your Instance

```bash
# Connect via SSH (replace with your actual instance IP)
ssh ubuntu@<your-thunder-compute-ip>

# Verify you're on the right instance
hostname
nvidia-smi
```

Expected output should show an A100 80GB GPU.

### Step 2: System Update and Package Installation

```bash
# Update system packages
sudo apt update && sudo apt upgrade -y

# Install essential packages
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
```

### Step 3: Verify GPU and CUDA Setup

```bash
# Check GPU status
nvidia-smi

# Check CUDA availability
nvcc --version

# If CUDA is not found, check CUDA runtime
python3 -c "import torch; print('CUDA available:', torch.cuda.is_available())"
```

### Step 4: Clone Repositories

```bash
# Create working directory
mkdir -p ~/wan22-deployment
cd ~/wan22-deployment

# Clone your deployment repository
git clone https://github.com/th-an/wan22-deployment.git

# Clone the Wan 2.2 repository
git clone https://github.com/Wan-Video/Wan2.2.git

# Verify repositories
ls -la
```

### Step 5: Python Environment Setup

```bash
# Navigate to Wan 2.2 directory
cd ~/wan22-deployment/Wan2.2

# Create virtual environment
python3 -m venv venv

# Activate virtual environment
source venv/bin/activate

# Verify activation (should show the venv path)
which python

# Upgrade pip
pip install --upgrade pip
```

### Step 6: Install PyTorch with CUDA Support

```bash
# Ensure virtual environment is active
source venv/bin/activate

# Install PyTorch with CUDA 12.1 support
pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu121

# Verify PyTorch CUDA installation
python3 -c "
import torch
print(f'PyTorch version: {torch.__version__}')
print(f'CUDA available: {torch.cuda.is_available()}')
print(f'CUDA version: {torch.version.cuda}')
print(f'GPU count: {torch.cuda.device_count()}')
if torch.cuda.is_available():
    print(f'GPU name: {torch.cuda.get_device_name(0)}')
    print(f'GPU memory: {torch.cuda.get_device_properties(0).total_memory / 1024**3:.1f} GB')
"
```

Expected output:
```
PyTorch version: 2.x.x+cu121
CUDA available: True
CUDA version: 12.1
GPU count: 1
GPU name: NVIDIA A100 80GB PCIe
GPU memory: 80.0 GB
```

### Step 7: Install Wan 2.2 Dependencies

```bash
# Install Wan 2.2 requirements
pip install -r requirements.txt

# Install additional dependencies
pip install "huggingface_hub[cli]"
pip install gradio psutil pyyaml pillow opencv-python imageio

# Install optional optimizations
pip install xformers  # For memory optimization
pip install flash-attn  # For attention optimization (if available)
```

### Step 8: Download Model Weights (Critical Step)

**⚠️ Important**: This step downloads ~80GB of data and will take 1-2 hours.

```bash
# Start a screen session for stability
screen -S model-download

# Inside screen, ensure virtual environment is active
cd ~/wan22-deployment/Wan2.2
source venv/bin/activate

# Download the model (this will take 1-2 hours)
huggingface-cli download Wan-AI/Wan2.2-T2V-A14B --local-dir ./Wan2.2-T2V-A14B

# Monitor progress in another terminal:
# ssh to your instance in a new terminal and run:
# watch 'du -sh ~/wan22-deployment/Wan2.2/Wan2.2-T2V-A14B'
```

**Screen Session Management:**
- Detach from screen: `Ctrl+A`, then `D`
- Reattach to screen: `screen -r model-download`
- List screen sessions: `screen -ls`

### Step 9: Test Model Installation

```bash
# Ensure you're in the right directory with venv activated
cd ~/wan22-deployment/Wan2.2
source venv/bin/activate

# Test model with a simple prompt
python generate.py \
    --task t2v-a14B \
    --size 1280*720 \
    --ckpt_dir ./Wan2.2-T2V-A14B \
    --prompt "A simple test video of a cat walking in a garden"

# This should generate a video file in a new directory
# Monitor GPU usage during generation:
# watch -n 1 nvidia-smi
```

Expected behavior:
- Model loading takes 2-5 minutes
- Video generation takes 30-60 seconds
- GPU memory usage ~60-75GB
- Output video saved in a timestamped directory

### Step 10: Configure Web Interface

```bash
# Navigate to deployment directory
cd ~/wan22-deployment/wan22-deployment

# Create production configuration file
cat > app_production.py << 'EOF'
# app_production.py - Production configuration for Thunder Compute A100
import gradio as gr
import subprocess
import os
import time

# --- Production Configuration ---
WAN_REPO_PATH = "/home/ubuntu/wan22-deployment/Wan2.2"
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
            
            gr.Markdown("### 📊 Performance Monitoring")
            gr.Markdown("Monitor your instance performance and costs:")
            gr.Markdown("""
            ```bash
            # GPU monitoring
            watch -n 1 nvidia-smi
            
            # System resources
            htop
            
            # Disk usage
            df -h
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
```

### Step 11: Create Startup and Monitoring Scripts

```bash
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
echo "🌐 Access the interface at: http://$(curl -s ifconfig.me):7860"
echo "⏹️  Press Ctrl+C to stop"

cd ~/wan22-deployment/wan22-deployment
python app_production.py
EOF

chmod +x start_wan22.sh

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
```

### Step 12: Test Web Interface

```bash
# Test the web interface locally first
cd ~/wan22-deployment/Wan2.2
source venv/bin/activate

# Install Gradio in the Wan 2.2 environment
pip install gradio psutil

# Test web interface (runs on localhost:7860)
cd ~/wan22-deployment/wan22-deployment
python app_production.py
```

In another terminal, test the interface:
```bash
curl http://localhost:7860
```

### Step 13: Configure Firewall (if needed)

```bash
# Check current firewall status
sudo ufw status

# Allow SSH and web interface ports
sudo ufw allow 22
sudo ufw allow 7860

# Enable firewall if not already enabled
sudo ufw --force enable
```

### Step 14: Deploy Professional Monitoring Stack (Optional but Recommended)

**Install Docker (if not already installed):**
```bash
# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh

# Add user to docker group
sudo usermod -aG docker $USER

# Install Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# Logout and login to apply group changes, or use:
newgrp docker
```

**Deploy Monitoring Stack:**
```bash
# Navigate to monitoring directory
cd ~/wan22-deployment/wan22-deployment/monitoring

# Deploy the complete monitoring stack
./deploy-monitoring.sh

# Wait for services to start (about 30 seconds)
```

**Access Monitoring Dashboards:**
- **Grafana Dashboard**: http://<your-instance-ip>:3000 (admin/wan22admin)
- **Prometheus Metrics**: http://<your-instance-ip>:9090
- **GPU Metrics**: http://<your-instance-ip>:9400/metrics

### Step 15: Launch Production Interface

```bash
# Start the web interface
./start_wan22.sh

# The interface will be available at:
# http://<your-thunder-compute-ip>:7860
```

## Verification Checklist

Before proceeding to Phase 3, verify:

- ✅ **GPU Detection**: `nvidia-smi` shows A100 80GB
- ✅ **CUDA Available**: PyTorch can access CUDA
- ✅ **Model Downloaded**: `~/wan22-deployment/Wan2.2/Wan2.2-T2V-A14B` exists and is ~80GB
- ✅ **Model Test**: Command-line generation works
- ✅ **Web Interface**: Gradio interface loads and responds
- ✅ **End-to-End Test**: Generate video through web interface
- ✅ **Monitoring Stack** (if installed): Grafana accessible at port 3000
- ✅ **GPU Monitoring**: Real-time GPU metrics visible in dashboards
- ✅ **Cost Tracking**: Session duration and costs being tracked

## Troubleshooting

### Common Issues

**GPU Not Detected:**
```bash
# Check NVIDIA driver
nvidia-smi
# If not working, may need driver installation
```

**CUDA Issues:**
```bash
# Check CUDA runtime
python3 -c "import torch; print(torch.cuda.is_available())"
# If False, reinstall PyTorch with correct CUDA version
```

**Model Download Interrupted:**
```bash
# Resume download
huggingface-cli download Wan-AI/Wan2.2-T2V-A14B --local-dir ./Wan2.2-T2V-A14B --resume
```

**Out of Memory Errors:**
```bash
# Try with memory optimizations
python generate.py --task t2v-a14B --size 1280*720 --ckpt_dir ./Wan2.2-T2V-A14B --prompt "test" --offload_model True --convert_model_dtype --t5_cpu
```

**Web Interface Not Accessible:**
```bash
# Check if service is running
ps aux | grep python
# Check firewall
sudo ufw status
# Check port binding
netstat -tlnp | grep 7860
```

## Performance Optimization

```bash
# Set optimal environment variables
export CUDA_VISIBLE_DEVICES=0
export PYTORCH_CUDA_ALLOC_CONF=max_split_size_mb:512
export TORCH_CUDNN_V8_API_DISABLED=1

# For production, consider running in screen/tmux
screen -S wan22-production
./start_wan22.sh
```

## Cost Management

```bash
# Monitor costs regularly
# Set up auto-shutdown if inactive

# Create a shutdown script
echo "sudo shutdown -h +60" > auto_shutdown_1h.sh
chmod +x auto_shutdown_1h.sh

# Run when starting work session for auto-shutdown after 1 hour
```

**🎉 Phase 2 Setup Complete!**

Your Thunder Compute A100 instance should now be running the Wan 2.2 model with a production-ready web interface accessible at `http://<your-instance-ip>:7860`.

**Next**: Phase 3 - Production optimization and public deployment with Cloudflare tunnels.