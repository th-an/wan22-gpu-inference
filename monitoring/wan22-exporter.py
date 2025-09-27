#!/usr/bin/env python3
"""
Wan 2.2 Custom Metrics Exporter
Exports application-specific metrics to Prometheus
"""

import os
import time
import json
import re
from datetime import datetime, timedelta
from pathlib import Path
import threading
from typing import Dict, List, Optional

from prometheus_client import start_http_server, Gauge, Counter, Histogram
import psutil


class Wan22MetricsExporter:
    def __init__(self, port: int = 9200, log_path: str = "/app/wan22-deployment/logs"):
        self.port = port
        self.log_path = Path(log_path)
        self.wan22_process_name = "python.*app"
        
        # Cost tracking
        self.start_time = time.time()
        self.hourly_rate = 4.50  # Thunder Compute A100 rate
        
        # Prometheus metrics
        self.setup_metrics()
        
    def setup_metrics(self):
        """Initialize Prometheus metrics"""
        # GPU and system metrics
        self.gpu_utilization = Gauge('wan22_gpu_utilization_percent', 'GPU utilization percentage')
        self.gpu_memory_used = Gauge('wan22_gpu_memory_used_bytes', 'GPU memory used in bytes')
        self.gpu_memory_total = Gauge('wan22_gpu_memory_total_bytes', 'GPU memory total in bytes')
        self.gpu_temperature = Gauge('wan22_gpu_temperature_celsius', 'GPU temperature in celsius')
        self.gpu_power_usage = Gauge('wan22_gpu_power_watts', 'GPU power usage in watts')
        
        # Application metrics
        self.video_generations_total = Counter('wan22_video_generations_total', 'Total number of video generations')
        self.video_generation_errors = Counter('wan22_video_generation_errors_total', 'Total video generation errors')
        self.video_generation_duration = Histogram('wan22_video_generation_duration_seconds', 'Video generation duration')
        
        # System metrics
        self.wan22_process_cpu = Gauge('wan22_process_cpu_percent', 'CPU usage of Wan22 process')
        self.wan22_process_memory = Gauge('wan22_process_memory_bytes', 'Memory usage of Wan22 process')
        self.wan22_process_running = Gauge('wan22_process_running', 'Whether Wan22 process is running')
        
        # Cost and session metrics
        self.session_duration_hours = Gauge('wan22_session_duration_hours', 'Session duration in hours')
        self.estimated_cost_usd = Gauge('wan22_estimated_cost_usd', 'Estimated cost in USD')
        self.estimated_hourly_cost_usd = Gauge('wan22_estimated_hourly_cost_usd', 'Estimated hourly cost in USD')
        
        # Video quality metrics
        self.generated_video_count = Gauge('wan22_generated_videos_count', 'Number of generated videos')
        self.avg_video_size_mb = Gauge('wan22_avg_video_size_mb', 'Average video size in MB')
        
    def get_nvidia_smi_info(self) -> Optional[Dict]:
        """Get GPU information from nvidia-smi"""
        try:
            import subprocess
            result = subprocess.run([
                'nvidia-smi', 
                '--query-gpu=utilization.gpu,memory.used,memory.total,temperature.gpu,power.draw',
                '--format=csv,noheader,nounits'
            ], capture_output=True, text=True, timeout=10)
            
            if result.returncode == 0:
                values = [float(x.strip()) for x in result.stdout.strip().split(',')]
                return {
                    'utilization': values[0],
                    'memory_used': values[1] * 1024 * 1024,  # Convert MB to bytes
                    'memory_total': values[2] * 1024 * 1024,  # Convert MB to bytes
                    'temperature': values[3],
                    'power': values[4]
                }
        except Exception as e:
            print(f"Error getting GPU info: {e}")
        return None
    
    def get_wan22_process_info(self) -> Optional[Dict]:
        """Get Wan22 process information"""
        try:
            for proc in psutil.process_iter(['pid', 'name', 'cmdline', 'cpu_percent', 'memory_info']):
                if proc.info['cmdline']:
                    cmdline = ' '.join(proc.info['cmdline'])
                    if re.search(self.wan22_process_name, cmdline):
                        return {
                            'running': True,
                            'cpu_percent': proc.info['cpu_percent'],
                            'memory_bytes': proc.info['memory_info'].rss if proc.info['memory_info'] else 0
                        }
        except Exception as e:
            print(f"Error getting process info: {e}")
        
        return {'running': False, 'cpu_percent': 0, 'memory_bytes': 0}
    
    def parse_log_files(self) -> Dict:
        """Parse log files for application metrics"""
        metrics = {
            'video_generations': 0,
            'errors': 0,
            'generation_times': [],
            'avg_generation_time': 0
        }
        
        try:
            if not self.log_path.exists():
                return metrics
                
            # Look for log files
            log_files = list(self.log_path.glob("*.log")) + list(self.log_path.glob("**/*.log"))
            
            for log_file in log_files:
                try:
                    with open(log_file, 'r') as f:
                        content = f.read()
                        
                        # Count video generations
                        generations = len(re.findall(r'Video generated:', content))
                        metrics['video_generations'] += generations
                        
                        # Count errors
                        errors = len(re.findall(r'Error|ERROR|Failed|Exception', content))
                        metrics['errors'] += errors
                        
                        # Extract generation times (if logged)
                        time_matches = re.findall(r'generation took (\d+\.?\d*) seconds', content)
                        for match in time_matches:
                            metrics['generation_times'].append(float(match))
                            
                except Exception as e:
                    print(f"Error reading log file {log_file}: {e}")
                    
            if metrics['generation_times']:
                metrics['avg_generation_time'] = sum(metrics['generation_times']) / len(metrics['generation_times'])
                
        except Exception as e:
            print(f"Error parsing logs: {e}")
            
        return metrics
    
    def count_generated_videos(self) -> Dict:
        """Count generated video files"""
        try:
            video_extensions = ['.mp4', '.avi', '.mov', '.mkv']
            video_count = 0
            total_size = 0
            
            # Look in common output directories
            search_paths = [
                Path("/app/wan22-deployment/Wan2.2"),
                Path("/home/ubuntu/wan22-deployment/Wan2.2"),
                Path("./outputs")
            ]
            
            for search_path in search_paths:
                if search_path.exists():
                    for ext in video_extensions:
                        video_files = list(search_path.rglob(f"*{ext}"))
                        video_count += len(video_files)
                        
                        for video_file in video_files:
                            try:
                                total_size += video_file.stat().st_size
                            except:
                                pass
            
            avg_size_mb = (total_size / (1024 * 1024) / video_count) if video_count > 0 else 0
            
            return {
                'count': video_count,
                'avg_size_mb': avg_size_mb
            }
        except Exception as e:
            print(f"Error counting videos: {e}")
            return {'count': 0, 'avg_size_mb': 0}
    
    def calculate_costs(self) -> Dict:
        """Calculate session costs"""
        current_time = time.time()
        session_duration = (current_time - self.start_time) / 3600  # hours
        estimated_cost = session_duration * self.hourly_rate
        
        return {
            'session_duration_hours': session_duration,
            'estimated_cost_usd': estimated_cost,
            'hourly_rate_usd': self.hourly_rate
        }
    
    def update_metrics(self):
        """Update all metrics"""
        try:
            # GPU metrics
            gpu_info = self.get_nvidia_smi_info()
            if gpu_info:
                self.gpu_utilization.set(gpu_info['utilization'])
                self.gpu_memory_used.set(gpu_info['memory_used'])
                self.gpu_memory_total.set(gpu_info['memory_total'])
                self.gpu_temperature.set(gpu_info['temperature'])
                self.gpu_power_usage.set(gpu_info['power'])
            
            # Process metrics
            process_info = self.get_wan22_process_info()
            self.wan22_process_running.set(1 if process_info['running'] else 0)
            self.wan22_process_cpu.set(process_info['cpu_percent'])
            self.wan22_process_memory.set(process_info['memory_bytes'])
            
            # Application metrics
            log_metrics = self.parse_log_files()
            # Note: These are counters, so we need to track increments
            # For now, just set gauges for demonstration
            
            # Video metrics
            video_metrics = self.count_generated_videos()
            self.generated_video_count.set(video_metrics['count'])
            self.avg_video_size_mb.set(video_metrics['avg_size_mb'])
            
            # Cost metrics
            cost_metrics = self.calculate_costs()
            self.session_duration_hours.set(cost_metrics['session_duration_hours'])
            self.estimated_cost_usd.set(cost_metrics['estimated_cost_usd'])
            self.estimated_hourly_cost_usd.set(cost_metrics['hourly_rate_usd'])
            
        except Exception as e:
            print(f"Error updating metrics: {e}")
    
    def run(self):
        """Start the metrics server"""
        print(f"Starting Wan 2.2 metrics exporter on port {self.port}")
        start_http_server(self.port)
        
        while True:
            self.update_metrics()
            time.sleep(15)  # Update every 15 seconds


def main():
    port = int(os.getenv('WAN22_METRICS_PORT', '9200'))
    log_path = os.getenv('WAN22_LOG_PATH', '/app/wan22-deployment/logs')
    
    exporter = Wan22MetricsExporter(port=port, log_path=log_path)
    exporter.run()


if __name__ == '__main__':
    main()