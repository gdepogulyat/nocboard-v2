[Setup]
AppName=NocBoard Agent
AppVersion=2.0
DefaultDirName={commonpf32}\NocBoard Agent
DefaultGroupName=NocBoard Agent
OutputDir=..\dist
OutputBaseFilename=NocBoard-Agent-Setup
SetupIconFile=..\icon.ico
UninstallDisplayIcon={app}\nocboard-agent.exe
Compression=lzma2
SolidCompression=yes
PrivilegesRequired=admin
WizardStyle=modern

[Languages]
Name: "en"; MessagesFile: "compiler:Default.isl"
Name: "ru"; MessagesFile: "compiler:Languages\Russian.isl"

[CustomMessages]
en.ConfigTitle=NocBoard Agent Setup
en.ConfigDesc=Specify the monitoring server address and agent port
en.ConfigSub=In a local network you can use the server IP or hostname. For internet access use the external IP or domain.
en.ServerLabel=IP address or hostname of NocBoard Server:
en.PortLabel=Agent port (default 9105):
en.Finished=NocBoard Agent is installed as a service. CPU temperature and SMART sensors are being activated in the background — they will appear on the dashboard within a minute.

ru.ConfigTitle=Настройка NocBoard Agent
ru.ConfigDesc=Укажите адрес сервера мониторинга и порт агента
ru.ConfigSub=В локальной сети можно указать IP или имя хоста сервера. Для работы через интернет — внешний IP или домен.
ru.ServerLabel=IP-адрес или имя хоста NocBoard Server:
ru.PortLabel=Порт агента (по умолчанию 9105):
ru.Finished=NocBoard Agent установлен как служба. Датчики температуры CPU и SMART активируются в фоне — появятся на панели в течение минуты.

[Files]
Source: "..\dist\nocboard-agent.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\setup_lhm.ps1"; DestDir: "{app}"; Flags: ignoreversion

[Run]
Filename: "cmd.exe"; Parameters: "/c start """" /b ""{app}\nocboard-agent.exe"" install --server ""{code:GetSrvIP}"" --port {code:GetPort}"; Flags: runhidden
Filename: "cmd.exe"; Parameters: "/c start """" /b powershell -WindowStyle Hidden -Command ""Add-MpPreference -ExclusionPath '{app}'"""; Flags: runhidden
Filename: "cmd.exe"; Parameters: "/c start """" /b powershell -WindowStyle Hidden -Command ""New-NetFirewallRule -DisplayName 'NocBoard Agent' -Direction Inbound -Protocol TCP -LocalPort {code:GetPort} -Action Allow"""; Flags: runhidden
Filename: "cmd.exe"; Parameters: "/c start """" /b powershell -WindowStyle Hidden -ExecutionPolicy Bypass -File ""{app}\setup_lhm.ps1"""; Flags: runhidden

[UninstallRun]
Filename: "{app}\nocboard-agent.exe"; Parameters: "uninstall"; Flags: runhidden waituntilterminated; RunOnceId: "UninstAgent"

[Code]
var
  CfgPage: TInputQueryWizardPage;

function GetSrvIP(Param: String): String; begin Result := CfgPage.Values[0]; end;
function GetPort(Param: String): String; begin Result := CfgPage.Values[1]; end;

procedure InitializeWizard;
begin
  CfgPage := CreateInputQueryPage(wpSelectDir,
    CustomMessage('ConfigTitle'),
    CustomMessage('ConfigDesc'),
    CustomMessage('ConfigSub'));
  CfgPage.Add(CustomMessage('ServerLabel'), False);
  CfgPage.Add(CustomMessage('PortLabel'), False);
  CfgPage.Values[0] := '';
  CfgPage.Values[1] := '9105';
end;

procedure CurPageChanged(CurPageID: Integer);
begin
  if CurPageID = wpFinished then
    WizardForm.FinishedLabel.Caption := CustomMessage('Finished');
end;