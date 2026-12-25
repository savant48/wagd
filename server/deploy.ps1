# Copies the server sources to the home server and rebuilds the containers. .env and volumes are kept.
param(
    [string]$Server = 'server',
    [string]$Dir = '/home/server/docker/rmf-requests'
)
$ErrorActionPreference = 'Stop'
function Assert-Exit { if ($LASTEXITCODE -ne 0) { throw "Command failed with exit code $LASTEXITCODE" } }

$archive = Join-Path $env:TEMP 'rmf-requests.tar.gz'
tar -czf $archive -C $PSScriptRoot --exclude=bin --exclude=obj --exclude=.env --exclude=backup --exclude=data .
Assert-Exit
ssh $Server "mkdir -p '$Dir'"
Assert-Exit
scp $archive "${Server}:$Dir/upload.tar.gz"
Assert-Exit
ssh $Server "cd '$Dir' && rm -rf src tests && tar -xzf upload.tar.gz && rm upload.tar.gz && test -f .env || (umask 077; printf 'POSTGRES_PASSWORD=%s\n' `$(openssl rand -hex 24) > .env)"
Assert-Exit
ssh $Server "cd '$Dir' && docker compose up -d --build --wait && docker compose ps"
Assert-Exit
Remove-Item $archive
