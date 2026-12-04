$ErrorActionPreference = 'Stop'

$baseDir = $PSScriptRoot
Set-Location $baseDir

function Refresh-EnvPath {
    $machinePath = [System.Environment]::GetEnvironmentVariable("Path", "Machine")
    $userPath = [System.Environment]::GetEnvironmentVariable("Path", "User")
    $localBin = Join-Path $env:USERPROFILE ".local\bin"
    $parts = @($machinePath, $userPath, $localBin) | Where-Object { $_ -and $_.Trim() -ne "" }
    $env:Path = ($parts -join ";")
}

Refresh-EnvPath

Write-Host "[1/6] Checking Node.js & npm..."
$nodeCmd = Get-Command node -ErrorAction SilentlyContinue
$npmCmd = Get-Command npm -ErrorAction SilentlyContinue
if (-not $nodeCmd -or -not $npmCmd) {
    $wingetCmd = Get-Command winget -ErrorAction SilentlyContinue
    if (-not $wingetCmd) {
        throw "Node.js is missing and winget is unavailable. Please install Node.js LTS from https://nodejs.org/"
    }
    Write-Host "Node.js not found. Installing OpenJS.NodeJS.LTS via winget..."
    & winget install -e --id OpenJS.NodeJS.LTS --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to install Node.js via winget (exit code $LASTEXITCODE)."
    }
    Refresh-EnvPath
    $nodeCmd = Get-Command node -ErrorAction SilentlyContinue
    $npmCmd = Get-Command npm -ErrorAction SilentlyContinue
    if (-not $nodeCmd -or -not $npmCmd) {
        throw "Node.js was installed, please reopen terminal and run install.bat / setup.ps1 again."
    }
}

Write-Host "[2/6] Installing npm dependencies..."
& npm install
if ($LASTEXITCODE -ne 0) {
    throw "npm install failed with exit code $LASTEXITCODE"
}

Write-Host "[3/6] Checking windows-mcp (via uv)..."
$winMcpPath = Join-Path $env:USERPROFILE ".local\bin\windows-mcp.exe"
$winMcpCmd = Get-Command windows-mcp -ErrorAction SilentlyContinue
if ($winMcpCmd) {
    $winMcpPath = $winMcpCmd.Source
} elseif (-not (Test-Path $winMcpPath)) {
    $uvCmd = Get-Command uv -ErrorAction SilentlyContinue
    if (-not $uvCmd) {
        Write-Host "uv not found. Installing uv..."
        Invoke-RestMethod "https://astral.sh/uv/install.ps1" | Invoke-Expression
        Refresh-EnvPath
        $uvCmd = Get-Command uv -ErrorAction SilentlyContinue
    }
    if (-not $uvCmd) {
        throw "Failed to install uv. Please install uv manually and run: uv tool install windows-mcp"
    }
    Write-Host "Installing windows-mcp via uv..."
    & uv tool install windows-mcp
    if ($LASTEXITCODE -ne 0) {
        throw "uv tool install windows-mcp failed with exit code $LASTEXITCODE"
    }
    Refresh-EnvPath
    $winMcpCmd = Get-Command windows-mcp -ErrorAction SilentlyContinue
    if ($winMcpCmd) { $winMcpPath = $winMcpCmd.Source }
}

Write-Host "[4/6] Generating local config.json..."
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
                "--browserUrl",
                "http://127.0.0.1:9222",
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

Write-Host "[5/6] Creating Chrome MCP Debug shortcut & starting proxy..."
$chromeCandidates = @(
    (Join-Path $env:ProgramFiles "Google\Chrome\Application\chrome.exe"),
    (Join-Path ${env:ProgramFiles(x86)} "Google\Chrome\Application\chrome.exe"),
    (Join-Path $env:LOCALAPPDATA "Google\Chrome\Application\chrome.exe")
) | Where-Object { $_ -and (Test-Path $_) }

$chromeExe = $chromeCandidates | Select-Object -First 1
if ($chromeExe) {
    $desktopDir = [Environment]::GetFolderPath("Desktop")
    $shortcutPath = Join-Path $desktopDir "Chrome (MCP Debug).lnk"
    $wsh = New-Object -ComObject WScript.Shell
    $sc = $wsh.CreateShortcut($shortcutPath)
    $debugScript = Join-Path $baseDir "start_chrome_debug.ps1"
    $sc.TargetPath = "powershell.exe"
    $sc.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$debugScript`""
    $sc.WorkingDirectory = $baseDir
    $sc.Save()
    Write-Host "- Desktop shortcut created: $shortcutPath"
} else {
    Write-Warning "Google Chrome executable not found; skipping desktop shortcut creation."
}

$daemonScript = Join-Path $baseDir "run_proxy_daemon.ps1"
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $daemonScript

Write-Host "[6/6] Copying extension path to clipboard..."
$extPath = Join-Path $baseDir "extension-patched"
try {
    Set-Clipboard -Value $extPath
    Write-Host "- Copied to clipboard: $extPath"
} catch {
    Write-Host "- Extension path: $extPath"
}

Write-Host ""
Write-Host "=== Setup complete! ==="
Write-Host "Proxy is running on http://localhost:3006/sse"
Write-Host "Remaining manual browser steps (once per PC):"
Write-Host "  1. Quit all Chrome windows, then launch the desktop shortcut 'Chrome (MCP Debug)'. It opens only the last-used profile on port 9222."
Write-Host "  2. Open chrome://extensions/ -> Enable Developer Mode -> Load unpacked -> Ctrl+V ($extPath)."
Write-Host "  3. On gemini.google.com, disable built-in 'Browser (5/5)' in MCP SuperAssistant sidebar."
Write-Host "  4. If using a new Google account, paste gemini_gem_instructions.md into https://gemini.google.com/customize/skills"
