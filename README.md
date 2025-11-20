# n8n Portable Setup

A flexible, portable n8n configuration that works across Docker, Docker Compose, OrbStack, Apple's Container Tool, and Kubernetes.

## Quick Start

Get n8n running in 3 commands:

```bash
# 1. Setup environment
cp .env.example .env
echo "N8N_ENCRYPTION_KEY=$(openssl rand -base64 32)" >> .env

# 2. Start n8n
docker compose up -d

# 3. Open n8n
open http://localhost:5678
```

That's it! Your n8n instance is running with persistent data in `./data`.

## Features

- **Portable Data**: Switch between Docker, OrbStack, Kubernetes without losing data
- **Shared Directory**: Easy file access between host and workflows via `./shared`
- **Multiple Runtimes**: Run with Docker, Docker Compose, Kubernetes, or any container runtime
- **Optional Services**: PostgreSQL, Redis, Ollama (AI), and Qdrant (Vector DB)
- **Helper Scripts**: Backup, upgrade, import/export workflows, and more

## Common Commands

### Start n8n
```bash
# Docker Compose (recommended)
docker compose up -d

# Docker CLI
./scripts/start-docker.sh

# OrbStack
./scripts/start-orbstack.sh

# Apple Container Tool
./scripts/start-apple-container.sh

# Kubernetes
kubectl apply -f k8s/
```

### Stop n8n
```bash
# Docker Compose
docker compose down

# Docker CLI
docker stop n8n

# Kubernetes
kubectl delete -f k8s/
```

### View Logs
```bash
# Docker Compose
docker compose logs -f n8n

# Docker CLI
docker logs -f n8n

# Kubernetes
kubectl logs -f deployment/n8n
```

### Backup Data
```bash
./scripts/backup-data.sh
```

### Upgrade n8n
```bash
./scripts/upgrade.sh
```

### Switch Runtimes
```bash
./scripts/switch-runtime.sh
```

### Import/Export Workflows
```bash
# Export all workflows
./scripts/export-workflows.sh

# Import workflows
./scripts/import-workflows.sh ./shared/workflows.json
```

## Directory Structure

```
.
├── README.md                  # This file
├── PLAN.md                    # Detailed documentation
├── .env                       # Your environment variables (create from .env.example)
├── docker-compose.yml         # Docker Compose configuration
├── data/                      # Persistent data (workflows, credentials)
├── shared/                    # Shared files between host and container
├── certs/                     # Custom certificates (auto-created)
├── backups/                   # Data backups
├── scripts/                   # Helper scripts
│   ├── start-docker.sh
│   ├── start-orbstack.sh
│   ├── start-apple-container.sh
│   ├── backup-data.sh
│   ├── upgrade.sh
│   ├── switch-runtime.sh
│   ├── import-workflows.sh
│   └── export-workflows.sh
└── k8s/                       # Kubernetes manifests
```

## Access n8n

Once running, access n8n at:
- **Local**: http://localhost:5678
- **Network**: http://YOUR_IP:5678 (update `N8N_HOST` in `.env`)
- **Kubernetes**: `kubectl port-forward service/n8n 5678:5678`

## Using the Shared Directory

The `./shared` directory is mounted to `/data/shared` in the container:

**In workflows:**
- **Read File**: `/data/shared/input.csv`
- **Write File**: `/data/shared/output.pdf`

**On your machine:**
- Files appear in `./shared/` directory
- Perfect for batch processing, data imports, exports

See `shared/README.md` for examples.

## Advanced Configuration

### Add PostgreSQL

1. Edit `docker-compose.yml` - uncomment PostgreSQL service
2. Edit `.env` - change `DB_TYPE=postgresdb`
3. Restart: `docker compose up -d`

### Add AI Services (Ollama, Qdrant)

1. Edit `docker-compose.yml` - uncomment desired services
2. Restart: `docker compose up -d`
3. Pull AI models: `docker exec ollama ollama pull llama2`

### Add Corporate/Custom Certificates

If you need to use custom CA certificates (for corporate proxies, internal APIs, etc.):

1. Place any `.pem` or `.crt` certificate files in the `certs/` directory
2. Run any of the startup scripts - they automatically detect and configure certificates
3. Multiple certificates are supported and will be combined into a single bundle

```bash
# Example: Add your corporate certificate
cp /path/to/corporate-ca.pem certs/

# Start n8n (any method) - certificate is automatically configured
./scripts/start-docker.sh
```

The scripts will:
- Find all `.pem` and `.crt` files in the `certs/` directory
- Combine them into a single bundle
- Configure Node.js to trust these certificates
- Display which certificates were found

This works with all startup scripts (Docker, OrbStack, Apple Container Tool).

### Access Host Services from Apple Container Tool (macOS < 26)

**Note:** This limitation only affects systems running macOS versions prior to macOS 26.

When using Apple's container tool (`./scripts/start-apple-container.sh`) on pre-macOS 26 systems, containers cannot access `localhost` on the host. To access host services like Ollama:

**In n8n workflows, use:** `http://192.168.64.1:11434`

**On your macOS host, run socat to forward traffic:**
```bash
socat TCP-LISTEN:11434,fork,bind=192.168.64.1 TCP:127.0.0.1:11434
```

This forwards traffic from the container network gateway to your host's localhost. The socat process must run while the container needs access to the host service.

macOS 26 and later have improved networking capabilities that may not require this workaround. Docker and OrbStack support `host.docker.internal` for accessing host services.

### Enable Queue Mode (Redis)

1. Edit `docker-compose.yml` - uncomment Redis service
2. Edit `.env` - set `EXECUTIONS_MODE=queue`
3. Restart: `docker compose up -d`

## Switching Between Runtimes

Your data (`./data`) and configuration (`.env`) work across all runtimes:

```bash
# Stop current runtime
docker compose down

# Start different runtime
./scripts/start-docker.sh
# or
kubectl apply -f k8s/

# Your workflows are still there!
```

Use `./scripts/switch-runtime.sh` for an interactive switcher.

## Troubleshooting

### Port 5678 already in use
```bash
# Change port in .env
N8N_PORT=5679
```

### Permission errors
```bash
chmod -R 755 ./data
```

### Lost encryption key
Your encryption key is in `.env`. If you lose it, you can't decrypt credentials!
Keep a backup in a secure password manager.

### Can't access from other devices
```bash
# Edit .env
N8N_HOST=0.0.0.0
WEBHOOK_URL=http://YOUR_LOCAL_IP:5678/
```

For more troubleshooting, see [PLAN.md](PLAN.md#troubleshooting).

## Documentation

- **PLAN.md** - Comprehensive documentation (architecture, configuration, advanced features)
- **[n8n Official Docs](https://docs.n8n.io/)** - n8n documentation
- **[n8n Community](https://community.n8n.io/)** - Community forum

## Environment Variables

Key variables in `.env`:

| Variable | Description | Default |
|----------|-------------|---------|
| `N8N_ENCRYPTION_KEY` | Encryption key (REQUIRED) | - |
| `N8N_PORT` | Port to run on | 5678 |
| `DB_TYPE` | Database type | sqlite |
| `WEBHOOK_URL` | Webhook base URL | http://localhost:5678/ |

See `.env.example` for all available options.

## Security

- Never commit `.env` (contains encryption key)
- Never commit `./data` (contains credentials)
- Use strong encryption key: `openssl rand -base64 32`
- Enable authentication in production: `N8N_BASIC_AUTH_ACTIVE=true`
- Use HTTPS in production: `N8N_PROTOCOL=https`

## License

See LICENSE file for details.

## Resources

- **Official n8n Starter Kit**: https://github.com/n8n-io/self-hosted-ai-starter-kit
- **n8n Documentation**: https://docs.n8n.io/
- **n8n Community Forum**: https://community.n8n.io/
- **Docker Docs**: https://docs.docker.com/
- **Kubernetes Docs**: https://kubernetes.io/docs/

---

For detailed information, see **[PLAN.md](PLAN.md)**.
