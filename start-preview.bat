@echo off
setlocal
set "THREE_PREVIEW_PROJECT=%~dp0"
set "THREE_PREVIEW_SCRIPT=%USERPROFILE%\.codex\skills\godot-theejs-gateway\scripts\gateway.py"

powershell.exe -NoProfile -Command ^
    "$ErrorActionPreference = 'Stop';" ^
    "if (Get-NetTCPConnection -State Listen -LocalPort 8767 -ErrorAction SilentlyContinue) { throw 'Port 8767 is already in use.' };" ^
    "if (-not (Test-Path -LiteralPath $env:THREE_PREVIEW_SCRIPT -PathType Leaf)) { throw ('Gateway script not found: ' + $env:THREE_PREVIEW_SCRIPT) };" ^
    "$python = Get-Command python.exe -CommandType Application | Select-Object -First 1 -ExpandProperty Source;" ^
    "$logs = Join-Path $env:THREE_PREVIEW_PROJECT '.godot\three_gateway';" ^
    "$null = [IO.Directory]::CreateDirectory($logs);" ^
    "$stdout = Join-Path $logs 'preview.log';" ^
    "$stderr = Join-Path $logs 'preview-error.log';" ^
    "$scriptPath = '{0}{1}{0}' -f [char]34, $env:THREE_PREVIEW_SCRIPT;" ^
    "$preview = Start-Process -FilePath $python -ArgumentList @($scriptPath, 'run', '--project', '.', '--port', '8767', '--scene', 'res://preview/rpg_preview.tscn') -WorkingDirectory $env:THREE_PREVIEW_PROJECT -WindowStyle Hidden -RedirectStandardOutput $stdout -RedirectStandardError $stderr -PassThru;" ^
    "for ($attempt = 0; $attempt -lt 20; $attempt++) {" ^
    "    if ($preview.WaitForExit(250)) { throw ('Preview exited during startup. See ' + $stderr) };" ^
    "    if (Get-NetTCPConnection -State Listen -LocalAddress 127.0.0.1 -LocalPort 8767 -ErrorAction SilentlyContinue) {" ^
    "        Write-Host 'Preview ready at http://127.0.0.1:8767/'; exit 0" ^
    "    }" ^
    "};" ^
    "throw ('Preview did not become ready. See ' + $stdout + ' and ' + $stderr)"

if errorlevel 1 (
    pause
    exit /b 1
)
exit /b 0
