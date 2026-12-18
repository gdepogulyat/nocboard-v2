[Setup]
AppName=NocBoard Server
AppVersion=2.0
AppVerName=NocBoard Server
DefaultDirName={commonpf32}\NocBoard Server
DefaultGroupName=NocBoard Server
OutputDir=..\dist
OutputBaseFilename=NocBoard-Server-Setup
SetupIconFile=..\icon.ico
UninstallDisplayIcon={app}\icon.ico
Compression=lzma2
SolidCompression=yes
PrivilegesRequired=admin
WizardStyle=modern

[Languages]
Name: "ru"; MessagesFile: "compiler:Languages\Russian.isl"
Name: "en"; MessagesFile: "compiler:Default.isl"

[CustomMessages]
en.ConfigTitle=NocBoard Server Setup
en.ConfigDesc=Specify the web interface port and administrator password
en.ConfigSub=Web interface port (default 9100) and password (default admin)
en.PortLabel=Web interface port:
en.PasswordLabel=Administrator password:
en.LaunchTray=Launch server (tray icon)

ru.ConfigTitle=Настройка NocBoard Server
ru.ConfigDesc=Укажите порт веб-интерфейса и пароль администратора
ru.ConfigSub=Порт веб-интерфейса (по умолчанию 9100) и пароль (по умолчанию admin)
ru.PortLabel=Порт веб-интерфейса:
ru.PasswordLabel=Пароль администратора:
ru.LaunchTray=Запустить сервер (значок в трее)

[Files]
Source: "..\dist\nocboard-server.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\icon.ico"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\dist\nocboard-tray.exe"; DestDir: "{app}"; Flags: ignoreversion skipifsourcedoesntexist

[Icons]
Name: "{commondesktop}\NocBoard Server"; Filename: "{app}\nocboard-tray.exe"; WorkingDir: "{app}"; IconFilename: "{app}\icon.ico"

[Run]
Filename: "{app}\nocboard-server.exe"; Parameters: "install --port {code:GetPort} --pass {code:GetPass} --lang {code:GetSelectedLang}"; Flags: runhidden waituntilterminated
Filename: "{app}\nocboard-tray.exe"; Description: "{cm:LaunchTray}"; Flags: nowait postinstall skipifsilent; Check: TrayExists

[UninstallRun]
Filename: "{app}\nocboard-server.exe"; Parameters: "uninstall"; Flags: runhidden waituntilterminated; RunOnceId: "UninstServer"

[Code]
var
  CfgPage: TInputQueryWizardPage;

function GetPort(Param: String): String; begin Result := CfgPage.Values[0]; end;
function GetPass(Param: String): String; begin Result := CfgPage.Values[1]; end;
function GetSelectedLang(Param: String): String; begin Result := ActiveLanguage; end;
function TrayExists(): Boolean; begin Result := FileExists(ExpandConstant('{app}\nocboard-tray.exe')); end;

procedure InitializeWizard;
begin
  CfgPage := CreateInputQueryPage(wpSelectDir,
    CustomMessage('ConfigTitle'),
    CustomMessage('ConfigDesc'),
    CustomMessage('ConfigSub'));
  CfgPage.Add(CustomMessage('PortLabel'), False);
  CfgPage.Add(CustomMessage('PasswordLabel'), False);
  CfgPage.Values[0] := '9100';
  CfgPage.Values[1] := 'admin';
end;