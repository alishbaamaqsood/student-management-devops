# ---------------------------------------------------------------
# Runs the Ansible playbook TWICE to demonstrate idempotency.
# Ansible does not run natively on Windows, so a local Ubuntu
# container (sms-ansible-node) is used as the managed server.
# Usage (from project root):
#   Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
#   .\ansible\run-ansible.ps1
# ---------------------------------------------------------------
$ErrorActionPreference = "Continue"   # docker writes progress to stderr
$root = (Resolve-Path "$PSScriptRoot\..").Path
$node = "sms-ansible-node"
$outDir = Join-Path $PSScriptRoot "output"
New-Item -ItemType Directory -Force $outDir | Out-Null

$exists = docker ps -a --filter "name=^$node$" --format "{{.Names}}"
if (-not $exists) {
    Write-Host "==> Creating managed node container $node" -ForegroundColor Cyan
    docker pull -q ubuntu:24.04 | Out-Null
    docker run -d --name $node -v "${root}:/project" ubuntu:24.04 sleep infinity | Out-Null
} else {
    docker start $node | Out-Null
}

Write-Host "==> Installing Ansible on the node (skipped if present)" -ForegroundColor Cyan
docker exec $node bash -c "command -v ansible-playbook >/dev/null || (apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq ansible-core >/dev/null)"
docker exec $node ansible --version | Select-Object -First 1

foreach ($run in 1, 2) {
    Write-Host "`n==> Playbook run #$run" -ForegroundColor Green
    docker exec -e ANSIBLE_FORCE_COLOR=0 -w /project/ansible $node `
        ansible-playbook -i inventory.ini playbook.yml | Tee-Object -FilePath "$outDir\run$run.txt"
}

Write-Host "`nIdempotency check: run #2 above should report 'changed=0'." -ForegroundColor Yellow
Write-Host "Outputs saved to ansible\output\run1.txt and run2.txt"
