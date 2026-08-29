$ErrorActionPreference = "Stop"

# --- Paths ---
$root    = Split-Path -Parent $PSScriptRoot
$runtime = Join-Path $root "runtime\win64"
$app     = Join-Path $root "app"
$data    = Join-Path $root "data"

# --- Point everything at the bundled runtime, not any system Node ---
$env:PATH = "$runtime;$($env:PATH)"

# --- Redirect config/cache/log storage into the portable data folder ---
$env:HOME         = $data
$env:USERPROFILE  = $data
$env:APPDATA      = Join-Path $data "AppData\Roaming"
$env:LOCALAPPDATA = Join-Path $data "AppData\Local"
$env:NPM_CONFIG_CACHE  = Join-Path $data "npm-cache"
$env:NPM_CONFIG_PREFIX = $app

# --- Security: require an API key on /v1/* so a stray device on the
#     network can't spend your provider credits ---
$env:REQUIRE_API_KEY = "true"

New-Item -ItemType Directory -Force -Path $data | Out-Null
New-Item -ItemType Directory -Force -Path $env:APPDATA | Out-Null
New-Item -ItemType Directory -Force -Path $env:LOCALAPPDATA | Out-Null

# --- First run: fetch portable Node.js runtime ---
if (-not (Test-Path "$runtime\node.exe")) {
    Write-Host "[First run] Setting up portable Node.js runtime..."
    New-Item -ItemType Directory -Force -Path $runtime | Out-Null

    $nodeVersion = "24.20.0"   # bump this line manually for a newer LTS
    $nodeZip     = "node-v$nodeVersion-win-x64.zip"
    $nodeUrl     = "https://nodejs.org/dist/v$nodeVersion/$nodeZip"
    $tmpZip      = Join-Path $env:TEMP $nodeZip
    $tmpExtract  = Join-Path $env:TEMP "node-v$nodeVersion-win-x64"

    Write-Host "Downloading Node.js v$nodeVersion..."
    Invoke-WebRequest -Uri $nodeUrl -OutFile $tmpZip

    if (Test-Path $tmpExtract) { Remove-Item $tmpExtract -Recurse -Force }
    Expand-Archive -Path $tmpZip -DestinationPath $env:TEMP -Force
    Copy-Item -Path "$tmpExtract\*" -Destination $runtime -Recurse -Force

    Remove-Item $tmpZip -Force
    Remove-Item $tmpExtract -Recurse -Force
    Write-Host "Portable Node.js v$nodeVersion ready at $runtime"
}

# --- First run: install OmniRoute locally (NOT global) ---
if (-not (Test-Path "$app\node_modules\omniroute")) {
    Write-Host "[First run] Installing OmniRoute (pulls ~2GB, a few minutes)..."
    New-Item -ItemType Directory -Force -Path $app | Out-Null
    & "$runtime\node.exe" "$runtime\node_modules\npm\bin\npm-cli.js" install omniroute --no-audit --no-fund --prefix $app
}

# --- Launch (direct entry file, not the .bin shim - see earlier bug) ---
Write-Host ""
Write-Host "Starting OmniRoute - http://localhost:20128"
Write-Host "(all data is stored in $data, nothing touches the host system)"
Write-Host ""
& "$runtime\node.exe" "$app\node_modules\omniroute\bin\omniroute.mjs"