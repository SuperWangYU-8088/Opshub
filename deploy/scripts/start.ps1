$ErrorActionPreference = "Stop"
$DeployDir = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
Push-Location $DeployDir
try {
    if (-not (Test-Path -LiteralPath ".env")) { throw "缺少 .env，请复制 .env.example 并替换密码" }
    if (Select-String -LiteralPath ".env" -Pattern "CHANGE_ME" -Quiet) { throw ".env 仍包含 CHANGE_ME，拒绝启动" }
    if (-not (Test-Path -LiteralPath "artifacts\opshub.jar")) { throw "缺少后端构建产物" }
    if (-not (Test-Path -LiteralPath "artifacts\web\index.html")) { throw "缺少前端构建产物" }
    & docker compose --env-file .env config --quiet
    if ($LASTEXITCODE -ne 0) { throw "Compose 配置校验失败" }
    & docker compose --env-file .env up -d --build
    if ($LASTEXITCODE -ne 0) { throw "Compose 启动失败" }
    & (Join-Path $PSScriptRoot "health-check.ps1")
} finally { Pop-Location }
