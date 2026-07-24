$ErrorActionPreference = "Stop"
$DeployDir = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$EnvFile = Join-Path $DeployDir ".env"
$Values = @{}
Get-Content -LiteralPath $EnvFile | Where-Object { $_ -match "^[^#][^=]*=" } | ForEach-Object {
    $Pair = $_ -split "=", 2
    $Values[$Pair[0].Trim()] = $Pair[1].Trim()
}
$Port = if ($Values.OPSHUB_HTTP_PORT) { $Values.OPSHUB_HTTP_PORT } else { "18081" }
$BaseUrl = "http://127.0.0.1:$Port"

Push-Location $DeployDir
try {
    & docker compose --env-file .env ps
    if ($LASTEXITCODE -ne 0) { throw "无法读取容器状态" }
    $Home = Invoke-WebRequest -UseBasicParsing -Uri "$BaseUrl/" -TimeoutSec 15
    $Captcha = Invoke-WebRequest -UseBasicParsing -Uri "$BaseUrl/prod-api/captchaImage" -TimeoutSec 15
    if ($Home.StatusCode -ne 200 -or $Captcha.StatusCode -ne 200) { throw "页面或后端接口异常" }
    foreach ($BlockedPath in @("/prod-api/druid/index.html", "/prod-api/swagger-ui/index.html")) {
        try {
            Invoke-WebRequest -UseBasicParsing -Uri ($BaseUrl + $BlockedPath) -TimeoutSec 15 | Out-Null
            throw "敏感入口未被封禁：$BlockedPath"
        } catch {
            if ($_.Exception.Response.StatusCode.value__ -ne 404) { throw }
        }
    }
    Write-Host "HTTP、后端健康检查及敏感入口封禁均通过：$BaseUrl"
} finally { Pop-Location }
