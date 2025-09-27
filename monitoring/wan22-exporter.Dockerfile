FROM python:3.11-slim

# Install system dependencies
RUN apt-get update && apt-get install -y \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Install Python dependencies
RUN pip install --no-cache-dir \
    prometheus_client \
    psutil

# Create app directory
WORKDIR /app

# Copy the exporter script
COPY wan22-exporter.py /app/

# Create logs directory
RUN mkdir -p /app/wan22-deployment/logs

# Expose metrics port
EXPOSE 9200

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
    CMD curl -f http://localhost:9200/metrics || exit 1

# Run the exporter
CMD ["python", "wan22-exporter.py"]