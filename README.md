# Wan 2.2 Deployment Project

State-of-the-art deployment of the Wan 2.2 generative AI video model suite on high-performance cloud GPU infrastructure.

## Overview

This project provides a complete deployment solution for the Wan 2.2 T2V-A14B model, featuring:

- **High-Performance Inference**: Optimized for NVIDIA A100 80GB GPUs
- **Web Interface**: User-friendly Gradio-based UI for text-to-video generation
- **Professional Monitoring**: Prometheus + Grafana stack with GPU metrics and alerting
- **Production Ready**: Containerized deployment with public access via Cloudflare tunnels
- **Cost Management**: Real-time cost tracking and automated shutdown protection
- **Scalable Architecture**: Support for multi-GPU inference and advanced optimizations

## Project Structure

```
├── app.py                 # Main Gradio web application
├── requirements.txt       # Python dependencies
├── Dockerfile            # Container configuration
├── docker-compose.yml    # Multi-service deployment
├── scripts/              # Deployment and utility scripts
├── configs/              # Configuration files
├── monitoring/           # Professional monitoring stack (Prometheus + Grafana)
└── docs/                 # Documentation and deployment guides
```

## Quick Start

### Phase 1: Local Development (Offline)
1. Clone this repository
2. Set up development environment
3. Test Gradio interface locally

### Phase 2: Cloud Deployment (Online)
1. Provision Thunder Compute A100 instance
2. Deploy model and dependencies
3. Launch web interface

## Requirements

- **GPU**: NVIDIA A100 with 80GB VRAM (recommended)
- **Storage**: 100GB+ disk space for model weights
- **Memory**: 32GB+ system RAM
- **Network**: High-bandwidth connection for model downloads

## Documentation

- [Deployment Guide](docs/deployment-guide.md)
- [Configuration Options](docs/configuration.md)
- [Troubleshooting](docs/troubleshooting.md)

## Model Information

- **Base Model**: Wan 2.2 T2V-A14B
- **Architecture**: Mixture of Experts (MoE)
- **Output**: 720p video generation from text prompts
- **Features**: Cinematic-level aesthetics, superior motion generation

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Contributing

Please read [CONTRIBUTING.md](CONTRIBUTING.md) for details on our code of conduct and the process for submitting pull requests.

## Acknowledgments

- Wan-Video team for the original Wan 2.2 model
- Thunder Compute for high-performance GPU infrastructure
- Gradio team for the web interface framework