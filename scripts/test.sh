#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
docker compose ps
curl --noproxy '*' -fsSi http://127.0.0.1:8082/
printf '\n'
curl --noproxy '*' -fsSi http://127.0.0.1:8082/health
printf '\n'
docker compose exec -T target supervisorctl status
