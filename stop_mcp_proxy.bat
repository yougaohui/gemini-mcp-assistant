@echo off
chcp 65001 >nul
echo Stopping Gemini MCP SuperAssistant Proxy on port 3006...
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$conns = Get-NetTCPConnection -LocalPort 3006 -State Listen -ErrorAction SilentlyContinue; if (-not $conns) { Write-Output 'No process is listening on port 3006.'; exit 0 }; $stopped = $false; foreach ($pidVal in ($conns | Select-Object -ExpandProperty OwningProcess -Unique)) { $proc = Get-CimInstance Win32_Process -Filter ('ProcessId=' + $pidVal) -ErrorAction SilentlyContinue; if ($proc -and $proc.CommandLine -like '*mcp-superassistant-proxy*') { Write-Output ('Stopping PID ' + $pidVal + '...'); & taskkill /T /F /PID $pidVal; $stopped = $true } else { Write-Output ('Skipping PID ' + $pidVal + ' (not mcp-superassistant-proxy).') } }; if (-not $stopped) { Write-Output 'No matching mcp-superassistant-proxy process stopped.' }"
pause
