param(
    [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path,
    [string]$OutputRoot = '',
    [switch]$Publish
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$RepoRoot = [System.IO.Path]::GetFullPath($RepoRoot)
if ([string]::IsNullOrWhiteSpace($OutputRoot)) {
    $OutputRoot = Join-Path $RepoRoot 'fixtures\.staging\images-061'
} else {
    $OutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
}
New-Item -ItemType Directory -Path $OutputRoot -Force | Out-Null

$Blender = $env:AMALL_BLENDER_EXE
if ([string]::IsNullOrWhiteSpace($Blender)) {
    if (Test-Path 'E:\Applications\Model\blender\blender.exe') {
        $Blender = 'E:\Applications\Model\blender\blender.exe'
    } else {
        $Blender = (Get-Command blender -ErrorAction Stop).Source
    }
}
$Python = $env:AMALL_PYTHON_EXE
if ([string]::IsNullOrWhiteSpace($Python)) {
    if (Test-Path 'E:\Applications\Develop\conda\miniforge\envs\azimuth\python.exe') {
        $Python = 'E:\Applications\Develop\conda\miniforge\envs\azimuth\python.exe'
    } else {
        $Python = (Get-Command python -ErrorAction Stop).Source
    }
}

$RenderScript = Join-Path $RepoRoot 'fixtures\asset_pipeline\render_assets.py'
$ComposeScript = Join-Path $RepoRoot 'fixtures\asset_pipeline\compose_assets.py'
$ManifestScript = Join-Path $RepoRoot 'fixtures\scripts\update_manifest.py'
$VerifyScript = Join-Path $RepoRoot 'fixtures\scripts\verify_images.py'

Write-Output "TOOLS BLENDER=$Blender PYTHON=$Python"
Write-Output "STAGING=$OutputRoot"

& $Blender -b --python $RenderScript -- --kind products --out $OutputRoot --samples 40
if ($LASTEXITCODE -ne 0) { throw "Product render failed with exit code $LASTEXITCODE" }
& $Blender -b --python $RenderScript -- --kind categories --out $OutputRoot --samples 40
if ($LASTEXITCODE -ne 0) { throw "Category render failed with exit code $LASTEXITCODE" }
& $Blender -b --python $RenderScript -- --kind banners --out $OutputRoot --samples 48
if ($LASTEXITCODE -ne 0) { throw "Banner render failed with exit code $LASTEXITCODE" }

& $Python $ComposeScript --staging $OutputRoot
if ($LASTEXITCODE -ne 0) { throw "Asset composition failed with exit code $LASTEXITCODE" }
& $Python $ManifestScript --images-root $OutputRoot
if ($LASTEXITCODE -ne 0) { throw "Manifest update failed with exit code $LASTEXITCODE" }

$reportPath = Join-Path (Split-Path $OutputRoot -Parent) 'verification-report.json'
& $Python $VerifyScript --images-root $OutputRoot --json-out $reportPath | Out-Null
if ($LASTEXITCODE -ne 0) { throw "Asset verification failed. See $reportPath" }
Write-Output "VERIFY_REPORT=$reportPath"

if ($Publish) {
    $backupChecksums = Join-Path $RepoRoot 'fixtures\backups\m0-061-original-images\SHA256SUMS.txt'
    if (-not (Test-Path $backupChecksums)) {
        throw 'Original asset backup with SHA256SUMS.txt is required before publishing.'
    }
    $imagesRoot = Join-Path $RepoRoot 'fixtures\images'
    foreach ($sub in @('products', 'categories', 'banners')) {
        $sourceDir = Join-Path $OutputRoot $sub
        $targetDir = Join-Path $imagesRoot $sub
        New-Item -ItemType Directory -Path $targetDir -Force | Out-Null
        Get-ChildItem -LiteralPath $sourceDir -Filter '*.png' | ForEach-Object {
            Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $targetDir $_.Name) -Force
        }
    }
    Copy-Item -LiteralPath (Join-Path $OutputRoot 'manifest.csv') -Destination (Join-Path $imagesRoot 'manifest.csv') -Force
    $overviewSource = Join-Path $OutputRoot 'overviews'
    $overviewTarget = Join-Path $RepoRoot 'docs\screenshots'
    New-Item -ItemType Directory -Path $overviewTarget -Force | Out-Null
    Get-ChildItem -LiteralPath $overviewSource -Filter 'm0-061-*.png' | ForEach-Object {
        Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $overviewTarget $_.Name) -Force
    }
    Write-Output "PUBLISHED_TO=$imagesRoot"
}
