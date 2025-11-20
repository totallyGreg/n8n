#!/bin/bash

# Upgrade n8n to the latest version
# This script:
# 1. Creates a backup of your current data
# 2. Pulls the latest n8n Docker image
# 3. Recreates the container with the new version

set -e

# Get the project root directory (parent of scripts/)
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_ROOT"

echo "n8n Upgrade Script"
echo "=================="
echo ""

# Check if n8n is running
RUNNING_COMPOSE=false
RUNNING_DOCKER=false

if docker compose ps | grep -q "n8n.*Up"; then
    RUNNING_COMPOSE=true
    echo "Detected: n8n running via Docker Compose"
elif docker ps --format '{{.Names}}' | grep -q '^n8n$'; then
    RUNNING_DOCKER=true
    echo "Detected: n8n running via Docker CLI"
else
    echo "n8n is not currently running"
fi

echo ""
echo "This script will:"
echo "  1. Create a backup of your data"
echo "  2. Pull the latest n8n Docker image"
echo "  3. Restart n8n with the new version"
echo ""

read -p "Continue with upgrade? (y/N): " -n 1 -r
echo ""
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Upgrade cancelled."
    exit 0
fi

echo ""
echo "Step 1: Creating backup..."
echo "=========================="

# Create backup using existing script
if [ -f "scripts/backup-data.sh" ]; then
    # Run backup script non-interactively
    mkdir -p backups
    TIMESTAMP=$(date +%Y-%m-%d-%H%M%S)
    BACKUP_NAME="n8n-backup-${TIMESTAMP}"
    cp -R data "backups/${BACKUP_NAME}"
    echo "Backup created: backups/${BACKUP_NAME}"
else
    echo "Warning: backup-data.sh not found, creating simple backup..."
    mkdir -p backups
    TIMESTAMP=$(date +%Y-%m-%d-%H%M%S)
    cp -R data "backups/n8n-backup-${TIMESTAMP}"
    echo "Backup created: backups/n8n-backup-${TIMESTAMP}"
fi

echo ""
echo "Step 2: Pulling latest n8n image..."
echo "===================================="

# Pull the latest image
docker pull docker.n8n.io/n8nio/n8n:latest

echo ""
echo "Step 3: Restarting n8n..."
echo "========================="

if [ "$RUNNING_COMPOSE" = true ]; then
    echo "Restarting with Docker Compose..."
    docker compose up -d --force-recreate n8n
    echo ""
    echo "Waiting for n8n to be healthy..."
    sleep 5
    docker compose ps n8n
elif [ "$RUNNING_DOCKER" = true ]; then
    echo "Stopping current container..."
    docker stop n8n
    echo "Starting new container..."
    echo "Please run your start script manually:"
    echo "  ./scripts/start-docker.sh"
    echo "  or"
    echo "  ./scripts/start-orbstack.sh"
    exit 0
else
    echo "n8n was not running. You can start it now with:"
    echo "  docker compose up -d"
    echo "  or"
    echo "  ./scripts/start-docker.sh"
    exit 0
fi

echo ""
echo "Step 4: Verifying upgrade..."
echo "============================="

# Wait a bit for n8n to fully start
sleep 3

# Get the new version
if docker compose ps | grep -q "n8n.*Up"; then
    NEW_VERSION=$(docker exec n8n n8n --version 2>/dev/null || echo "Unable to determine version")
    echo "n8n version: $NEW_VERSION"
elif docker ps --format '{{.Names}}' | grep -q '^n8n$'; then
    NEW_VERSION=$(docker exec n8n n8n --version 2>/dev/null || echo "Unable to determine version")
    echo "n8n version: $NEW_VERSION"
fi

echo ""
echo "Upgrade Complete!"
echo "================="
echo ""
echo "n8n has been upgraded to the latest version."
echo "Access it at: http://localhost:5678"
echo ""
echo "If you encounter any issues:"
echo "  1. Check logs: docker compose logs n8n"
echo "  2. Restore backup: rm -rf data && cp -r backups/${BACKUP_NAME} data"
echo "  3. Restart: docker compose up -d"
echo ""
echo "Backup location: backups/${BACKUP_NAME}"
echo ""
