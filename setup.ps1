$ErrorActionPreference = 'Stop'

$baseDir = $PSScriptRoot
Set-Location $baseDir

$machinePath = [System.Environment]::GetEnvironmentVariable("Path", "Machine")
$userPath = [System.Environment]::GetEnvironmentVariable("Path", "User")
$env:Path = ($machinePath, $userPath | Where-Object { $_ }) -join ";"

Write-Host "[1/4] Checking Node.js & npm..."
$nodeCmd = Get-Command node -ErrorAction SilentlyContinue
$npmCmd = Get-Command npm -ErrorAction SilentlyContinue
if (-not $nodeCmd -or -not $npmCmd) {
    throw "Node.js and npm are required. Please install Node.js LTS first."
}

Write-Host "[2/4] Installing npm dependencies..."
& npm install
if ($LASTEXITCODE -ne 0) {
    throw "npm install failed with exit code $LASTEXITCODE"
}

Write-Host "[3/4] Checking windows-mcp..."
$winMcpPath = Join-Path $env:USERPROFILE ".local\bin\windows-mcp.exe"
$winMcpCmd = Get-Command windows-mcp -ErrorAction SilentlyContinue
if ($winMcpCmd) {
    $winMcpPath = $winMcpCmd.Source
} elseif (-not (Test-Path $winMcpPath)) {
    $uvCmd = Get-Command uv -ErrorAction SilentlyContinue
    if ($uvCmd) {
        Write-Host "windows-mcp not found; installing via uv tool install windows-mcp..."
        & uv tool install windows-mcp
        if ($LASTEXITCODE -ne 0) {
            throw "uv tool install windows-mcp failed."
        }
    } else {
        Write-Warning "windows-mcp not found and uv is not installed. Please install uv and run: uv tool install windows-mcp"
    }
}

Write-Host "[4/4] Generating local config.json..."
$dcEntry = Join-Path $baseDir "node_modules\@wonderwhy-er\desktop-commander\dist\index.js"
$cdEntry = Join-Path $baseDir "node_modules\chrome-devtools-mcp\out\Default\gen\src\bin\chrome-devtools-mcp.js"

$configObj = [ordered]@{
    mcpServers = [ordered]@{
        "desktop-commander" = [ordered]@{
            command = "node"
            args = @($dcEntry)
        }
        "chrome-devtools" = [ordered]@{
            command = "node"
            args = @(
                $cdEntry,
                "--autoConnect",
                "--allow-unrestricted-paths",
                "--no-usage-statistics",
                "--no-performance-crux"
            )
        }
        "windows-mcp" = [ordered]@{
            command = $winMcpPath
            args = @("serve", "--transport", "stdio")
        }
    }
}

$configJson = $configObj | ConvertTo-Json -Depth 6
$configOutPath = Join-Path $baseDir "config.json"
[System.IO.File]::WriteAllText($configOutPath, $configJson, (New-Object System.Text.UTF8Encoding $false))

Write-Host "Setup complete!"
Write-Host "- Generated: $configOutPath"
Write-Host "- Next: Double-click start_mcp_proxy_hidden.vbs and load extension-patched in chrome://extensions/"
