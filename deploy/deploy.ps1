# ---------------------------------------------------------------
# Deployment script - Student Management System (Task 7)
# Builds a new image version and (re)deploys it with Docker Compose.
#
# Usage (from project root):
#   powershell -ExecutionPolicy Bypass -File deploy\deploy.ps1 -Version 1.0.0
#   powershell -ExecutionPolicy Bypass -File deploy\deploy.ps1 -Version 1.1.0   # update
# ---------------------------------------------------------------
param(
    [string]$Version = "1.0.0",
    [int]$Port = 8080
)
$ErrorActionPreference = "Continue"   # docker writes progress to stderr
Set-Location (Resolve-Path "$PSScriptRoot\..")

$env:APP_VERSION = $Version
$env:APP_PORT = "$Port"

Write-Host "==> Currently running:" -ForegroundColor Cyan
docker compose ps

Write-Host "`n==> Building and deploying version $Version" -ForegroundColor Cyan
docker compose up -d --build

Write-Host "`n==> Waiting for health check..." -ForegroundColor Cyan
$url = "http://localhost:$Port/health"
for ($i = 1; $i -le 30; $i++) {
    try {
        $res = Invoke-RestMethod -Uri $url -TimeoutSec 3
        if ($res.status -eq "ok") {
            Write-Host "Deployment successful! Running version: $($res.version)" -ForegroundColor Green
            Write-Host "Open http://localhost:$Port in your browser"
            docker compose ps
            docker images sms-app
            exit 0
        }
    } catch { Start-Sleep -Seconds 2 }
}
Write-Host "Deployment FAILED: application did not become healthy" -ForegroundColor Red
docker compose logs web --tail 50
exit 1
