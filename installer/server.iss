[Setup]
AppName=NocBoard Server
AppVersion=2.0
DefaultDirName={autopf}\NocBoard Server
DefaultGroupName=NocBoard Server
OutputDir=..\dist
OutputBaseFilename=NocBoard-Server-Setup
SetupIconFile=..\icon.ico
UninstallDisplayIcon={app}\nocboard-tray.exe
Compression=lzma2
SolidCompression=yes
PrivilegesRequired=admin
WizardStyle=modern

[Tasks]
Name: "desktopicon"; Description: "Создать ярлык на Рабочем столе"; GroupDescription: "Дополнительные значки:"

[Files]
Source: "..\dist\nocboard-server.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\dist\nocboard-tray.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\icon.ico"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{group}\Открыть NocBoard Server"; Filename: "http://localhost:{code:GetPort}"; IconFilename: "{app}\icon.ico"
Name: "{group}\NocBoard Tray"; Filename: "{app}\nocboard-tray.exe"
Name: "{autodesktop}\NocBoard Server"; Filename: "http://localhost:{code:GetPort}"; IconFilename: "{app}\icon.ico"; Tasks: desktopicon
Name: "{commonstartup}\NocBoard Tray"; Filename: "{app}\nocboard-tray.exe"

[Run]
Filename: "{app}\nocboard-server.exe"; Parameters: "install --port {code:GetPort} --pass ""{code:GetPass}"" --pub-ip ""{code:GetPubIP}"" --loc-ip ""{code:GetLocIP}"""; Flags: runhidden waituntilterminated
Filename: "{app}\nocboard-tray.exe"; Flags: nowait postinstall skipifsilent; Description: "Запустить значок управления в трее"
Filename: "http://localhost:{code:GetPort}"; Flags: shellexec postinstall skipifsilent; Description: "Открыть NocBoard в браузере"

[UninstallRun]
Filename: "taskkill"; Parameters: "/F /IM nocboard-tray.exe"; Flags: runhidden; RunOnceId: "KillTray"
Filename: "{app}\nocboard-server.exe"; Parameters: "uninstall"; Flags: runhidden waituntilterminated; RunOnceId: "UninstSvc"

[Code]
var
  CfgPage: TInputQueryWizardPage;

procedure InitializeWizard;
begin
  CfgPage := CreateInputQueryPage(wpSelectDir,
    'Настройка NocBoard Server',
    'Укажите параметры работы сервера мониторинга',
    'По умолчанию пароль входа в панель: admin (рекомендуем сразу задать свой).');
  CfgPage.Add('Порт веб-интерфейса:', False);
  CfgPage.Add('Внешний IP или домен сервера (для удалённых клиентов):', False);
  CfgPage.Add('Локальный IP сервера (для клиентов в локальной сети):', False);
  CfgPage.Add('Пароль администратора (по умолч. admin  задайте свой):', True);

  CfgPage.Values[0] := '9100';
  CfgPage.Values[1] := '';
  CfgPage.Values[2] := '';
  CfgPage.Values[3] := 'admin';
end;

function GetPort(Param: String): String; begin Result := CfgPage.Values[0]; end;
function GetPubIP(Param: String): String; begin Result := CfgPage.Values[1]; end;
function GetLocIP(Param: String): String; begin Result := CfgPage.Values[2]; end;
function GetPass(Param: String): String; begin Result := CfgPage.Values[3]; end;