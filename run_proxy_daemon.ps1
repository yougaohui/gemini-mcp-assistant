$ErrorActionPreference = 'Stop'

$existing = Get-NetTCPConnection -LocalPort 3006 -State Listen -ErrorAction SilentlyContinue
if ($existing) {
    exit 0
}

$machinePath = [System.Environment]::GetEnvironmentVariable("Path", "Machine")
$userPath = [System.Environment]::GetEnvironmentVariable("Path", "User")
$env:Path = ($machinePath, $userPath | Where-Object { $_ }) -join ";"

$nodeExe = (Get-Command node -ErrorAction Stop).Source
$baseDir = $PSScriptRoot
$proxyEntry = Join-Path $baseDir "node_modules\@srbhptl39\mcp-superassistant-proxy\dist\index.js"
$configPath = Join-Path $baseDir "config.json"
$outLog = Join-Path $baseDir "proxy.log"
$errLog = Join-Path $baseDir "proxy_err.log"

if (-not (Test-Path $configPath)) {
    throw "config.json not found. Please run setup.ps1 first."
}

$args = @(
    "`"$proxyEntry`"",
    "--config",
    "`"$configPath`"",
    "--outputTransport",
    "sse",
    "--port",
    "3006"
)

Start-Process -FilePath $nodeExe `
    -ArgumentList $args `
    -WorkingDirectory $baseDir `
    -WindowStyle Hidden `
    -RedirectStandardOutput $outLog `
    -RedirectStandardError $errLog
