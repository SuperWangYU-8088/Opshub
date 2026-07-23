param(
    [Parameter(Mandatory = $true)]
    [string]$InputPath,

    [Parameter(Mandatory = $true)]
    [string]$OutputPath,

    [Parameter(Mandatory = $true)]
    [string]$Title,

    [int]$MaxLines = 28,

    [switch]$Tail
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

$allLines = @(Get-Content -LiteralPath $InputPath -Encoding UTF8)
if ($Tail) {
    $lines = @($allLines | Select-Object -Last $MaxLines)
} else {
    $lines = @($allLines | Select-Object -First $MaxLines)
}

$width = 1800
$height = 1000
$bitmap = New-Object System.Drawing.Bitmap($width, $height)
$graphics = [System.Drawing.Graphics]::FromImage($bitmap)
$graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
$graphics.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
$graphics.Clear([System.Drawing.Color]::FromArgb(16, 20, 28))

$titleFont = New-Object System.Drawing.Font("Microsoft YaHei UI", 24, [System.Drawing.FontStyle]::Bold)
$bodyFont = New-Object System.Drawing.Font("Microsoft YaHei UI", 15, [System.Drawing.FontStyle]::Regular)
$titleBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(112, 214, 255))
$bodyBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(225, 230, 238))
$mutedBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(130, 143, 160))
$linePen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(48, 58, 72), 2)

try {
    $graphics.DrawString($Title, $titleFont, $titleBrush, 48, 32)
    $graphics.DrawString("OpsHub verified command output", $bodyFont, $mutedBrush, 50, 78)
    $graphics.DrawLine($linePen, 48, 118, 1752, 118)

    $y = 140
    foreach ($line in $lines) {
        $displayLine = [string]$line
        if ($displayLine.Length -gt 150) {
            $displayLine = $displayLine.Substring(0, 147) + "..."
        }
        $graphics.DrawString($displayLine, $bodyFont, $bodyBrush, 50, $y)
        $y += 29
        if ($y -gt 940) {
            break
        }
    }

    $outputDirectory = Split-Path -Parent $OutputPath
    if (-not (Test-Path -LiteralPath $outputDirectory)) {
        New-Item -ItemType Directory -Path $outputDirectory -Force | Out-Null
    }
    $bitmap.Save($OutputPath, [System.Drawing.Imaging.ImageFormat]::Png)
} finally {
    $linePen.Dispose()
    $mutedBrush.Dispose()
    $bodyBrush.Dispose()
    $titleBrush.Dispose()
    $bodyFont.Dispose()
    $titleFont.Dispose()
    $graphics.Dispose()
    $bitmap.Dispose()
}
