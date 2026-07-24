# Varritech Open Weights Deployment Kit
# Infrastructure as Code for self-hosted LLM inference
# Supports: GCP, AWS, Azure (select your provider below)

terraform {
  required_version = ">= 1.5.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }
}

variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "region" {
  description = "GCP Region"
  type        = string
  default     = "us-central1"
}

variable "gpu_node_count" {
  description = "Number of GPU nodes"
  type        = number
  default     = 2
}

variable "model_name" {
  description = "Model to deploy (e.g., Qwen2.5-72B-Instruct)"
  type        = string
  default     = "Qwen2.5-72B-Instruct"
}

provider "google" {
  project = var.project_id
  region  = var.region
}

# GPU-enabled compute instances
resource "google_compute_instance" "gpu_node" {
  count        = var.gpu_node_count
  name         = "llm-inference-${count.index}"
  machine_type = "a2-highgpu-2g"  # 2x NVIDIA A100 80GB
  
  zone = "${var.region}-a"
  
  boot_disk {
    initialize_params {
      image = "ubuntu-2204-jammy-v20240101"
      size  = 200
    }
  }
  
  guest_accelerator {
    type  = "nvidia-tesla-a100"
    count = 2
  }
  
  network_interface {
    network    = google_compute_network.vpc.name
    subnetwork = google_compute_subnetwork.subnet.name
    
    access_config {
      // Ephemeral public IP
    }
  }
  
  metadata_startup_script = templatefile("${path.module}/scripts/install-gpu.sh", {
    model_name = var.model_name
  })
  
  tags = ["llm-inference", "allow-health-checks", "allow-ssh"]
  
  lifecycle {
    prevent_destroy = false
  }
}

# VPC Network
resource "google_compute_network" "vpc" {
  name                    = "llm-inference-vpc"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "subnet" {
  name          = "llm-inference-subnet"
  ip_cidr_range = "10.0.1.0/24"
  region        = var.region
  network       = google_compute_network.vpc.id
}

# Firewall rules
resource "google_compute_firewall" "allow_health_checks" {
  name    = "allow-health-checks"
  network = google_compute_network.vpc.name
  
  allow {
    protocol = "tcp"
    ports    = ["8000", "8080"]
  }
  
  source_ranges = ["10.0.0.0/8", "35.191.0.0/16"]  // Internal + health checkers
}

resource "google_compute_firewall" "allow_ssh" {
  name    = "allow-ssh"
  network = google_compute_network.vpc.name
  
  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
  
  source_ranges = ["0.0.0.0/0"]  // Restrict to your IP in production
}

# Load balancer backend
resource "google_compute_instance_group" "gpu_nodes" {
  name       = "llm-inference-group"
  zone       = "${var.region}-a"
  instances  = google_compute_instance.gpu_node[*].self_link
  
  named_port {
    name = "inference"
    port = 8000
  }
}

resource "google_compute_health_check" "inference" {
  name = "llm-inference-health"
  
  http_health_check {
    port               = 8000
    request_path       = "/health"
    check_interval_sec = 10
    timeout_sec        = 5
    healthy_threshold  = 2
    unhealthy_threshold = 3
  }
}

resource "google_compute_backend_service" "inference_lb" {
  name                  = "llm-inference-lb"
  load_balancing_scheme = "INTERNAL_SELF_MANAGED"
  
  backend {
    group = google_compute_instance_group.gpu_nodes.instance_group
  }
  
  health_checks = [google_compute_health_check.inference.id]
}

# Outputs
output "instance_ips" {
  description = "External IPs of GPU instances"
  value       = google_compute_instance.gpu_node[*].network_interface[0].access_config[0].nat_ip
}

output "load_balancer_ip" {
  description = "Internal load balancer IP"
  value       = google_compute_backend_service.inference_lb.ip_address
}

output "deploy_command" {
  description = "Quick deployment instructions"
  value       = <<-EOT
    Deployment ready! 
    
    1. SSH into any instance: ssh ${google_compute_instance.gpu_node[0].name}
    2. Check model download status: docker logs -f model-downloader
    3. Access inference endpoint: http://${google_compute_backend_service.inference_lb.ip_address}:8000/v1
    
    API Documentation: http://${google_compute_backend_service.inference_lb.ip_address}:8000/docs
  EOT
}
