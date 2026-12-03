@echo off
chcp 65001 >nul
cd /d "%~dp0"
title Gemini MCP SuperAssistant Proxy

echo ==================================================
echo   MCP SuperAssistant Local Proxy (Desktop Commander)
echo   Endpoint URL : http://localhost:3006/sse
echo   Transport    : SSE
echo   Keep this window open while using Gemini in browser.
echo ==================================================
echo.

call ".\node_modules\.bin\mcp-superassistant-proxy.cmd" --config "%~dp0config.json" --outputTransport sse --port 3006

echo.
echo Proxy exited. Press any key to close...
pause >nul
