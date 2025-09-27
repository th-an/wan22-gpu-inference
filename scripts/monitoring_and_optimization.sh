#!/bin/bash
# monitoring_and_optimization.sh - Advanced monitoring and optimization for Wan 2.2

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_status() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_header() {
    echo -e "${BLUE}[HEADER]${NC} $1"
}

# Function to create monitoring scripts
create_monitoring_scripts() {
    print_header "Creating Advanced Monitoring Scripts"

    # GPU monitoring script
    cat > gpu_monitor.sh << 'EOF'
#!/bin/bash
# gpu_monitor.sh - Comprehensive GPU monitoring

echo "🖥️ Thunder Compute A100 GPU Monitor"
echo "======================================"
echo "📊 Real-time GPU utilization, memory, and temperature monitoring"
echo "⏹️ Press Ctrl+C to exit"
echo ""

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

while true; do
    clear
    echo "🖥️ Thunder Compute A100 GPU Monitor - $(date)"
    echo "=============================================="
    
    # Get GPU info
    GPU_INFO=$(nvidia-smi --query-gpu=name,memory.used,memory.total,temperature.gpu,utilization.gpu,power.draw --format=csv,noheader,nounits)
    
    if [ $? -eq 0 ]; then
        IFS=',' read -r GPU_NAME MEM_USED MEM_TOTAL TEMP UTIL POWER <<< "$GPU_INFO"
        
        # Clean up values
        MEM_USED=$(echo $MEM_USED | xargs)
        MEM_TOTAL=$(echo $MEM_TOTAL | xargs)
        TEMP=$(echo $TEMP | xargs)
        UTIL=$(echo $UTIL | xargs)
        POWER=$(echo $POWER | xargs)
        
        # Calculate memory percentage
        MEM_PERCENT=$((MEM_USED * 100 / MEM_TOTAL))
        
        echo "🔧 GPU: $GPU_NAME"
        echo ""
        
        # Memory usage with color coding
        if [ $MEM_PERCENT -gt 90 ]; then
            echo -e "💾 Memory: ${RED}${MEM_USED}MB / ${MEM_TOTAL}MB (${MEM_PERCENT}%)${NC}"
        elif [ $MEM_PERCENT -gt 70 ]; then
            echo -e "💾 Memory: ${YELLOW}${MEM_USED}MB / ${MEM_TOTAL}MB (${MEM_PERCENT}%)${NC}"
        else
            echo -e "💾 Memory: ${GREEN}${MEM_USED}MB / ${MEM_TOTAL}MB (${MEM_PERCENT}%)${NC}"
        fi
        
        # Temperature with color coding
        if [ $TEMP -gt 80 ]; then
            echo -e "🌡️ Temperature: ${RED}${TEMP}°C${NC}"
        elif [ $TEMP -gt 70 ]; then
            echo -e "🌡️ Temperature: ${YELLOW}${TEMP}°C${NC}"
        else
            echo -e "🌡️ Temperature: ${GREEN}${TEMP}°C${NC}"
        fi
        
        # Utilization with color coding
        if [ $UTIL -gt 90 ]; then
            echo -e "⚡ Utilization: ${GREEN}${UTIL}%${NC}"
        elif [ $UTIL -gt 50 ]; then
            echo -e "⚡ Utilization: ${YELLOW}${UTIL}%${NC}"
        else
            echo -e "⚡ Utilization: ${RED}${UTIL}%${NC}"
        fi
        
        echo "🔌 Power: ${POWER}W"
        
        # Memory bar visualization
        echo ""
        echo "📊 Memory Usage:"
        BAR_LENGTH=50
        FILLED_LENGTH=$((MEM_PERCENT * BAR_LENGTH / 100))
        
        printf "["
        for ((i=1; i<=BAR_LENGTH; i++)); do
            if [ $i -le $FILLED_LENGTH ]; then
                printf "█"
            else
                printf "░"
            fi
        done
        printf "] %d%%\n" $MEM_PERCENT
        
    else
        echo -e "${RED}❌ Unable to get GPU information${NC}"
    fi
    
    echo ""
    echo "🔄 Updating every 2 seconds..."
    sleep 2
done
EOF

    chmod +x gpu_monitor.sh
    print_status "GPU monitor script created: gpu_monitor.sh"

    # System resource monitor
    cat > system_monitor.sh << 'EOF'
#!/bin/bash
# system_monitor.sh - Comprehensive system monitoring

echo "🖥️ Thunder Compute A100 System Monitor"
echo "======================================="
echo "📊 Real-time system resource monitoring"
echo "⏹️ Press Ctrl+C to exit"
echo ""

while true; do
    clear
    echo "🖥️ Thunder Compute A100 System Monitor - $(date)"
    echo "================================================="
    echo ""
    
    # GPU Status
    echo "🔧 GPU STATUS:"
    nvidia-smi --query-gpu=name,memory.used,memory.total,temperature.gpu,utilization.gpu --format=table
    echo ""
    
    # CPU Usage
    echo "💻 CPU USAGE:"
    top -bn1 | grep "Cpu(s)" | awk '{print $2}' | awk -F'%' '{printf "CPU Usage: %.1f%%\n", $1}'
    echo ""
    
    # Memory Usage
    echo "💾 SYSTEM MEMORY:"
    free -h | grep -E "(Mem|Swap)"
    echo ""
    
    # Disk Usage
    echo "💿 DISK USAGE:"
    df -h / | tail -1 | awk '{printf "Root: %s used of %s (%s)\n", $3, $2, $5}'
    
    # Check Wan 2.2 model directory if it exists
    if [ -d "$HOME/wan22-deployment/Wan2.2/Wan2.2-T2V-A14B" ]; then
        MODEL_SIZE=$(du -sh $HOME/wan22-deployment/Wan2.2/Wan2.2-T2V-A14B 2>/dev/null | cut -f1)
        echo "Model: $MODEL_SIZE (Wan 2.2 T2V-A14B)"
    fi
    echo ""
    
    # Network
    echo "🌐 NETWORK:"
    ip route | grep default | awk '{print "Default route: " $3}'
    curl -s --max-time 3 ifconfig.me 2>/dev/null | awk '{print "Public IP: " $1}' || echo "Public IP: Unable to detect"
    echo ""
    
    # Running processes
    echo "🔄 WAN 2.2 PROCESSES:"
    ps aux | grep -E "(python.*app|python.*generate)" | grep -v grep | awk '{print $11 " (PID: " $2 ", CPU: " $3 "%, MEM: " $4 "%)"}'
    
    echo ""
    echo "🔄 Updating every 5 seconds..."
    sleep 5
done
EOF

    chmod +x system_monitor.sh
    print_status "System monitor script created: system_monitor.sh"

    # Cost tracking script
    cat > cost_tracker.sh << 'EOF'
#!/bin/bash
# cost_tracker.sh - Track usage and estimate costs

COST_PER_HOUR=4.50  # Adjust based on your Thunder Compute pricing
START_TIME_FILE="$HOME/.wan22_start_time"

if [ ! -f "$START_TIME_FILE" ]; then
    date +%s > "$START_TIME_FILE"
    echo "🕐 Cost tracking started at $(date)"
fi

START_TIME=$(cat "$START_TIME_FILE")
CURRENT_TIME=$(date +%s)
UPTIME_SECONDS=$((CURRENT_TIME - START_TIME))
UPTIME_HOURS=$(echo "scale=2; $UPTIME_SECONDS / 3600" | bc -l)
ESTIMATED_COST=$(echo "scale=2; $UPTIME_HOURS * $COST_PER_HOUR" | bc -l)

echo "💰 Thunder Compute A100 Cost Tracker"
echo "====================================="
echo "⏰ Session started: $(date -d @$START_TIME)"
echo "⏱️  Current uptime: ${UPTIME_HOURS} hours"
echo "💵 Estimated cost: \$${ESTIMATED_COST} USD"
echo "📊 Rate: \$${COST_PER_HOUR}/hour"
echo ""
echo "🔄 To reset tracker: rm $START_TIME_FILE"
EOF

    chmod +x cost_tracker.sh
    print_status "Cost tracker script created: cost_tracker.sh"

    # Performance optimization script
    cat > optimize_performance.sh << 'EOF'
#!/bin/bash
# optimize_performance.sh - Optimize system for Wan 2.2

echo "🚀 Wan 2.2 Performance Optimization"
echo "===================================="

# Set optimal environment variables
export CUDA_VISIBLE_DEVICES=0
export PYTORCH_CUDA_ALLOC_CONF=max_split_size_mb:512
export OMP_NUM_THREADS=8
export TORCH_CUDNN_V8_API_DISABLED=1

# Add to bashrc for persistence
echo "Adding optimizations to ~/.bashrc..."
{
    echo ""
    echo "# Wan 2.2 Performance Optimizations"
    echo "export CUDA_VISIBLE_DEVICES=0"
    echo "export PYTORCH_CUDA_ALLOC_CONF=max_split_size_mb:512"
    echo "export OMP_NUM_THREADS=8"
    echo "export TORCH_CUDNN_V8_API_DISABLED=1"
} >> ~/.bashrc

# GPU performance mode
nvidia-smi -pm 1
nvidia-smi -pl 400  # Set power limit to 400W (adjust if needed)

# System optimizations
echo "Applying system optimizations..."

# Increase file descriptor limits
echo "* soft nofile 65536" | sudo tee -a /etc/security/limits.conf
echo "* hard nofile 65536" | sudo tee -a /etc/security/limits.conf

# Optimize network settings
echo "net.core.rmem_max = 134217728" | sudo tee -a /etc/sysctl.conf
echo "net.core.wmem_max = 134217728" | sudo tee -a /etc/sysctl.conf

echo "✅ Performance optimizations applied!"
echo "🔄 Some optimizations require logout/login to take effect"
EOF

    chmod +x optimize_performance.sh
    print_status "Performance optimization script created: optimize_performance.sh"

    # Auto-shutdown script
    cat > auto_shutdown.sh << 'EOF'
#!/bin/bash
# auto_shutdown.sh - Automatic shutdown with warnings

if [ -z "$1" ]; then
    echo "Usage: $0 <minutes>"
    echo "Example: $0 60  (shutdown in 60 minutes)"
    exit 1
fi

MINUTES=$1
SECONDS=$((MINUTES * 60))

echo "⏰ Auto-shutdown scheduled in $MINUTES minutes"
echo "💰 This helps prevent unexpected costs"
echo "🚫 Cancel with: sudo shutdown -c"

# Schedule shutdown
sudo shutdown -h +$MINUTES "Auto-shutdown: Wan 2.2 session ending to prevent cost overrun"

echo "✅ Shutdown scheduled for $(date -d "+$MINUTES minutes")"
echo "🔔 System will warn users 10 minutes before shutdown"
EOF

    chmod +x auto_shutdown.sh
    print_status "Auto-shutdown script created: auto_shutdown.sh"
}

# Function to create logging and alerting
create_logging_scripts() {
    print_header "Creating Logging and Alerting Scripts"

    # Log analyzer
    cat > log_analyzer.sh << 'EOF'
#!/bin/bash
# log_analyzer.sh - Analyze Wan 2.2 logs for issues

LOG_DIR="$HOME/wan22-deployment/logs"
mkdir -p "$LOG_DIR"

echo "📋 Wan 2.2 Log Analyzer"
echo "========================"

# Check for common issues
echo "🔍 Checking for common issues..."

# CUDA out of memory
OOM_COUNT=$(grep -r "CUDA out of memory" "$LOG_DIR" 2>/dev/null | wc -l)
if [ $OOM_COUNT -gt 0 ]; then
    echo "⚠️  Found $OOM_COUNT CUDA out of memory errors"
    echo "   Solution: Reduce batch size or enable model offloading"
fi

# Model loading errors
MODEL_ERRORS=$(grep -r "Error loading model" "$LOG_DIR" 2>/dev/null | wc -l)
if [ $MODEL_ERRORS -gt 0 ]; then
    echo "❌ Found $MODEL_ERRORS model loading errors"
    echo "   Solution: Check model path and file integrity"
fi

# Generation timeouts
TIMEOUT_COUNT=$(grep -r "timeout" "$LOG_DIR" 2>/dev/null | wc -l)
if [ $TIMEOUT_COUNT -gt 0 ]; then
    echo "⏱️  Found $TIMEOUT_COUNT timeout errors"
    echo "   Solution: Increase timeout or check system resources"
fi

# Successful generations
SUCCESS_COUNT=$(grep -r "Video generated" "$LOG_DIR" 2>/dev/null | wc -l)
echo "✅ Successful generations: $SUCCESS_COUNT"

# Recent activity
echo ""
echo "📈 Recent Activity (last 10 entries):"
find "$LOG_DIR" -name "*.log" -exec tail -10 {} \; 2>/dev/null | head -20
EOF

    chmod +x log_analyzer.sh
    print_status "Log analyzer script created: log_analyzer.sh"

    # Health check script
    cat > health_check.sh << 'EOF'
#!/bin/bash
# health_check.sh - Comprehensive system health check

echo "🏥 Wan 2.2 Health Check"
echo "======================="

ISSUES=0

# Check GPU
echo "🔧 Checking GPU..."
if nvidia-smi > /dev/null 2>&1; then
    GPU_TEMP=$(nvidia-smi --query-gpu=temperature.gpu --format=csv,noheader,nounits)
    GPU_MEM_USED=$(nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits)
    GPU_MEM_TOTAL=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits)
    
    if [ $GPU_TEMP -gt 85 ]; then
        echo "🔥 WARNING: GPU temperature high ($GPU_TEMP°C)"
        ISSUES=$((ISSUES + 1))
    else
        echo "✅ GPU temperature normal ($GPU_TEMP°C)"
    fi
    
    MEM_PERCENT=$((GPU_MEM_USED * 100 / GPU_MEM_TOTAL))
    if [ $MEM_PERCENT -gt 95 ]; then
        echo "⚠️  WARNING: GPU memory very high ($MEM_PERCENT%)"
        ISSUES=$((ISSUES + 1))
    else
        echo "✅ GPU memory usage acceptable ($MEM_PERCENT%)"
    fi
else
    echo "❌ ERROR: GPU not accessible"
    ISSUES=$((ISSUES + 1))
fi

# Check disk space
echo ""
echo "💿 Checking disk space..."
DISK_USAGE=$(df / | tail -1 | awk '{print $5}' | sed 's/%//')
if [ $DISK_USAGE -gt 90 ]; then
    echo "💿 WARNING: Disk usage high ($DISK_USAGE%)"
    ISSUES=$((ISSUES + 1))
else
    echo "✅ Disk usage acceptable ($DISK_USAGE%)"
fi

# Check model files
echo ""
echo "📁 Checking model files..."
MODEL_DIR="$HOME/wan22-deployment/Wan2.2/Wan2.2-T2V-A14B"
if [ -d "$MODEL_DIR" ]; then
    MODEL_SIZE=$(du -sh "$MODEL_DIR" | cut -f1)
    echo "✅ Model directory found ($MODEL_SIZE)"
    
    # Check for key files
    if [ -f "$MODEL_DIR/model.safetensors" ] || [ -f "$MODEL_DIR/pytorch_model.bin" ]; then
        echo "✅ Model weights found"
    else
        echo "⚠️  WARNING: Model weight files may be missing"
        ISSUES=$((ISSUES + 1))
    fi
else
    echo "❌ ERROR: Model directory not found"
    ISSUES=$((ISSUES + 1))
fi

# Check processes
echo ""
echo "🔄 Checking Wan 2.2 processes..."
if pgrep -f "python.*app" > /dev/null; then
    echo "✅ Web interface is running"
else
    echo "ℹ️  Web interface not running"
fi

# Summary
echo ""
echo "📊 HEALTH CHECK SUMMARY"
echo "======================="
if [ $ISSUES -eq 0 ]; then
    echo "✅ All systems operational"
    exit 0
else
    echo "⚠️  Found $ISSUES issue(s) requiring attention"
    exit 1
fi
EOF

    chmod +x health_check.sh
    print_status "Health check script created: health_check.sh"
}

# Function to create backup and recovery scripts
create_backup_scripts() {
    print_header "Creating Backup and Recovery Scripts"

    # Backup script
    cat > backup_config.sh << 'EOF'
#!/bin/bash
# backup_config.sh - Backup important configuration and generated content

BACKUP_DIR="$HOME/wan22-backups/$(date +%Y%m%d_%H%M%S)"
mkdir -p "$BACKUP_DIR"

echo "💾 Creating backup in $BACKUP_DIR"

# Backup configuration files
echo "📝 Backing up configuration files..."
cp -r "$HOME/wan22-deployment/wan22-deployment" "$BACKUP_DIR/deployment-config" 2>/dev/null || true

# Backup generated videos (last 24 hours)
echo "🎬 Backing up recent generated videos..."
find "$HOME/wan22-deployment/Wan2.2" -name "*.mp4" -mtime -1 -exec cp {} "$BACKUP_DIR/" \; 2>/dev/null

# Backup logs
echo "📋 Backing up logs..."
cp -r "$HOME/wan22-deployment/logs" "$BACKUP_DIR/" 2>/dev/null || true

# Create system info snapshot
echo "🖥️ Creating system snapshot..."
{
    echo "Backup created: $(date)"
    echo "Hostname: $(hostname)"
    echo "GPU: $(nvidia-smi -L)"
    echo "Disk usage: $(df -h /)"
    echo "Python packages:"
    pip list
} > "$BACKUP_DIR/system_info.txt"

# Compress backup
echo "🗜️ Compressing backup..."
cd "$HOME/wan22-backups"
tar -czf "wan22_backup_$(date +%Y%m%d_%H%M%S).tar.gz" "$(basename $BACKUP_DIR)"
rm -rf "$BACKUP_DIR"

echo "✅ Backup completed: wan22_backup_$(date +%Y%m%d_%H%M%S).tar.gz"

# Clean old backups (keep last 5)
ls -t wan22_backup_*.tar.gz | tail -n +6 | xargs rm -f 2>/dev/null
echo "🧹 Old backups cleaned (keeping last 5)"
EOF

    chmod +x backup_config.sh
    print_status "Backup script created: backup_config.sh"
}

# Main execution
main() {
    print_header "Setting up Monitoring and Optimization Suite for Wan 2.2"
    
    create_monitoring_scripts
    create_logging_scripts
    create_backup_scripts
    
    # Create master script
    cat > monitor_suite.sh << 'EOF'
#!/bin/bash
# monitor_suite.sh - Master monitoring script

echo "📊 Wan 2.2 Monitoring Suite"
echo "============================"
echo "Select monitoring option:"
echo "1) GPU Monitor (Real-time)"
echo "2) System Monitor (Comprehensive)"
echo "3) Cost Tracker"
echo "4) Health Check"
echo "5) Log Analyzer"
echo "6) Performance Optimization"
echo "7) Auto-shutdown Setup"
echo "8) Backup Configuration"
echo "9) Exit"
echo ""

read -p "Enter choice [1-9]: " choice

case $choice in
    1)
        echo "Starting GPU monitor..."
        ./gpu_monitor.sh
        ;;
    2)
        echo "Starting system monitor..."
        ./system_monitor.sh
        ;;
    3)
        echo "Checking costs..."
        ./cost_tracker.sh
        ;;
    4)
        echo "Running health check..."
        ./health_check.sh
        ;;
    5)
        echo "Analyzing logs..."
        ./log_analyzer.sh
        ;;
    6)
        echo "Applying performance optimizations..."
        ./optimize_performance.sh
        ;;
    7)
        read -p "Auto-shutdown in how many minutes? " minutes
        ./auto_shutdown.sh $minutes
        ;;
    8)
        echo "Creating backup..."
        ./backup_config.sh
        ;;
    9)
        echo "Exiting..."
        exit 0
        ;;
    *)
        echo "Invalid choice"
        ;;
esac
EOF

    chmod +x monitor_suite.sh
    print_status "Master monitoring suite created: monitor_suite.sh"
    
    echo ""
    print_status "🎉 Monitoring and Optimization Suite Setup Complete!"
    echo ""
    print_status "Available Scripts:"
    echo "  • gpu_monitor.sh - Real-time GPU monitoring"
    echo "  • system_monitor.sh - Comprehensive system monitoring"
    echo "  • cost_tracker.sh - Track usage and costs"
    echo "  • health_check.sh - System health verification"
    echo "  • log_analyzer.sh - Analyze logs for issues"
    echo "  • optimize_performance.sh - Apply performance optimizations"
    echo "  • auto_shutdown.sh - Schedule automatic shutdown"
    echo "  • backup_config.sh - Backup configurations and content"
    echo "  • monitor_suite.sh - Interactive monitoring menu"
    echo ""
    print_status "Run './monitor_suite.sh' for interactive monitoring"
}

# Run main function
main "$@"