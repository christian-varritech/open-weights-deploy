#!/bin/bash
# Varritech Open Weights Deployment Script
# One-command deployment for self-hosted LLM inference

set -e

# Configuration
MODEL_NAME="${MODEL_NAME:-Qwen2.5-72B-Instruct}"
GPU_COUNT="${GPU_COUNT:-2}"
CLOUD_PROVIDER="${CLOUD_PROVIDER:-gcp}"
REGION="${REGION:-us-central1}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --model)
            MODEL_NAME="$2"
            shift 2
            ;;
        --gpu-count)
            GPU_COUNT="$2"
            shift 2
            ;;
        --cloud)
            CLOUD_PROVIDER="$2"
            shift 2
            ;;
        --region)
            REGION="$2"
            shift 2
            ;;
        -h|--help)
            echo "Usage: ./deploy.sh [OPTIONS]"
            echo ""
            echo "Options:"
            echo "  --model NAME       Model to deploy (default: Qwen2.5-72B-Instruct)"
            echo "  --gpu-count N      Number of GPUs per node (default: 2)"
            echo "  --cloud PROVIDER   Cloud provider: gcp, aws, azure (default: gcp)"
            echo "  --region REGION    Cloud region (default: us-central1)"
            echo "  -h, --help         Show this help message"
            exit 0
            ;;
        *)
            log_error "Unknown option: $1"
            exit 1
            ;;
    esac
done

# Prerequisites check
log_info "Checking prerequisites..."

if ! command -v terraform &> /dev/null; then
    log_error "Terraform not found. Install from https://terraform.io/downloads"
    exit 1
fi

if ! command -v kubectl &> /dev/null; then
    log_warn "kubectl not found - skipping Kubernetes deployment"
    K8S_AVAILABLE=false
else
    K8S_AVAILABLE=true
fi

case $CLOUD_PROVIDER in
    gcp)
        if ! command -v gcloud &> /dev/null; then
            log_error "gcloud CLI not found. Install from https://cloud.google.com/sdk"
            exit 1
        fi
        log_info "Using GCP provider"
        ;;
    aws)
        if ! command -v aws &> /dev/null; then
            log_error "AWS CLI not found"
            exit 1
        fi
        log_info "Using AWS provider"
        ;;
    azure)
        if ! command -v az &> /dev/null; then
            log_error "Azure CLI not found"
            exit 1
        fi
        log_info "Using Azure provider"
        ;;
    *)
        log_error "Unsupported cloud provider: $CLOUD_PROVIDER"
        exit 1
        ;;
esac

# Deploy infrastructure
log_info "Deploying infrastructure with Terraform..."

cd terraform

terraform init
terraform plan \
    -var="gpu_node_count=$GPU_COUNT" \
    -var="model_name=$MODEL_NAME" \
    -var="region=$REGION" \
    -out=tfplan

log_warn "Review the plan above. Applying in 5 seconds..."
sleep 5

terraform apply tfplan

INSTANCE_IPS=$(terraform output -raw instance_ips | tr -d '[]' | tr ',' '\n')
LOAD_BALANCER_IP=$(terraform output -raw load_balancer_ip)

cd ..

log_info "Infrastructure deployed!"
echo ""
echo "======================================"
echo "Deployment Summary"
echo "======================================"
echo "Model: $MODEL_NAME"
echo "GPU Nodes: $GPU_COUNT"
echo "Cloud: $CLOUD_PROVIDER"
echo "Region: $REGION"
echo ""
echo "Instance IPs: $INSTANCE_IPS"
echo "Load Balancer: $LOAD_BALANCER_IP"
echo ""
echo "Next steps:"
echo "  1. SSH into an instance to monitor model download"
echo "  2. Wait ~10-15 minutes for model weights to download"
echo "  3. Access API at http://$LOAD_BALANCER_IP:8000/v1"
echo "  4. View docs at http://$LOAD_BALANCER_IP:8000/docs"
echo ""
echo "======================================"

# Deploy to Kubernetes if available
if [ "$K8S_AVAILABLE" = true ]; then
    log_info "Deploying to Kubernetes cluster..."
    
    kubectl apply -f kubernetes/
    
    log_info "Waiting for deployment to be ready..."
    kubectl rollout status deployment/vllm-inference --timeout=300s
    
    log_info "Deployment complete!"
fi

log_info "Done! Check README.md for usage examples."
