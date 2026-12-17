@echo off
echo [1/6] Updating Go dependencies...
go mod tidy

echo [2/6] Generating icon resources (rsrc)...
where rsrc >nul 2>nul
if %errorlevel%==0 (
    rsrc -arch=386 -ico icon.ico -o cmd\server\rsrc.syso
    rsrc -arch=386 -ico icon.ico -o cmd\agent\rsrc.syso
    rsrc -arch=386 -ico icon.ico -o cmd\tray\rsrc.syso
) else (
    echo WARNING: rsrc not found, building without custom icons.
)

echo [3/6] Building Server...
set GOOS=windows
set GOARCH=386
go build -ldflags="-s -w" -o dist\nocboard-server.exe .\cmd\server
set GOOS=linux
set GOARCH=amd64
go build -ldflags="-s -w" -o dist\nocboard-server-linux .\cmd\server
set GOOS=
set GOARCH=

echo [4/6] Building Agent...
set GOOS=windows
set GOARCH=386
go build -ldflags="-s -w" -o dist\nocboard-agent.exe .\cmd\agent
set GOOS=linux
set GOARCH=amd64
go build -ldflags="-s -w" -o dist\nocboard-agent-linux .\cmd\agent
set GOOS=
set GOARCH=

echo [5/6] Building Tray...
go build -ldflags="-s -w -H=windowsgui" -o dist\nocboard-tray.exe .\cmd\tray

echo [6/6] Building installers...
if exist "C:\Program Files (x86)\Inno Setup 6\ISCC.exe" (
    "C:\Program Files (x86)\Inno Setup 6\ISCC.exe" installer\server.iss
    "C:\Program Files (x86)\Inno Setup 6\ISCC.exe" installer\agent.iss
) else (
    echo WARNING: Inno Setup 6 not found, skipping Setup.exe.
)

echo.
echo ALL DONE! Check dist/ folder.
pause
