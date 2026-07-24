$ErrorActionPreference = "Stop"
$DeployDir = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
Push-Location $DeployDir
try {
    & docker compose --env-file .env stop
    if ($LASTEXITCODE -ne 0) { throw "Compose 停止失败" }
} finally { Pop-Location }
