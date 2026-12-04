# Start the user's current Chrome profile with remote debugging.
# Does not launch a second user-data-dir. If Chrome is already open, exits
# instead of attaching tools to another Google account.
$ErrorActionPreference = "Stop"

$userData = Join-Path $env:LOCALAPPDATA "Google\Chrome\User Data"
$profile = "Default"
$localStatePath = Join-Path $userData "Local State"
if (Test-Path $localStatePath) {
    $state = Get-Content $localStatePath -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($state.profile.last_used) {
        $profile = [string]$state.profile.last_used
    }
}

$chromeCandidates = @(
    (Join-Path $env:ProgramFiles "Google\Chrome\Application\chrome.exe"),
    (Join-Path ${env:ProgramFiles(x86)} "Google\Chrome\Application\chrome.exe"),
    (Join-Path $env:LOCALAPPDATA "Google\Chrome\Application\chrome.exe")
)
$chromeExe = $chromeCandidates | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if (-not $chromeExe) {
    Write-Error "Google Chrome executable not found."
    exit 1
}

$portOpen = $false
$client = New-Object System.Net.Sockets.TcpClient
try {
    $wait = $client.BeginConnect("127.0.0.1", 9222, $null, $null)
    $portOpen = $wait.AsyncWaitHandle.WaitOne(400, $false) -and $client.Connected
}
catch {
    $portOpen = $false
}
finally {
    $client.Close()
}

$chromeRunning = @(Get-CimInstance Win32_Process -Filter "Name = 'chrome.exe'" -ErrorAction SilentlyContinue).Count -gt 0

if ($portOpen) {
    Write-Host "Port 9222 is already open. Expected profile: $profile"
    Write-Host "If tools still open another Google account, quit every Chrome window, then run this script again."
    exit 0
}

if ($chromeRunning) {
    Write-Host "Chrome is already running without port 9222."
    Write-Host "Quit every Chrome window, then run this script again. It will open only profile '$profile' and will not start another browser."
    exit 1
}

$chromeArgs = "--remote-debugging-port=9222 --user-data-dir=""$userData"" --profile-directory=""$profile"""
Start-Process -FilePath $chromeExe -ArgumentList $chromeArgs
Write-Host "Started Chrome profile '$profile' with remote debugging on port 9222."
exit 0
