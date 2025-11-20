# n8n Portable Setup Plan

This document outlines a portable configuration approach for running n8n locally across different container runtimes while maintaining consistent configuration and data.

## Quick Start

Get n8n running in under 2 minutes:

```bash
# 1. Copy environment template and generate encryption key
cp .env.example .env
echo "N8N_ENCRYPTION_KEY=$(openssl rand -base64 32)" >> .env

# 2. Start n8n with Docker Compose
docker compose up -d

# 3. Access n8n
open http://localhost:5678
```

For detailed setup and runtime-specific instructions, see [Running n8n Across Different Runtimes](#running-n8n-across-different-runtimes).

## Table of Contents

- [Overview](#overview)
- [Prerequisites](#prerequisites)
- [Architecture](#architecture)
- [Critical Configuration](#critical-configuration)
- [Running n8n Across Different Runtimes](#running-n8n-across-different-runtimes)
- [Switching Between Runtimes](#switching-between-runtimes)
- [Advanced Features](#advanced-features)
- [Backup Strategy](#backup-strategy)
- [Upgrading](#upgrading)
- [Security Considerations](#security-considerations)
- [Troubleshooting](#troubleshooting)
- [Migration to Production](#migration-to-production)

## Overview

This setup allows you to run n8n using any of the following runtimes while sharing the same configuration and data:
- Docker (via Docker CLI)
- Docker Compose (recommended for local development)
- OrbStack (optimized for macOS)
- Apple's Container Tool
- Kubernetes (for production or multi-node setups)

## Prerequisites

Before starting, ensure you have:

- **Docker** (v20.10 or higher) or **OrbStack** installed
  - [Install Docker Desktop](https://www.docker.com/products/docker-desktop/)
  - [Install OrbStack](https://orbstack.dev/) (macOS alternative, faster)
- **Git** (for cloning workflows or version control)
- **At least 2GB free disk space** for Docker images and data
- **macOS, Linux, or Windows with WSL2** (for container support)
- **OpenSSL** (for generating encryption keys) - pre-installed on macOS/Linux

Optional:
- **kubectl** (for Kubernetes deployments)
- **PostgreSQL client** (if using external PostgreSQL database)

## Architecture

### Core Principles

1. **Single Data Directory**: All n8n data (database, custom nodes, binary files) is stored in `./data` which is mounted to `/home/node/.n8n` in the container
2. **Portable Database**: SQLite is used for simplicity - the entire database is a single file
3. **Environment-based Configuration**: All settings are defined via environment variables in `.env`
4. **Consistent Encryption Key**: The same encryption key must be used across all runtimes to decrypt credentials

### Directory Structure

```
/Users/gregwilliams/Documents/PAN_Projects/n8n/
├── README.md                  # Quick start guide
├── PLAN.md                    # This file - comprehensive documentation
├── .env                       # Your environment variables (copy from .env.example)
├── .env.example               # Template with all available options
├── .gitignore                 # Git ignore file
├── docker-compose.yml         # Docker Compose configuration
├── data/                      # Persistent data directory (mounted to /home/node/.n8n)
│   ├── database.sqlite        # SQLite database (workflows, credentials, executions)
│   ├── nodes/                 # Custom community nodes
│   ├── .cache/                # n8n cache
│   └── binaryData/            # Binary files from workflow executions
├── shared/                    # Shared directory for file access (mounted to /data/shared)
│   └── README.md              # Instructions for using shared directory
├── backups/                   # Backup directory (created by backup-data.sh)
├── k8s/                       # Kubernetes configurations
│   ├── configmap.yaml         # Environment configuration
│   ├── pvc.yaml               # Persistent volume claim
│   ├── deployment.yaml        # n8n deployment
│   └── service.yaml           # n8n service
└── scripts/                   # Helper scripts
    ├── start-docker.sh        # Start with Docker
    ├── start-orbstack.sh      # Start with OrbStack
    ├── start-apple-container.sh # Start with Apple Container Tool
    ├── backup-data.sh         # Backup data directory
    ├── upgrade.sh             # Upgrade to latest n8n version
    ├── switch-runtime.sh      # Interactive runtime switcher
    ├── import-workflows.sh    # Import workflow templates
    └── export-workflows.sh    # Export workflows to file
```

## Critical Configuration

### Encryption Key

The `N8N_ENCRYPTION_KEY` is the most critical configuration value. This key is used to encrypt credentials in the database.

**IMPORTANT**:
- This key must remain consistent across all environments
- If you change or lose this key, you will not be able to decrypt existing credentials
- Generate a secure key and store it safely

To generate a secure encryption key:
```bash
openssl rand -base64 32
```

### Database Configuration

This setup uses SQLite for maximum portability:
- **Database Location**: `./data/database.sqlite`
- **Advantages**: Single file, easy to backup, no external dependencies
- **Container Path**: `/home/node/.n8n/database.sqlite`

#### SQLite Performance Settings

For optimal SQLite performance, configure connection pooling:

```bash
# Add to .env file
DB_SQLITE_POOL_SIZE=10
```

**Why this matters**:
- Enables read connection pooling for better concurrent performance
- This setting will be **required** in future n8n versions
- A pool size of 10 is recommended for most use cases
- Higher values may improve performance for high-concurrency workflows

**Important**: Running SQLite without a connection pool is deprecated and will no longer be supported in upcoming releases. See the [n8n database configuration docs](https://docs.n8n.io/hosting/configuration/environment-variables/database/#sqlite) for more details.

#### Switching to PostgreSQL

If you need PostgreSQL for production use, you can modify the configuration to use an external database.

### Data Persistence

The `./data` directory contains everything n8n needs:
- **database.sqlite** - All workflows, credentials, and execution history
- **nodes/** - Custom community nodes you install
- **binaryData/** - Files from workflow executions (if `N8N_BINARY_DATA_MODE=filesystem`)
- **.cache/** - n8n cache for faster startup

## Configuration Best Practices & Deprecations

### Recommended Configuration Settings

Based on current n8n best practices and deprecation warnings, the following settings are recommended for new installations:

#### File Permissions Security
```bash
# Enforce secure file permissions for n8n settings (recommended)
N8N_ENFORCE_SETTINGS_FILE_PERMISSIONS=true
```

**Why**: n8n settings files should have restricted permissions (0600) to prevent unauthorized access. This setting ensures n8n automatically enforces proper permissions.

#### SQLite Performance
```bash
# Enable connection pooling for SQLite (required for future versions)
DB_SQLITE_POOL_SIZE=10
```

**Why**: Running SQLite without a pool of read connections is deprecated and will be required in future versions. A pool size of 10 provides good performance for most use cases.

#### Task Runners
```bash
# Enable task runners (will be default in future versions)
N8N_RUNNERS_ENABLED=true
```

**Why**: Task runners improve workflow execution performance and reliability. This will become the default in future n8n versions.

#### Security Settings
```bash
# Block environment variable access in Code nodes (future default: true)
N8N_BLOCK_ENV_ACCESS_IN_NODE=false

# Disable bare Git repositories for security (recommended)
N8N_GIT_NODE_DISABLE_BARE_REPOS=true
```

**Why**:
- Blocking env access prevents accidental exposure of sensitive environment variables through Code nodes. Set to `false` only if you need this access.
- Bare Git repositories pose security risks. Disable them unless specifically needed.

### Deprecated Settings to Remove

The following environment variables are deprecated and should be removed from your `.env` file:

#### N8N_BINARY_DATA_TTL (Deprecated)
```bash
# REMOVE THIS - No longer needed
# N8N_BINARY_DATA_TTL=24
```

**Why**: n8n now manages binary data TTL automatically. This variable is no longer used and will be removed in future versions.

### Migration Guide

If you see deprecation warnings on startup, follow these steps:

1. **Open your `.env` file**
2. **Remove** the `N8N_BINARY_DATA_TTL` line if present
3. **Add** the recommended settings listed above
4. **Restart n8n** to apply changes:
   ```bash
   docker compose restart
   ```

For detailed information on each deprecation, see the [n8n configuration documentation](https://docs.n8n.io/hosting/configuration/environment-variables/).

## Running n8n Across Different Runtimes

### Setup (One-time)

1. Copy the environment template:
   ```bash
   cp .env.example .env
   ```

2. Edit `.env` and set your encryption key:
   ```bash
   N8N_ENCRYPTION_KEY=<your-secure-key-here>
   ```

3. Create the data directory:
   ```bash
   mkdir -p data
   chmod 755 data
   ```

### Docker CLI

```bash
./scripts/start-docker.sh
```

Or manually:
```bash
docker run -it --rm \
  --name n8n \
  -p 5678:5678 \
  -v ${PWD}/data:/home/node/.n8n \
  --env-file .env \
  docker.n8n.io/n8nio/n8n
```

### Docker Compose

```bash
docker compose up -d
```

To stop:
```bash
docker compose down
```

### OrbStack

OrbStack uses the same Docker commands:
```bash
./scripts/start-orbstack.sh
```

Or use Docker Compose as shown above.

### Apple's Container Tool

```bash
./scripts/start-apple-container.sh
```

Or manually:
```bash
container run -it --rm \
  --name n8n \
  -p 5678:5678 \
  -v ${PWD}/data:/home/node/.n8n \
  -v ${PWD}/shared:/data/shared \
  --env-file .env \
  docker.n8n.io/n8nio/n8n
```

### Kubernetes

1. Update `k8s/configmap.yaml` with your configuration
2. Apply the configurations:
   ```bash
   kubectl apply -f k8s/pvc.yaml
   kubectl apply -f k8s/configmap.yaml
   kubectl apply -f k8s/deployment.yaml
   kubectl apply -f k8s/service.yaml
   ```

3. Access n8n:
   ```bash
   kubectl port-forward service/n8n 5678:5678
   ```

## Switching Between Runtimes

You can freely switch between different container runtimes without any data loss:

1. **Stop the current runtime**
   - Docker: `docker stop n8n`
   - Docker Compose: `docker compose down`
   - Kubernetes: `kubectl delete -f k8s/`

2. **Start with a different runtime** (see commands above)

3. **Access n8n** at http://localhost:5678

Your workflows, credentials, and execution history will be preserved because they're all stored in `./data`.

## Advanced Features

### Shared Directory for File Access

The `./shared` directory is mounted to `/data/shared` in the container, allowing easy file exchange between your host machine and n8n workflows.

**Use cases:**
- Read/write CSV, JSON, or text files in workflows
- Process images or PDFs
- Export workflow results to files
- Import data from local files

**Example usage in workflows:**
- **Read File node**: Use path `/data/shared/input.csv`
- **Write Binary File node**: Save to `/data/shared/output.pdf`
- **Access from host**: Files appear in `./shared/` directory

See `shared/README.md` for more examples.

### Using PostgreSQL Instead of SQLite

For better performance and production use, switch to PostgreSQL:

1. **Update docker-compose.yml** - Uncomment the PostgreSQL service section
2. **Update .env** - Change database configuration:
   ```bash
   DB_TYPE=postgresdb
   DB_POSTGRESDB_DATABASE=n8n
   DB_POSTGRESDB_HOST=postgres
   DB_POSTGRESDB_PORT=5432
   DB_POSTGRESDB_USER=n8n
   DB_POSTGRESDB_PASSWORD=your_secure_password
   ```
3. **Start services** - `docker compose up -d`

**Migrating from SQLite to PostgreSQL:**
```bash
# Export workflows from SQLite instance
n8n export:workflow --all --output=./backups/workflows.json

# Switch to PostgreSQL (update .env and docker-compose.yml)
docker compose down
docker compose up -d

# Import workflows to PostgreSQL instance
n8n import:workflow --input=./backups/workflows.json
```

### Adding Additional Services

#### Redis for Queue Mode

For high-performance workflow execution:

1. **Uncomment Redis service** in docker-compose.yml
2. **Update .env:**
   ```bash
   EXECUTIONS_MODE=queue
   QUEUE_BULL_REDIS_HOST=redis
   QUEUE_BULL_REDIS_PORT=6379
   ```
3. **Restart services:** `docker compose up -d`

#### Ollama for Local AI/LLM

Run AI models locally alongside n8n:

1. **Add Ollama service** to docker-compose.yml (see example in n8n AI starter kit)
2. **Update .env:** `OLLAMA_HOST=ollama:11434`
3. **Pull AI models:** `docker exec -it ollama ollama pull llama2`
4. **Use in workflows:** Connect to `http://ollama:11434`

**macOS Note:** If running Ollama natively on macOS, use `host.docker.internal:11434` instead.

#### Qdrant for Vector Database

For AI embeddings and semantic search:

1. **Add Qdrant service** to docker-compose.yml
2. **Access in workflows:** `http://qdrant:6333`
3. **Use with AI nodes** for RAG (Retrieval-Augmented Generation)

### Workflow Import/Export

**Export workflows:**
```bash
./scripts/export-workflows.sh
# or manually:
docker exec n8n n8n export:workflow --all --output=/data/shared/workflows.json
```

**Import workflows:**
```bash
./scripts/import-workflows.sh ./shared/workflows.json
# or manually:
docker exec n8n n8n import:workflow --input=/data/shared/workflows.json
```

### Running Multiple n8n Instances

To run multiple isolated n8n instances for different projects:

1. **Create separate directories:**
   ```bash
   mkdir -p ~/n8n-projects/{project-a,project-b}
   cd ~/n8n-projects/project-a
   ```

2. **Copy configuration files** to each project directory

3. **Use different ports** in each `.env`:
   ```bash
   # project-a: N8N_PORT=5678
   # project-b: N8N_PORT=5679
   ```

4. **Start each instance** in its own directory:
   ```bash
   cd ~/n8n-projects/project-a && docker compose up -d
   cd ~/n8n-projects/project-b && docker compose up -d
   ```

## Backup Strategy

### Manual Backup

Simply backup the `./data` directory:
```bash
./scripts/backup-data.sh
```

This creates a timestamped backup in `./backups/`.

### What Gets Backed Up

- All workflows
- All credentials (encrypted)
- Execution history
- Custom nodes
- Binary data from executions

### Restore from Backup

```bash
# Stop n8n first
docker compose down

# Restore data
rm -rf ./data
cp -r ./backups/n8n-backup-YYYY-MM-DD-HHMMSS ./data

# Start n8n
docker compose up -d
```

## Environment Variables Reference

See `.env.example` for a complete list of configuration options. Key variables:

### Essential Configuration

| Variable | Description | Default | Status |
|----------|-------------|---------|--------|
| `N8N_PORT` | Port n8n listens on | 5678 | ✅ Active |
| `N8N_ENCRYPTION_KEY` | Key for encrypting credentials | **Required** | ✅ Active |
| `DB_TYPE` | Database type | sqlite | ✅ Active |
| `DB_SQLITE_DATABASE` | SQLite database path | /home/node/.n8n/database.sqlite | ✅ Active |
| `N8N_USER_FOLDER` | n8n data directory | /home/node/.n8n | ✅ Active |
| `WEBHOOK_URL` | Base URL for webhooks | http://localhost:5678/ | ✅ Active |
| `N8N_BINARY_DATA_MODE` | Where to store binary data | filesystem | ✅ Active |
| `EXECUTIONS_DATA_MAX_AGE` | Max execution history age (hours) | 168 (7 days) | ✅ Active |

### Recommended Security & Performance Settings

| Variable | Description | Recommended Value | Status |
|----------|-------------|-------------------|--------|
| `N8N_ENFORCE_SETTINGS_FILE_PERMISSIONS` | Automatically enforce secure file permissions | true | ⚠️ Recommended |
| `DB_SQLITE_POOL_SIZE` | SQLite connection pool size | 10 | ⚠️ Required Soon |
| `N8N_RUNNERS_ENABLED` | Enable task runners for better performance | true | ⚠️ Future Default |
| `N8N_BLOCK_ENV_ACCESS_IN_NODE` | Block env var access in Code nodes | false (if needed) | ⚠️ Default Changing |
| `N8N_GIT_NODE_DISABLE_BARE_REPOS` | Disable bare Git repos for security | true | ⚠️ Recommended |

### Deprecated Variables

| Variable | Description | Status | Action |
|----------|-------------|--------|--------|
| `N8N_BINARY_DATA_TTL` | TTL for binary data (no longer used) | ❌ Deprecated | **Remove from .env** |

**Status Legend:**
- ✅ **Active**: Currently supported and recommended
- ⚠️ **Recommended**: Should be set to avoid future issues
- ❌ **Deprecated**: Remove from configuration

## Upgrading

Keep your n8n installation up to date with the latest features and security patches.

### Automatic Upgrade Script

The easiest way to upgrade:

```bash
./scripts/upgrade.sh
```

This script will:
1. Backup your current data
2. Pull the latest n8n Docker image
3. Restart the container with the new version

### Manual Upgrade

#### Docker Compose

```bash
# Pull the latest n8n image
docker compose pull n8n

# Recreate the container with the new image
docker compose up -d --force-recreate
```

#### Docker CLI

```bash
# Stop the current container
docker stop n8n

# Pull the latest image
docker pull docker.n8n.io/n8nio/n8n:latest

# Start with the new image (using your existing script)
./scripts/start-docker.sh
```

#### Kubernetes

```bash
# Update the deployment to pull the latest image
kubectl rollout restart deployment/n8n

# Or set a specific version
kubectl set image deployment/n8n n8n=docker.n8n.io/n8nio/n8n:1.x.x
```

### Version Pinning

For production stability, pin to a specific version in docker-compose.yml:

```yaml
services:
  n8n:
    image: docker.n8n.io/n8nio/n8n:1.19.4  # Pin to specific version
    # instead of :latest
```

### Upgrade Best Practices

1. **Backup before upgrading** - Always create a backup first
2. **Check release notes** - Review changes at [n8n releases](https://github.com/n8n-io/n8n/releases)
3. **Test in development** - Try the upgrade in a test environment first
4. **Pin versions in production** - Use specific version tags, not `:latest`
5. **Monitor after upgrade** - Watch logs for any issues after upgrading

### Rollback

If something goes wrong after an upgrade:

```bash
# Stop the current version
docker compose down

# Restore your backup
rm -rf ./data
cp -r ./backups/n8n-backup-YYYY-MM-DD-HHMMSS ./data

# Pin to previous version in docker-compose.yml
# image: docker.n8n.io/n8nio/n8n:1.18.0

# Start the previous version
docker compose up -d
```

## Security Considerations

### Critical Security Practices

1. **Never commit `.env`** - Contains your encryption key and sensitive data
2. **Never commit `./data`** - Contains your database with credentials
3. **Keep your encryption key safe** - Store it in a password manager
4. **Use HTTPS in production** - Set `N8N_PROTOCOL=https` and configure SSL
5. **Restrict access** - Use authentication (`N8N_BASIC_AUTH_ACTIVE=true`)

### File Permissions Security

6. **Enforce settings file permissions** - Set `N8N_ENFORCE_SETTINGS_FILE_PERMISSIONS=true`
   - n8n settings files should have restricted permissions (0600)
   - This prevents unauthorized users from reading sensitive configuration
   - n8n will automatically enforce proper permissions when this is enabled

### Code Execution Security

7. **Block environment variable access in Code nodes** - Consider setting `N8N_BLOCK_ENV_ACCESS_IN_NODE=true`
   - Prevents Code nodes from accessing environment variables
   - Reduces risk of accidentally exposing secrets through workflow code
   - **Note**: This will become the default in future versions
   - Only set to `false` if you explicitly need env var access in Code nodes

8. **Disable bare Git repositories** - Set `N8N_GIT_NODE_DISABLE_BARE_REPOS=true`
   - Bare Git repositories pose security risks
   - Unless you specifically need bare repos, disable them
   - This will be enforced in future versions due to security concerns

### Production Security Checklist

Before deploying to production, ensure:
- [ ] `N8N_ENFORCE_SETTINGS_FILE_PERMISSIONS=true` is set
- [ ] `N8N_BASIC_AUTH_ACTIVE=true` (or better auth method)
- [ ] `N8N_PROTOCOL=https` with valid SSL certificates
- [ ] `N8N_BLOCK_ENV_ACCESS_IN_NODE=true` (unless explicitly needed)
- [ ] `N8N_GIT_NODE_DISABLE_BARE_REPOS=true`
- [ ] Firewall rules restrict access to n8n
- [ ] Regular backups are configured
- [ ] Encryption key is securely stored

## Troubleshooting

### Settings file permissions warning on startup

**Warning Message**:
```
Permissions 0644 for n8n settings file /home/node/.n8n/.n8n/config are too wide.
This is ignored for now, but in the future n8n will attempt to change the permissions automatically.
```

**Cause**: The n8n settings file has overly permissive file permissions (0644 instead of 0600).

**Solution**: Enable automatic permission enforcement in your `.env` file:
```bash
# Add to .env
N8N_ENFORCE_SETTINGS_FILE_PERMISSIONS=true
```

Then restart n8n:
```bash
docker compose restart
```

**Alternative**: Manually fix permissions (temporary, will need to be repeated):
```bash
chmod 600 ./data/.n8n/config
```

### Deprecation warnings on startup

**Warning Messages**: You may see multiple deprecation warnings about environment variables.

**Common Deprecations**:

1. **N8N_BINARY_DATA_TTL** - No longer needed
   ```bash
   # Remove this line from .env
   # N8N_BINARY_DATA_TTL=24
   ```

2. **DB_SQLITE_POOL_SIZE** - Should be set for better performance
   ```bash
   # Add to .env
   DB_SQLITE_POOL_SIZE=10
   ```

3. **N8N_RUNNERS_ENABLED** - Task runners will be default in future
   ```bash
   # Add to .env
   N8N_RUNNERS_ENABLED=true
   ```

4. **N8N_BLOCK_ENV_ACCESS_IN_NODE** - Default will change to true
   ```bash
   # Add to .env (set to false if you need env var access in Code nodes)
   N8N_BLOCK_ENV_ACCESS_IN_NODE=false
   ```

5. **N8N_GIT_NODE_DISABLE_BARE_REPOS** - Should disable for security
   ```bash
   # Add to .env
   N8N_GIT_NODE_DISABLE_BARE_REPOS=true
   ```

**Solution**: See the [Configuration Best Practices & Deprecations](#configuration-best-practices--deprecations) section for detailed migration guidance.

### Can't decrypt credentials after switching runtimes

**Cause**: The `N8N_ENCRYPTION_KEY` is different or not set.

**Solution**: Ensure `.env` contains the correct encryption key that was used when credentials were created.

```bash
# Check if encryption key is set
grep N8N_ENCRYPTION_KEY .env

# Verify key matches across environments
echo $N8N_ENCRYPTION_KEY
```

### Permission denied errors

**Cause**: The container user (UID 1000) can't write to `./data`.

**Solution**:
```bash
# Fix permissions
chmod -R 755 ./data

# Or on Linux, change ownership to match container user
sudo chown -R 1000:1000 ./data
```

### Database locked errors

**Cause**: Multiple n8n instances are trying to access the same SQLite database.

**Solution**: Stop all other n8n instances before starting a new one.

```bash
# Check for running n8n containers
docker ps | grep n8n

# Stop all n8n containers
docker stop $(docker ps -q --filter name=n8n)
```

### Lost data after switching runtimes

**Cause**: Different `./data` directory was mounted, or it wasn't mounted at all.

**Solution**: Always ensure `-v ${PWD}/data:/home/node/.n8n` is in your run command.

```bash
# Verify mount in running container
docker inspect n8n | grep -A 5 Mounts

# Should show: ./data -> /home/node/.n8n
```

### Port already in use (5678)

**Cause**: Another service or n8n instance is using port 5678.

**Solution**:
```bash
# Find what's using the port (macOS/Linux)
lsof -i :5678

# Kill the process or change n8n port in .env
N8N_PORT=5679
```

### Container fails to start (Mac with Ollama)

**Cause**: Environment variable points to wrong Ollama host.

**Solution**: When running Ollama natively on macOS, update .env:
```bash
OLLAMA_HOST=host.docker.internal:11434
```

### Workflows not showing up after restore

**Cause**: Restored data from incompatible n8n version or database corruption.

**Solution**:
```bash
# Check n8n version
docker exec n8n n8n --version

# Import workflows from backup
docker exec n8n n8n import:workflow --input=/data/shared/workflows.json
```

### Out of disk space

**Cause**: Execution history and binary data consuming too much space.

**Solution**:
```bash
# Check disk usage
du -sh ./data

# Reduce execution retention in .env
EXECUTIONS_DATA_MAX_AGE=24  # Keep only 24 hours
EXECUTIONS_DATA_PRUNE=true

# Restart to apply changes
docker compose restart
```

### Cannot access n8n from other devices on network

**Cause**: n8n is bound to localhost only, or firewall is blocking.

**Solution**: Update .env to listen on all interfaces:
```bash
N8N_HOST=0.0.0.0
WEBHOOK_URL=http://YOUR_LOCAL_IP:5678/
```

### Health check failing / Container restarting

**Cause**: n8n is slow to start or encountering errors.

**Solution**:
```bash
# Check logs for errors
docker compose logs n8n

# Increase health check intervals in docker-compose.yml
# Or disable health check temporarily for debugging
```

### Getting help

If you can't resolve your issue:

1. **Check logs**: `docker compose logs n8n` or `docker logs n8n`
2. **Community forum**: [community.n8n.io](https://community.n8n.io/)
3. **Documentation**: [docs.n8n.io](https://docs.n8n.io/)
4. **GitHub issues**: [github.com/n8n-io/n8n/issues](https://github.com/n8n-io/n8n/issues)

## Migration to Production

When ready to move to production:

1. **Switch to PostgreSQL**:
   - Update `.env` to use PostgreSQL settings
   - Export workflows from SQLite instance
   - Import into PostgreSQL instance

2. **Enable HTTPS**:
   - Set `N8N_PROTOCOL=https`
   - Configure reverse proxy (nginx, traefik, etc.)

3. **Enable Authentication**:
   - Set `N8N_BASIC_AUTH_ACTIVE=true`
   - Set `N8N_BASIC_AUTH_USER` and `N8N_BASIC_AUTH_PASSWORD`

4. **Configure Queue Mode** (for better performance):
   - Set `EXECUTIONS_MODE=queue`
   - Set up Redis for queue management

## Accessing n8n

Once running, access n8n at:
- **Local**: http://localhost:5678
- **Kubernetes**: Use `kubectl port-forward service/n8n 5678:5678`

## Next Steps

1. Copy `.env.example` to `.env` and configure your encryption key
2. Choose your preferred runtime and start n8n
3. Create your first workflow
4. Set up regular backups of `./data` directory

## Resources

- [n8n Documentation](https://docs.n8n.io/)
- [n8n Environment Variables](https://docs.n8n.io/hosting/environment-variables/)
- [n8n Docker Setup](https://docs.n8n.io/hosting/installation/docker/)
- [n8n Kubernetes Setup](https://docs.n8n.io/hosting/installation/kubernetes/)
