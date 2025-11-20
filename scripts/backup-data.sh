#!/bin/bash

# Backup n8n data directory
# Creates a timestamped backup of the entire ./data directory
# This includes the database, workflows, credentials, and execution history

set -e

# Get the project root directory (parent of scripts/)
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_ROOT"

echo "n8n Data Backup Utility"
echo "======================="
echo ""

# Check if data directory exists
if [ ! -d "data" ]; then
    echo "Error: data directory not found!"
    echo "Nothing to backup."
    exit 1
fi

# Create backups directory if it doesn't exist
mkdir -p backups

# Generate timestamp for backup
TIMESTAMP=$(date +%Y-%m-%d-%H%M%S)
BACKUP_NAME="n8n-backup-${TIMESTAMP}"
BACKUP_DIR="backups/${BACKUP_NAME}"

echo "Creating backup: $BACKUP_NAME"
echo ""

# Check if n8n is running
if docker ps --format '{{.Names}}' | grep -q '^n8n$'; then
    echo "Warning: n8n is currently running!"
    echo "For the most consistent backup, it's recommended to stop n8n first:"
    echo "  docker stop n8n"
    echo ""
    read -p "Continue with backup anyway? (y/N): " -n 1 -r
    echo ""
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Backup cancelled."
        exit 0
    fi
fi

# Create backup
echo "Backing up data directory..."
cp -R data "$BACKUP_DIR"

# Calculate backup size
BACKUP_SIZE=$(du -sh "$BACKUP_DIR" | cut -f1)

echo ""
echo "Backup completed successfully!"
echo "Location: $BACKUP_DIR"
echo "Size: $BACKUP_SIZE"
echo ""

# List all backups
echo "Available backups:"
ls -lh backups/ | tail -n +2 | awk '{print $9, "(" $5 ")"}'

echo ""
echo "To restore from this backup:"
echo "  1. Stop n8n: docker stop n8n"
echo "  2. Remove current data: rm -rf data"
echo "  3. Restore backup: cp -R $BACKUP_DIR data"
echo "  4. Start n8n again"
echo ""

# Optional: Create compressed archive
read -p "Create compressed archive (.tar.gz)? (y/N): " -n 1 -r
echo ""
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "Creating compressed archive..."
    tar -czf "backups/${BACKUP_NAME}.tar.gz" -C backups "${BACKUP_NAME}"
    ARCHIVE_SIZE=$(du -sh "backups/${BACKUP_NAME}.tar.gz" | cut -f1)
    echo "Archive created: backups/${BACKUP_NAME}.tar.gz ($ARCHIVE_SIZE)"
    echo ""
    read -p "Remove uncompressed backup? (y/N): " -n 1 -r
    echo ""
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        rm -rf "$BACKUP_DIR"
        echo "Uncompressed backup removed."
    fi
fi

echo ""
echo "Done!"
