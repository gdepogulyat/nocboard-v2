cd $env:USERPROFILE\Desktop\nocboard-v2
go build -ldflags="-s -w" -o dist\nocboard-server.exe .\cmd\server
Stop-Service NocBoardServer -Force -ErrorAction SilentlyContinue
Copy-Item dist\nocboard-server.exe "C:\Program Files (x86)\NocBoard Server\nocboard-server.exe" -Force
Start-Service NocBoardServer
Get-Service NocBoardServer | Select-Object Status
(Get-Item "C:\Program Files (x86)\NocBoard Server\nocboard-server.exe").LastWriteTime