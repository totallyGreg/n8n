#!/bin/bash

# Start n8n using Apple's container tool
# Configuration is loaded from .env file
# Data is persisted in ./data directory

# Ensure .env file exists
if [ ! -f .env ]; then
    echo "Error: .env file not found!"
    echo "Please copy .env.example to .env and configure your encryption key:"
    echo "  cp .env.example .env"
    exit 1
fi

# Ensure data directory exists
mkdir -p data
mkdir -p shared
mkdir -p certs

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

# Start container system (if not already running)
container system start

# Run n8n container
# - Loads environment from .env file
# - Mounts ./data to /home/node/.n8n for persistence
# - Mounts ./shared to /data/shared for shared files
# - Mounts ./certs directory for corporate certificate (Apple container only supports directory mounts)
# - Exposes port 5678
container run -it --rm \
  --name n8n \
  -p 5678:5678 \
  -v ${PWD}/data:/home/node/.n8n \
  -v ${PWD}/shared:/data/shared \
  -v ${PWD}/certs:/usr/local/share/ca-certificates:ro \
  -e NODE_EXTRA_CA_CERTS=/usr/local/share/ca-certificates/corporate-ca.crt \
  --env-file .env \
  docker.n8n.io/n8nio/n8n
