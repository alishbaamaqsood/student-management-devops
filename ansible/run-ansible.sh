#!/usr/bin/env bash
# Linux/macOS/WSL: run the playbook twice to demonstrate idempotency.
# If Ansible is installed locally on a Linux host, you can also simply run:
#   ansible-playbook -i inventory.ini playbook.yml   (twice)
set -euo pipefail
cd "$(dirname "$0")"
ROOT="$(cd .. && pwd)"
NODE=sms-ansible-node
mkdir -p output

docker ps -a --format '{{.Names}}' | grep -qx "$NODE" \
  && docker start "$NODE" >/dev/null \
  || docker run -d --name "$NODE" -v "$ROOT:/project" ubuntu:24.04 sleep infinity >/dev/null

docker exec "$NODE" bash -c "command -v ansible-playbook >/dev/null || (apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq ansible-core >/dev/null)"

for run in 1 2; do
  echo "==> Playbook run #$run"
  docker exec -w /project/ansible "$NODE" ansible-playbook -i inventory.ini playbook.yml | tee "output/run$run.txt"
done
echo "Idempotency check: run #2 should report changed=0"
