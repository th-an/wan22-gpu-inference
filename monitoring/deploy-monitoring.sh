#!/bin/bash
# deploy-monitoring.sh - Deploy the complete monitoring stack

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
    echo -e "${BLUE}[MONITORING]${NC} $1"
}

# Configuration
MONITORING_DIR="$PWD"
GRAFANA_PASSWORD="${GRAFANA_PASSWORD:-wan22admin}"
PROMETHEUS_RETENTION="${PROMETHEUS_RETENTION:-15d}"

print_header "🚀 Deploying Wan 2.2 Professional Monitoring Stack"
echo "============================================================"

# Step 1: Prerequisites check
print_status "Checking prerequisites..."

# Check Docker
if ! command -v docker &> /dev/null; then
    print_error "Docker is not installed"
    exit 1
fi

# Check Docker Compose
if ! docker compose version &> /dev/null; then
    print_error "Docker Compose is not available"
    exit 1
fi

# Check if running on GPU instance
if ! nvidia-smi &> /dev/null; then
    print_warning "nvidia-smi not available - GPU metrics may not work"
fi

print_status "Prerequisites check completed"

# Step 2: Create required directories
print_status "Creating monitoring directories..."

mkdir -p {prometheus,grafana/{dashboards,provisioning/{datasources,dashboards}},alertmanager,dcgm-exporter,logs}

# Step 3: Setup DCGM exporter configuration
print_status "Configuring NVIDIA DCGM exporter..."

cat > dcgm-exporter/dcp-metrics-included.csv << 'EOF'
# Format:
# # HELP metric_name metric_help
# # TYPE metric_name metric_type
# metric_name, prometheus_field_name, DCGM_FIELD_NAME, profile_only

# GPU Utilization
DCGM_FI_DEV_GPU_UTIL, gauge, DCGM_FI_DEV_GPU_UTIL,

# Memory
DCGM_FI_DEV_FB_USED, gauge, DCGM_FI_DEV_FB_USED,
DCGM_FI_DEV_FB_TOTAL, gauge, DCGM_FI_DEV_FB_TOTAL,

# Temperature
DCGM_FI_DEV_GPU_TEMP, gauge, DCGM_FI_DEV_GPU_TEMP,

# Power
DCGM_FI_DEV_POWER_USAGE, gauge, DCGM_FI_DEV_POWER_USAGE,

# Clock speeds
DCGM_FI_DEV_SM_CLOCK, gauge, DCGM_FI_DEV_SM_CLOCK,
DCGM_FI_DEV_MEM_CLOCK, gauge, DCGM_FI_DEV_MEM_CLOCK,

# Performance state
DCGM_FI_DEV_PSTATE, gauge, DCGM_FI_DEV_PSTATE,
EOF

# Step 4: Setup Alertmanager
print_status "Configuring Alertmanager..."

cat > alertmanager/alertmanager.yml << 'EOF'
global:
  smtp_smarthost: 'localhost:587'
  smtp_from: 'alertmanager@wan22.local'

route:
  group_by: ['alertname']
  group_wait: 10s
  group_interval: 10s
  repeat_interval: 1h
  receiver: 'console'

receivers:
  - name: 'console'
    webhook_configs:
      - url: 'http://localhost:5001/'
        send_resolved: true

inhibit_rules:
  - source_match:
      severity: 'critical'
    target_match:
      severity: 'warning'
    equal: ['alertname', 'dev']
EOF

# Step 5: Create environment file
print_status "Creating environment configuration..."

cat > .env << EOF
# Grafana Configuration
GF_SECURITY_ADMIN_PASSWORD=${GRAFANA_PASSWORD}
GF_USERS_ALLOW_SIGN_UP=false

# Prometheus Configuration
PROMETHEUS_RETENTION=${PROMETHEUS_RETENTION}

# Thunder Compute Configuration
THUNDER_COMPUTE_HOURLY_RATE=4.50

# Custom Exporter Configuration
WAN22_METRICS_PORT=9200
WAN22_LOG_PATH=/home/ubuntu/wan22-deployment/logs
EOF

# Step 6: Deploy the stack
print_status "Deploying monitoring stack with Docker Compose..."

if docker compose -f docker-compose-monitoring.yml up -d; then
    print_status "Monitoring stack deployed successfully!"
else
    print_error "Failed to deploy monitoring stack"
    exit 1
fi

# Step 7: Wait for services to start
print_status "Waiting for services to start..."
sleep 30

# Step 8: Verify services
print_status "Verifying services..."

services=(
    "http://localhost:9090/targets"      # Prometheus targets
    "http://localhost:3000/login"        # Grafana
    "http://localhost:9100/metrics"      # Node exporter
    "http://localhost:9200/metrics"      # Custom exporter
)

for service in "${services[@]}"; do
    if curl -s "$service" > /dev/null; then
        print_status "✅ $service is responding"
    else
        print_warning "⚠️ $service is not responding yet"
    fi
done

# Step 9: Display access information
print_header "🎉 Monitoring Stack Deployment Complete!"

cat << EOF

📊 **Access Information:**

🔹 **Grafana Dashboard**: http://localhost:3000
   Username: admin
   Password: ${GRAFANA_PASSWORD}
   
🔹 **Prometheus**: http://localhost:9090
   
🔹 **Alertmanager**: http://localhost:9093

🔹 **GPU Metrics**: http://localhost:9400/metrics

🔹 **System Metrics**: http://localhost:9100/metrics

🔹 **Custom Wan 2.2 Metrics**: http://localhost:9200/metrics

📋 **Management Commands:**

# View logs
docker compose -f docker-compose-monitoring.yml logs -f

# Stop monitoring stack
docker compose -f docker-compose-monitoring.yml down

# Restart specific service
docker compose -f docker-compose-monitoring.yml restart grafana

# Update configuration
docker compose -f docker-compose-monitoring.yml up -d --force-recreate

🎯 **Next Steps:**

1. Access Grafana at http://localhost:3000
2. Import additional dashboards if needed
3. Configure alerts in Alertmanager
4. Monitor your Wan 2.2 deployments!

EOF

print_status "Monitoring deployment script completed successfully!"