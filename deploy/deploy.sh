#!/usr/bin/env bash
# Deployment script (Linux/macOS/Git Bash). Usage: ./deploy/deploy.sh 1.1.0
set -euo pipefail
cd "$(dirname "$0")/.."
export APP_VERSION="${1:-1.0.0}"
export APP_PORT="${APP_PORT:-8080}"

echo "==> Deploying version $APP_VERSION"
docker compose up -d --build

for i in $(seq 1 30); do
  if curl -fs "http://localhost:$APP_PORT/health"; then
    echo; echo "Deployment successful -> http://localhost:$APP_PORT"
    docker compose ps
    exit 0
  fi
  sleep 2
done
echo "Deployment FAILED"; docker compose logs web --tail 50; exit 1
