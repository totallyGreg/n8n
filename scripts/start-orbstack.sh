#!/bin/bash

# Start n8n using OrbStack
# OrbStack uses the same Docker commands, but runs more efficiently on macOS
# Configuration is loaded from .env file
# Data is persisted in ./data directory

set -e

# Get the project root directory (parent of scripts/)
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_ROOT"

echo "n8n OrbStack Launcher"
echo "====================="
echo ""

# Check if OrbStack is running
if ! docker info &>/dev/null; then
    echo "Error: OrbStack/Docker is not running!"
    echo "Please start OrbStack and try again."
    exit 1
fi

# Check if .env file exists
if [ ! -f .env ]; then
    echo "Error: .env file not found!"
    echo "Please copy .env.example to .env and configure your encryption key:"
    echo "  cp .env.example .env"
    echo "  # Then edit .env and set N8N_ENCRYPTION_KEY"
    exit 1
fi

# Ensure data directory exists
mkdir -p data
mkdir -p shared
mkdir -p certs
echo "Data directory: $PROJECT_ROOT/data"
echo "Shared directory: $PROJECT_ROOT/shared"

# Handle certificate files from certs directory
# Supports .pem and .crt files
shopt -s nullglob
certs_dir_certs=(certs/*.pem certs/*.crt)

# Combine all certificates in certs directory into a single bundle
# Exclude corporate-ca.crt from the bundle to avoid recursion
certs_to_bundle=()
for cert in "${certs_dir_certs[@]}"; do
    if [ "$(basename "$cert")" != "corporate-ca.crt" ]; then
        certs_to_bundle+=("$cert")
    fi
done

if [ ${#certs_to_bundle[@]} -gt 0 ]; then
    echo "Configuring ${#certs_to_bundle[@]} certificate(s) for n8n..."
    > certs/corporate-ca.crt
    for cert in "${certs_to_bundle[@]}"; do
        echo "  - $(basename "$cert")"
        cat "$cert" >> certs/corporate-ca.crt
    done
    echo "Certificates configured successfully"
else
    echo "No custom certificates found in certs directory"
fi

# Check if n8n container is already running
if docker ps --format '{{.Names}}' | grep -q '^n8n$'; then
    echo ""
    echo "Warning: n8n container is already running!"
    echo "Stop it with: docker stop n8n"
    exit 1
fi

echo ""
echo "Starting n8n with OrbStack..."
echo "Access at: http://localhost:5678"
echo ""
echo "To stop n8n:"
echo "  docker stop n8n"
echo ""
echo "Note: OrbStack provides better performance on macOS compared to Docker Desktop"
echo ""

# Run n8n container
# OrbStack uses the same Docker commands
docker run -it --rm \
  --name n8n \
  -p 5678:5678 \
  -v "${PROJECT_ROOT}/data:/home/node/.n8n" \
  -v "${PROJECT_ROOT}/shared:/data/shared" \
  -v "${PROJECT_ROOT}/certs:/usr/local/share/ca-certificates:ro" \
  -e NODE_EXTRA_CA_CERTS=/usr/local/share/ca-certificates/corporate-ca.crt \
  --env-file .env \
  docker.n8n.io/n8nio/n8n
