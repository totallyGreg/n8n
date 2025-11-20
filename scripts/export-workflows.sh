#!/bin/bash

# Export workflows from n8n to a JSON file
# Usage: ./export-workflows.sh [output-file.json]

set -e

# Get the project root directory (parent of scripts/)
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_ROOT"

echo "n8n Workflow Export"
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

# Create shared directory if it doesn't exist
mkdir -p shared

# Determine output file
if [ -z "$1" ]; then
    TIMESTAMP=$(date +%Y-%m-%d-%H%M%S)
    OUTPUT_FILE="shared/workflows-export-${TIMESTAMP}.json"
    echo "No output file specified, using: $OUTPUT_FILE"
else
    OUTPUT_FILE="$1"
    # If output file is not in shared directory, we'll need to copy it later
    if [[ "$OUTPUT_FILE" != ./shared/* ]] && [[ "$OUTPUT_FILE" != shared/* ]]; then
        TEMP_OUTPUT="shared/export-temp-$(date +%s).json"
        MOVE_AFTER_EXPORT=true
    else
        TEMP_OUTPUT="$OUTPUT_FILE"
        MOVE_AFTER_EXPORT=false
    fi
fi

# Use shared directory path for container access
if [ "$MOVE_AFTER_EXPORT" = true ]; then
    CONTAINER_PATH="/data/shared/$(basename "$TEMP_OUTPUT")"
else
    CONTAINER_PATH="/data/shared/$(basename "$OUTPUT_FILE")"
fi

echo ""
echo "Exporting all workflows from n8n..."
echo ""

# Export workflows
if docker exec n8n n8n export:workflow --all --output="$CONTAINER_PATH"; then
    echo ""

    # Move file if needed
    if [ "$MOVE_AFTER_EXPORT" = true ]; then
        mv "$TEMP_OUTPUT" "$OUTPUT_FILE"
        echo "✓ Workflows exported successfully to: $OUTPUT_FILE"
    else
        echo "✓ Workflows exported successfully to: $OUTPUT_FILE"
    fi

    # Get file size
    FILE_SIZE=$(du -h "$OUTPUT_FILE" | cut -f1)
    echo ""
    echo "Export details:"
    echo "  File: $OUTPUT_FILE"
    echo "  Size: $FILE_SIZE"
    echo ""
    echo "You can import these workflows with:"
    echo "  ./scripts/import-workflows.sh $OUTPUT_FILE"
    echo ""
    echo "Or share this file with another n8n instance."
else
    echo ""
    echo "✗ Export failed!"
    echo ""
    echo "Troubleshooting:"
    echo "  1. Check if you have any workflows created"
    echo "  2. Check n8n logs: docker logs n8n"
    echo "  3. Try exporting a specific workflow ID instead of --all"

    # Cleanup temp file if it exists
    if [ "$MOVE_AFTER_EXPORT" = true ] && [ -f "$TEMP_OUTPUT" ]; then
        rm -f "$TEMP_OUTPUT"
    fi
    exit 1
fi

echo "Export complete!"
