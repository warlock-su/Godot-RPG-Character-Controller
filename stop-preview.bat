@echo off
setlocal
set "THREE_PREVIEW_PROJECT=%~dp0"

powershell.exe -NoProfile -Command ^
    "$ErrorActionPreference = 'Stop';" ^
    "$listener = Get-NetTCPConnection -State Listen -LocalAddress 127.0.0.1 -LocalPort 8767 -ErrorAction SilentlyContinue;" ^
    "if (-not $listener) { Write-Host 'Preview is already stopped.'; exit 0 };" ^
    "$preview = Get-CimInstance Win32_Process -Filter ('ProcessId = ' + $listener.OwningProcess);" ^
    "$projectPath = [regex]::Escape($env:THREE_PREVIEW_PROJECT.TrimEnd([char]92));" ^
    "$arguments = '\s--path\s+\x22?' + $projectPath + '\x22?\s+res://addons/three_gateway/runner\.tscn(?:\s|$)';" ^
    "if ($preview.CommandLine -notmatch $arguments) { throw 'Port 8767 is used by another application.' };" ^
    "Stop-Process -Id $preview.ProcessId;" ^
    "Write-Host 'Preview stopped.'"

if errorlevel 1 (
    pause
    exit /b 1
)
exit /b 0
