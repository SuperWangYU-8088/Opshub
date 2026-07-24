param(
    [string]$MavenHome = "D:\software\01environment\maven\apache-maven-3.6.3"
)

$ErrorActionPreference = "Stop"
$DeployDir = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$RootDir = (Resolve-Path (Join-Path $DeployDir "..")).Path
$ArtifactDir = Join-Path $DeployDir "artifacts"
$Maven = Join-Path $MavenHome "bin\mvn.cmd"

if (-not (Test-Path -LiteralPath $Maven)) { throw "未找到 Maven：$Maven" }
if (-not (Get-Command node -ErrorAction SilentlyContinue)) { throw "未找到 Node.js 16" }
if (-not (Get-Command npm -ErrorAction SilentlyContinue)) { throw "未找到 npm" }

$NodeMajor = [int]((& node -p "process.versions.node.split('.')[0]").Trim())
if ($NodeMajor -ne 16) { throw "当前 Node.js 主版本为 $NodeMajor，必须使用 Node.js 16。" }

Push-Location (Join-Path $RootDir "pmhub-boot")
try {
    & $Maven -pl pmhub-admin -am clean package -DskipTests
    if ($LASTEXITCODE -ne 0) { throw "后端构建失败" }
} finally { Pop-Location }

Push-Location (Join-Path $RootDir "pmhub-boot\pmhub-ui")
try {
    # Windows PowerShell 会把 npm 写入 stderr 的正常警告包装成 NativeCommandError。
    # 外部命令必须以退出码判断成功与否，不能让 peer dependency 警告中断构建。
    $PreviousErrorActionPreference = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    & npm.cmd ci
    $NpmCiExitCode = $LASTEXITCODE
    if ($NpmCiExitCode -eq 0) {
        & npm.cmd run build:prod
        $NpmBuildExitCode = $LASTEXITCODE
    }
    $ErrorActionPreference = $PreviousErrorActionPreference
    if ($NpmCiExitCode -ne 0) { throw "前端依赖安装失败" }
    if ($NpmBuildExitCode -ne 0) { throw "前端生产构建失败" }
} finally { Pop-Location }

New-Item -ItemType Directory -Force -Path $ArtifactDir | Out-Null
$WebTarget = Join-Path $ArtifactDir "web"
$ResolvedArtifact = [IO.Path]::GetFullPath($ArtifactDir)
$ResolvedWeb = [IO.Path]::GetFullPath($WebTarget)
if (-not $ResolvedWeb.StartsWith($ResolvedArtifact + [IO.Path]::DirectorySeparatorChar)) {
    throw "前端产物目录超出 deploy/artifacts"
}
if (Test-Path -LiteralPath $WebTarget) { Remove-Item -LiteralPath $WebTarget -Recurse -Force }
New-Item -ItemType Directory -Force -Path $WebTarget | Out-Null

Copy-Item -LiteralPath (Join-Path $RootDir "pmhub-boot\pmhub-admin\target\pmhub-admin.jar") -Destination (Join-Path $ArtifactDir "opshub.jar")
Copy-Item -Path (Join-Path $RootDir "pmhub-boot\pmhub-ui\dist\*") -Destination $WebTarget -Recurse -Force

$JarHash = (Get-FileHash -Algorithm SHA256 -LiteralPath (Join-Path $ArtifactDir "opshub.jar")).Hash.ToLowerInvariant()
$IndexHash = (Get-FileHash -Algorithm SHA256 -LiteralPath (Join-Path $WebTarget "index.html")).Hash.ToLowerInvariant()
@(
    "$JarHash  opshub.jar"
    "$IndexHash  web/index.html"
) | Set-Content -LiteralPath (Join-Path $ArtifactDir "SHA256SUMS") -Encoding utf8

Write-Host "构建完成：$ArtifactDir"
