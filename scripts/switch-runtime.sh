#!/bin/bash

# Interactive script to switch between different container runtimes
# Helps users stop n8n on one runtime and start it on another

set -e

# Get the project root directory (parent of scripts/)
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_ROOT"

echo "n8n Runtime Switcher"
echo "===================="
echo ""
echo "This tool helps you switch between different container runtimes"
echo "while preserving your data and configuration."
echo ""

# Check if .env file exists
if [ ! -f .env ]; then
    echo "Error: .env file not found!"
    echo "Please copy .env.example to .env first:"
    echo "  cp .env.example .env"
    exit 1
fi

# Detect currently running instances
echo "Checking for running n8n instances..."
echo ""

RUNNING_COMPOSE=false
RUNNING_DOCKER=false
RUNNING_K8S=false

if docker compose ps 2>/dev/null | grep -q "n8n.*Up"; then
    RUNNING_COMPOSE=true
    echo "[✓] Docker Compose: Running"
elif docker compose ps 2>/dev/null | grep -q "n8n"; then
    echo "[○] Docker Compose: Stopped"
else
    echo "[ ] Docker Compose: Not configured"
fi

if docker ps --format '{{.Names}}' 2>/dev/null | grep -q '^n8n$'; then
    RUNNING_DOCKER=true
    echo "[✓] Docker CLI: Running"
else
    echo "[ ] Docker CLI: Not running"
fi

if command -v kubectl &>/dev/null && kubectl get pods 2>/dev/null | grep -q '^n8n'; then
    RUNNING_K8S=true
    echo "[✓] Kubernetes: Running"
elif command -v kubectl &>/dev/null; then
    echo "[ ] Kubernetes: Not running"
else
    echo "[ ] Kubernetes: kubectl not installed"
fi

echo ""

# If nothing is running
if [ "$RUNNING_COMPOSE" = false ] && [ "$RUNNING_DOCKER" = false ] && [ "$RUNNING_K8S" = false ]; then
    echo "No running n8n instances detected."
    echo ""
    echo "Which runtime would you like to start?"
    echo "1) Docker Compose (recommended)"
    echo "2) Docker CLI"
    echo "3) OrbStack"
    echo "4) Apple Container Tool"
    echo "5) Kubernetes"
    echo "6) Exit"
    echo ""
    read -p "Select option (1-6): " choice

    case $choice in
        1)
            echo ""
            echo "Starting with Docker Compose..."
            docker compose up -d
            echo ""
            echo "n8n started successfully!"
            echo "Access at: http://localhost:5678"
            ;;
        2)
            echo ""
            if [ -f "scripts/start-docker.sh" ]; then
                ./scripts/start-docker.sh
            else
                echo "Starting with Docker CLI..."
                docker run -d --name n8n -p 5678:5678 \
                    -v "${PWD}/data:/home/node/.n8n" \
                    -v "${PWD}/shared:/data/shared" \
                    -v "${PWD}/PANWEnterpriseCA2-G2-bundle.pem:/usr/local/share/ca-certificates/corporate-ca.crt:ro" \
                    -e NODE_EXTRA_CA_CERTS=/usr/local/share/ca-certificates/corporate-ca.crt \
                    --env-file .env \
                    docker.n8n.io/n8nio/n8n
                echo ""
                echo "n8n started successfully!"
                echo "Access at: http://localhost:5678"
            fi
            ;;
        3)
            echo ""
            if [ -f "scripts/start-orbstack.sh" ]; then
                ./scripts/start-orbstack.sh
            else
                echo "OrbStack uses Docker commands..."
                docker run -d --name n8n -p 5678:5678 \
                    -v "${PWD}/data:/home/node/.n8n" \
                    -v "${PWD}/shared:/data/shared" \
                    -v "${PWD}/PANWEnterpriseCA2-G2-bundle.pem:/usr/local/share/ca-certificates/corporate-ca.crt:ro" \
                    -e NODE_EXTRA_CA_CERTS=/usr/local/share/ca-certificates/corporate-ca.crt \
                    --env-file .env \
                    docker.n8n.io/n8nio/n8n
                echo ""
                echo "n8n started successfully!"
                echo "Access at: http://localhost:5678"
            fi
            ;;
        4)
            echo ""
            if [ -f "scripts/start-apple-container.sh" ]; then
                ./scripts/start-apple-container.sh
            else
                echo "Please run scripts/start-apple-container.sh manually"
            fi
            ;;
        5)
            echo ""
            echo "Applying Kubernetes configurations..."
            if [ -d "k8s" ]; then
                kubectl apply -f k8s/pvc.yaml
                kubectl apply -f k8s/configmap.yaml
                kubectl apply -f k8s/deployment.yaml
                kubectl apply -f k8s/service.yaml
                echo ""
                echo "n8n deployed to Kubernetes!"
                echo "Access with: kubectl port-forward service/n8n 5678:5678"
            else
                echo "Error: k8s/ directory not found"
            fi
            ;;
        6)
            echo "Exiting..."
            exit 0
            ;;
        *)
            echo "Invalid option"
            exit 1
            ;;
    esac
    exit 0
fi

# If something is running, offer to switch
echo "To switch runtimes, we need to stop the current instance."
echo ""
read -p "Stop current instance(s) and switch runtime? (y/N): " -n 1 -r
echo ""
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Operation cancelled."
    exit 0
fi

# Stop all running instances
echo ""
echo "Stopping running instances..."

if [ "$RUNNING_COMPOSE" = true ]; then
    echo "Stopping Docker Compose..."
    docker compose down
fi

if [ "$RUNNING_DOCKER" = true ]; then
    echo "Stopping Docker container..."
    docker stop n8n
    docker rm n8n 2>/dev/null || true
fi

if [ "$RUNNING_K8S" = true ]; then
    echo "Stopping Kubernetes deployment..."
    kubectl delete -f k8s/deployment.yaml 2>/dev/null || true
    kubectl delete -f k8s/service.yaml 2>/dev/null || true
fi

echo ""
echo "All instances stopped."
echo ""
echo "Which runtime would you like to start?"
echo "1) Docker Compose (recommended)"
echo "2) Docker CLI"
echo "3) OrbStack"
echo "4) Apple Container Tool"
echo "5) Kubernetes"
echo "6) Keep stopped"
echo ""
read -p "Select option (1-6): " choice

case $choice in
    1)
        echo ""
        echo "Starting with Docker Compose..."
        docker compose up -d
        echo ""
        echo "n8n started successfully!"
        echo "Access at: http://localhost:5678"
        ;;
    2)
        echo ""
        if [ -f "scripts/start-docker.sh" ]; then
            ./scripts/start-docker.sh
        else
            docker run -d --name n8n -p 5678:5678 \
                -v "${PWD}/data:/home/node/.n8n" \
                -v "${PWD}/shared:/data/shared" \
                -v "${PWD}/PANWEnterpriseCA2-G2-bundle.pem:/usr/local/share/ca-certificates/corporate-ca.crt:ro" \
                -e NODE_EXTRA_CA_CERTS=/usr/local/share/ca-certificates/corporate-ca.crt \
                --env-file .env \
                docker.n8n.io/n8nio/n8n
            echo ""
            echo "n8n started successfully!"
            echo "Access at: http://localhost:5678"
        fi
        ;;
    3)
        echo ""
        if [ -f "scripts/start-orbstack.sh" ]; then
            ./scripts/start-orbstack.sh
        else
            docker run -d --name n8n -p 5678:5678 \
                -v "${PWD}/data:/home/node/.n8n" \
                -v "${PWD}/shared:/data/shared" \
                -v "${PWD}/PANWEnterpriseCA2-G2-bundle.pem:/usr/local/share/ca-certificates/corporate-ca.crt:ro" \
                -e NODE_EXTRA_CA_CERTS=/usr/local/share/ca-certificates/corporate-ca.crt \
                --env-file .env \
                docker.n8n.io/n8nio/n8n
            echo ""
            echo "n8n started successfully!"
            echo "Access at: http://localhost:5678"
        fi
        ;;
    4)
        echo ""
        if [ -f "scripts/start-apple-container.sh" ]; then
            ./scripts/start-apple-container.sh
        else
            echo "Please run scripts/start-apple-container.sh manually"
        fi
        ;;
    5)
        echo ""
        echo "Applying Kubernetes configurations..."
        kubectl apply -f k8s/pvc.yaml
        kubectl apply -f k8s/configmap.yaml
        kubectl apply -f k8s/deployment.yaml
        kubectl apply -f k8s/service.yaml
        echo ""
        echo "n8n deployed to Kubernetes!"
        echo "Access with: kubectl port-forward service/n8n 5678:5678"
        ;;
    6)
        echo ""
        echo "n8n remains stopped."
        echo "Your data is preserved in ./data directory."
        ;;
    *)
        echo "Invalid option"
        exit 1
        ;;
esac

echo ""
echo "Runtime switch complete!"
echo ""
echo "Note: Your workflows, credentials, and data are preserved"
echo "in the ./data directory and work across all runtimes."
