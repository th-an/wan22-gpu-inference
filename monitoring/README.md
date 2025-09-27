# 📊 Wan 2.2 Professional Monitoring Stack

This directory contains a complete, production-ready monitoring solution for your Wan 2.2 deployment on Thunder Compute A100. The stack includes Prometheus, Grafana, GPU monitoring, and custom application metrics.

## 🏗️ Architecture

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│    Grafana      │    │   Prometheus    │    │  Alertmanager   │
│   Dashboard     │◄───┤   Metrics DB    │◄───┤   Alerting      │
│   (Port 3000)   │    │   (Port 9090)   │    │   (Port 9093)   │
└─────────────────┘    └─────────────────┘    └─────────────────┘
                                │
                                ▼
┌─────────────────┬─────────────────┬─────────────────┬─────────────────┐
│  Node Exporter  │ NVIDIA DCGM     │   cAdvisor      │  Wan22 Custom   │
│  System Metrics │ GPU Metrics     │ Container Stats │ App Metrics     │
│  (Port 9100)    │ (Port 9400)     │ (Port 8080)     │ (Port 9200)     │
└─────────────────┴─────────────────┴─────────────────┴─────────────────┘
```

## 🚀 Quick Start

### 1. Deploy the Complete Stack

```bash
# Navigate to monitoring directory
cd monitoring

# Deploy all monitoring services
./deploy-monitoring.sh
```

### 2. Access Dashboards

Once deployed, access these interfaces:

- **📊 Grafana**: http://localhost:3000 (admin/wan22admin)
- **📈 Prometheus**: http://localhost:9090
- **🚨 Alertmanager**: http://localhost:9093

## 📋 Components

### Core Services

| Service | Port | Purpose |
|---------|------|---------|
| **Grafana** | 3000 | Visualization dashboards |
| **Prometheus** | 9090 | Metrics collection & storage |
| **Alertmanager** | 9093 | Alert management |

### Metrics Exporters

| Exporter | Port | Metrics |
|----------|------|---------|
| **Node Exporter** | 9100 | CPU, Memory, Disk, Network |
| **NVIDIA DCGM** | 9400 | GPU utilization, memory, temperature |
| **cAdvisor** | 8080 | Container resources |
| **Wan22 Custom** | 9200 | Video generation, costs, app-specific |

## 🎯 Key Metrics Monitored

### 🖥️ GPU Metrics
- **Utilization**: Real-time GPU usage percentage
- **Memory**: VRAM usage (used/total)
- **Temperature**: GPU temperature with alerts
- **Power**: Power consumption in watts
- **Clock Speeds**: SM and memory clocks

### 📊 System Metrics
- **CPU Usage**: Per-core and aggregate CPU utilization
- **Memory**: System RAM usage and availability
- **Disk I/O**: Storage usage and performance
- **Network**: Traffic and connection statistics

### 🎬 Wan 2.2 Application Metrics
- **Video Generations**: Count and success rate
- **Generation Time**: Duration per video creation
- **Error Rate**: Failed generation attempts
- **Cost Tracking**: Session duration and estimated costs
- **Process Health**: Application status and resource usage

### 💰 Cost Management
- **Session Duration**: Hours of active usage
- **Estimated Costs**: Real-time cost calculation
- **Hourly Rate**: Configurable Thunder Compute pricing
- **Long-running Session Alerts**: Prevent cost overruns

## 🚨 Alerting Rules

The system includes pre-configured alerts for:

### Critical Alerts
- GPU temperature > 90°C
- Disk space < 10%
- Service downtime
- High error rates

### Warning Alerts
- GPU temperature > 85°C
- GPU memory usage > 95%
- High CPU usage > 80%
- Long video generation times

### Cost Alerts
- Session running > 8 hours
- Estimated hourly cost > $5.00

## 🔧 Configuration

### Environment Variables

Create or modify `.env` file:

```bash
# Grafana
GF_SECURITY_ADMIN_PASSWORD=your_secure_password

# Prometheus
PROMETHEUS_RETENTION=15d

# Thunder Compute
THUNDER_COMPUTE_HOURLY_RATE=4.50

# Custom Metrics
WAN22_METRICS_PORT=9200
WAN22_LOG_PATH=/home/ubuntu/wan22-deployment/logs
```

### Custom Dashboard Configuration

Dashboards are auto-provisioned from `grafana/dashboards/`:
- `wan22-overview.json`: Main GPU and system dashboard
- Additional dashboards can be added as JSON files

## 📊 Dashboard Features

### Wan 2.2 Overview Dashboard

The main dashboard provides:

**Real-time Gauges:**
- 🌡️ GPU Temperature (color-coded thresholds)
- 💾 GPU Memory Usage (percentage)
- ⚡ GPU Utilization (performance indicator)  
- 🔌 Power Consumption (watts)

**Time Series Charts:**
- GPU metrics timeline
- System resource trends
- Cost accumulation over time
- Video generation performance

## 🛠️ Management Commands

### Start/Stop Services
```bash
# Start all services
docker compose -f docker-compose-monitoring.yml up -d

# Stop all services  
docker compose -f docker-compose-monitoring.yml down

# View logs
docker compose -f docker-compose-monitoring.yml logs -f

# Restart specific service
docker compose -f docker-compose-monitoring.yml restart grafana
```

### Update Configuration
```bash
# Reload Prometheus configuration
curl -X POST http://localhost:9090/-/reload

# Force recreate services
docker compose -f docker-compose-monitoring.yml up -d --force-recreate
```

### Data Management
```bash
# Backup Grafana dashboards
docker exec wan22-grafana grafana-cli admin export-dashboard

# View Prometheus data size
docker exec wan22-prometheus du -sh /prometheus

# Clean up old metrics (if needed)
docker volume rm monitoring_prometheus_data
```

## 🔍 Troubleshooting

### Common Issues

**Services Not Starting:**
```bash
# Check service status
docker compose -f docker-compose-monitoring.yml ps

# View service logs
docker compose -f docker-compose-monitoring.yml logs prometheus
```

**GPU Metrics Missing:**
```bash
# Verify NVIDIA Docker runtime
docker run --rm --gpus all nvidia/cuda:11.0-base-ubuntu20.04 nvidia-smi

# Check DCGM exporter logs
docker logs wan22-dcgm-exporter
```

**Custom Metrics Not Working:**
```bash
# Test custom exporter
curl http://localhost:9200/metrics

# Check exporter logs
docker logs wan22-custom-exporter
```

### Performance Optimization

**Reduce Memory Usage:**
```bash
# Adjust Prometheus retention
PROMETHEUS_RETENTION=7d ./deploy-monitoring.sh

# Reduce scrape frequency in prometheus.yml
scrape_interval: 30s
```

**Network Configuration:**
```bash
# Use host networking for better performance (optional)
network_mode: "host"
```

## 🔐 Security Considerations

### Production Deployment

1. **Change Default Passwords:**
   ```bash
   export GRAFANA_PASSWORD="your_secure_password"
   ```

2. **Enable HTTPS:**
   - Use reverse proxy (nginx/traefik)
   - Configure SSL certificates
   - Restrict port access

3. **Authentication:**
   - Configure LDAP/OAuth for Grafana
   - Set up Prometheus authentication
   - Use service mesh for internal communication

### Firewall Configuration
```bash
# Allow only necessary ports
sudo ufw allow 3000  # Grafana
sudo ufw allow 9090  # Prometheus (if needed externally)
```

## 📈 Extending the System

### Adding Custom Metrics

1. **Create New Exporter:**
   ```python
   # Example: wan22-custom-exporter.py
   from prometheus_client import Gauge, Counter
   
   video_queue_size = Gauge('wan22_video_queue_size', 'Videos in queue')
   ```

2. **Update Prometheus Config:**
   ```yaml
   scrape_configs:
     - job_name: 'custom-metrics'
       static_configs:
         - targets: ['localhost:9201']
   ```

### Additional Dashboards

Import community dashboards:
- **Node Exporter**: Dashboard ID 1860
- **NVIDIA GPU**: Dashboard ID 14574
- **Docker Containers**: Dashboard ID 193

## 💡 Best Practices

### Performance Monitoring
- Monitor GPU utilization for efficiency
- Track memory usage to prevent OOM errors
- Set up cost alerts for budget control
- Regular health checks for service availability

### Cost Optimization
- Use auto-shutdown alerts for long sessions
- Monitor actual vs. estimated costs
- Track generation efficiency metrics
- Set up budget thresholds

### Maintenance
- Regular backup of Grafana dashboards
- Monitor disk usage for metrics storage
- Update container images periodically
- Review and tune alert thresholds

## 🎉 Results

After deployment, you'll have:

✅ **Professional GPU monitoring** with real-time dashboards  
✅ **Comprehensive system metrics** for performance tracking  
✅ **Cost management** with session tracking and alerts  
✅ **Application-specific metrics** for Wan 2.2 performance  
✅ **Automated alerting** for critical issues  
✅ **Production-ready** monitoring infrastructure  

**Your Wan 2.2 deployment now has enterprise-grade monitoring capabilities!**