#!/bin/bash

# Import workflows into n8n from a JSON file
# Usage: ./import-workflows.sh [path-to-workflow-file.json]

set -e

# Get the project root directory (parent of scripts/)
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_ROOT"

echo "n8n Workflow Import"
echo "==================="
echo ""

# Check if n8n is running
if ! docker ps --format '{{.Names}}' | grep -q '^n8n$'; then
    echo "Error: n8n container is not running!"
    echo ""
    echo "Start n8n first with:"
    echo "  docker compose up -d"
    echo "  or"
    echo "  ./scripts/start-docker.sh"
    exit 1
fi

# Determine input file
if [ -z "$1" ]; then
    echo "No input file specified."
    echo ""
    echo "Looking for workflows in ./shared directory..."

    # List JSON files in shared directory
    if [ -d "shared" ] && [ "$(ls -A shared/*.json 2>/dev/null)" ]; then
        echo ""
        echo "Available workflow files:"
        ls -1 shared/*.json 2>/dev/null | nl
        echo ""
        read -p "Enter file number to import (or 0 to specify custom path): " choice

        if [ "$choice" = "0" ]; then
            read -p "Enter full path to workflow JSON file: " INPUT_FILE
        else
            INPUT_FILE=$(ls -1 shared/*.json 2>/dev/null | sed -n "${choice}p")
        fi
    else
        echo ""
        read -p "Enter path to workflow JSON file: " INPUT_FILE
    fi
else
    INPUT_FILE="$1"
fi

# Validate input file
if [ ! -f "$INPUT_FILE" ]; then
    echo "Error: File not found: $INPUT_FILE"
    exit 1
fi

echo ""
echo "Input file: $INPUT_FILE"
echo ""

# Copy file to shared directory if not already there
CONTAINER_PATH="/data/shared/import-temp-$(date +%s).json"
if [[ "$INPUT_FILE" != ./shared/* ]] && [[ "$INPUT_FILE" != shared/* ]]; then
    echo "Copying file to shared directory for container access..."
    TEMP_NAME="import-temp-$(date +%s).json"
    cp "$INPUT_FILE" "shared/$TEMP_NAME"
    CONTAINER_PATH="/data/shared/$TEMP_NAME"
    CLEANUP_TEMP=true
else
    # File is already in shared directory
    FILENAME=$(basename "$INPUT_FILE")
    CONTAINER_PATH="/data/shared/$FILENAME"
    CLEANUP_TEMP=false
fi

echo "Importing workflows into n8n..."
echo ""

# Import workflows
if docker exec n8n n8n import:workflow --input="$CONTAINER_PATH"; then
    echo ""
    echo "✓ Workflows imported successfully!"
    echo ""
    echo "Access your workflows at: http://localhost:5678/workflows"
else
    echo ""
    echo "✗ Import failed!"
    echo ""
    echo "Troubleshooting:"
    echo "  1. Check if the JSON file is valid"
    echo "  2. Check if workflows already exist (may cause conflicts)"
    echo "  3. Check n8n logs: docker logs n8n"

    # Cleanup temp file if needed
    if [ "$CLEANUP_TEMP" = true ]; then
        rm -f "shared/$TEMP_NAME"
    fi
    exit 1
fi

# Cleanup temp file if needed
if [ "$CLEANUP_TEMP" = true ]; then
    rm -f "shared/$TEMP_NAME"
    echo "Cleaned up temporary file"
fi

echo ""
echo "Import complete!"
