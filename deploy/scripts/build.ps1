param(
    [string]$MavenHome = "D:\software\01environment\maven\apache-maven-3.6.3"
)

$ErrorActionPreference = "Stop"
$DeployDir = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$RootDir = (Resolve-Path (Join-Path $DeployDir "..")).Path
$ArtifactDir = Join-Path $DeployDir "artifacts"
$Maven = Join-Path $MavenHome "bin\mvn.cmd"

if (-not (Test-Path -LiteralPath $Maven)) { throw "Maven not found: $Maven" }
if (-not (Get-Command node -ErrorAction SilentlyContinue)) { throw "Node.js 16 not found" }
if (-not (Get-Command npm -ErrorAction SilentlyContinue)) { throw "npm not found" }

$NodeMajor = [int]((& node -p "process.versions.node.split('.')[0]").Trim())
if ($NodeMajor -ne 16) { throw "Node.js major version must be 16; current version: $NodeMajor" }

Push-Location (Join-Path $RootDir "pmhub-boot")
try {
    & $Maven -pl pmhub-admin -am clean package -DskipTests
    if ($LASTEXITCODE -ne 0) { throw "Backend build failed" }
} finally { Pop-Location }

Push-Location (Join-Path $RootDir "pmhub-boot\pmhub-ui")
try {
    $PreviousErrorActionPreference = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    & npm.cmd ci
    $NpmCiExitCode = $LASTEXITCODE
    if ($NpmCiExitCode -eq 0) {
        & npm.cmd run build:prod
        $NpmBuildExitCode = $LASTEXITCODE
    }
    $ErrorActionPreference = $PreviousErrorActionPreference
    if ($NpmCiExitCode -ne 0) { throw "Frontend dependency installation failed" }
    if ($NpmBuildExitCode -ne 0) { throw "Frontend production build failed" }
} finally {
    Pop-Location
}

New-Item -ItemType Directory -Force -Path $ArtifactDir | Out-Null
$WebTarget = Join-Path $ArtifactDir "web"
$ResolvedArtifact = [IO.Path]::GetFullPath($ArtifactDir)
$ResolvedWeb = [IO.Path]::GetFullPath($WebTarget)
if (-not $ResolvedWeb.StartsWith($ResolvedArtifact + [IO.Path]::DirectorySeparatorChar)) {
    throw "Frontend artifact directory is outside deploy/artifacts"
}
if (Test-Path -LiteralPath $WebTarget) { Remove-Item -LiteralPath $WebTarget -Recurse -Force }
New-Item -ItemType Directory -Force -Path $WebTarget | Out-Null

Copy-Item -LiteralPath (Join-Path $RootDir "pmhub-boot\pmhub-admin\target\pmhub-admin.jar") -Destination (Join-Path $ArtifactDir "opshub.jar")
Copy-Item -Path (Join-Path $RootDir "pmhub-boot\pmhub-ui\dist\*") -Destination $WebTarget -Recurse -Force

$JarHash = (Get-FileHash -Algorithm SHA256 -LiteralPath (Join-Path $ArtifactDir "opshub.jar")).Hash.ToLowerInvariant()
$IndexHash = (Get-FileHash -Algorithm SHA256 -LiteralPath (Join-Path $WebTarget "index.html")).Hash.ToLowerInvariant()
$ChecksumContent = "$JarHash  opshub.jar`n$IndexHash  web/index.html`n"
[IO.File]::WriteAllText(
    (Join-Path $ArtifactDir "SHA256SUMS"),
    $ChecksumContent,
    [Text.Encoding]::ASCII
)

Write-Host "Build completed: $ArtifactDir"
