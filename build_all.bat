@echo off
echo [1/6] Updating Go dependencies...
go mod tidy

echo [2/6] Building Server...
set GOOS=windows
set GOARCH=386
go build -ldflags="-s -w" -o dist\nocboard-server.exe .\cmd\server
set GOOS=linux
set GOARCH=amd64
go build -ldflags="-s -w" -o dist\nocboard-server-linux .\cmd\server
set GOOS=
set GOARCH=

echo [3/6] Building Agent...
set GOOS=windows
set GOARCH=386
go build -ldflags="-s -w" -o dist\nocboard-agent.exe .\cmd\agent
set GOOS=linux
set GOARCH=amd64
go build -ldflags="-s -w" -o dist\nocboard-agent-linux .\cmd\agent
set GOOS=
set GOARCH=

echo [4/6] Building Tray...
go build -ldflags="-s -w -H=windowsgui" -o dist\nocboard-tray.exe .\cmd\tray

echo [5/6] Building installers...
set "ISCC="
if exist "C:\Program Files (x86)\Inno Setup 6\ISCC.exe" set "ISCC=C:\Program Files (x86)\Inno Setup 6\ISCC.exe"
if exist "C:\Program Files\Inno Setup 6\ISCC.exe" set "ISCC=C:\Program Files\Inno Setup 6\ISCC.exe"
if exist "C:\Program Files (x86)\Inno Setup 7\ISCC.exe" set "ISCC=C:\Program Files (x86)\Inno Setup 7\ISCC.exe"
if exist "C:\Program Files\Inno Setup 7\ISCC.exe" set "ISCC=C:\Program Files\Inno Setup 7\ISCC.exe"
if not "%ISCC%"=="" (
    "%ISCC%" installer\server.iss
    "%ISCC%" installer\agent.iss
) else (
    echo WARNING: Inno Setup not found, skipping Setup.exe.
)

echo [6/6] ALL DONE! Check dist/ folder.
pause