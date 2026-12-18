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
Name: "ru"; MessagesFile: "compiler:Languages\Russian.isl"
Name: "en"; MessagesFile: "compiler:Default.isl"

[CustomMessages]
en.ConfigTitle=NocBoard Agent Setup
en.ConfigDesc=Specify the monitoring server address and agent port
en.ConfigSub=In a local network you can use the server IP or hostname. For internet access use the external IP or domain.
en.ServerLabel=IP address or hostname of NocBoard Server:
en.PortLabel=Agent port (default 9105):
en.Finished=NocBoard Agent is installed and running as a service.
en.SensorHint=The installer already added this folder to Windows Defender exclusions and opened the firewall port. To enable sensors manually, copy the command below and run it in PowerShell as Administrator. Or keep the checkbox ticked to install sensors automatically.
en.CopyBtn=Copy command
en.Copied=Copied!
en.RunSensorLabel=Install sensors automatically

ru.ConfigTitle=Настройка NocBoard Agent
ru.ConfigDesc=Укажите адрес сервера мониторинга и порт агента
ru.ConfigSub=В локальной сети можно указать IP или имя хоста сервера. Для работы через интернет — внешний IP или домен.
ru.ServerLabel=IP-адрес или имя хоста NocBoard Server:
ru.PortLabel=Порт агента (по умолчанию 9105):
ru.Finished=NocBoard Agent установлен и запущен как служба.
ru.SensorHint=Инсталлятор уже добавил папку в исключения Defender и открыл порт в брандмауэре. Для ручной установки датчиков скопируйте команду ниже и выполните её в PowerShell от имени администратора. Или оставьте галочку, чтобы датчики установились автоматически.
ru.CopyBtn=Скопировать команду
ru.Copied=Скопировано!
ru.RunSensorLabel=Выполнить установку датчиков автоматически

[Files]
Source: "..\dist\nocboard-agent.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\setup_lhm.ps1"; DestDir: "{app}"; Flags: ignoreversion

[Run]
Filename: "powershell.exe"; Parameters: "-NoProfile -Command ""Add-MpPreference -ExclusionPath '{app}' -ErrorAction SilentlyContinue"""; Flags: runhidden
Filename: "powershell.exe"; Parameters: "-NoProfile -Command ""New-NetFirewallRule -DisplayName 'NocBoard Agent' -Direction Inbound -Protocol TCP -LocalPort {code:GetPort} -Action Allow -ErrorAction SilentlyContinue"""; Flags: runhidden
Filename: "{app}\nocboard-agent.exe"; Parameters: "install --server ""{code:GetSrvIP}"" --port {code:GetPort}"; Flags: runhidden
Filename: "powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File ""{app}\setup_lhm.ps1"""; Flags: runhidden postinstall skipifsilent; Description: "{cm:RunSensorLabel}"

[UninstallRun]
Filename: "{app}\nocboard-agent.exe"; Parameters: "uninstall"; Flags: runhidden waituntilterminated; RunOnceId: "UninstAgent"

[Code]
var
  CfgPage: TInputQueryWizardPage;
  HintLabel: TNewStaticText;
  CmdEdit: TNewEdit;
  CopyBtn: TNewButton;

function GetSrvIP(Param: String): String; begin Result := CfgPage.Values[0]; end;
function GetPort(Param: String): String; begin Result := CfgPage.Values[1]; end;

procedure CopyOnClick(Sender: TObject);
var
  ResultCode: Integer;
begin
  Exec('powershell.exe', '-NoProfile -Command "Set-Clipboard -Value ''' + CmdEdit.Text + '''"', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
  CopyBtn.Caption := CustomMessage('Copied');
end;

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
var
  Y: Integer;
  L: Integer;
  W: Integer;
begin
  if CurPageID = wpFinished then
  begin
    WizardForm.FinishedLabel.Caption := CustomMessage('Finished');
    L := WizardForm.FinishedLabel.Left;
    W := WizardForm.FinishedLabel.Width;
    Y := WizardForm.FinishedLabel.Top + WizardForm.FinishedLabel.Height + ScaleY(70);

    if HintLabel = nil then
    begin
      HintLabel := TNewStaticText.Create(WizardForm);
      HintLabel.Parent := WizardForm.FinishedPage;
      HintLabel.Left := L;
      HintLabel.Top := Y;
      HintLabel.Width := W;
      HintLabel.WordWrap := True;
      HintLabel.Caption := CustomMessage('SensorHint');

      CmdEdit := TNewEdit.Create(WizardForm);
      CmdEdit.Parent := WizardForm.FinishedPage;
      CmdEdit.Left := L;
      CmdEdit.Top := Y + ScaleY(80);
      CmdEdit.Width := W - ScaleX(150);
      CmdEdit.Height := ScaleY(24);
      CmdEdit.ReadOnly := True;
      CmdEdit.Font.Name := 'Consolas';
      CmdEdit.Font.Size := 9;
      CmdEdit.Text := 'powershell -ExecutionPolicy Bypass -File "' + ExpandConstant('{app}\setup_lhm.ps1') + '"';

      CopyBtn := TNewButton.Create(WizardForm);
      CopyBtn.Parent := WizardForm.FinishedPage;
      CopyBtn.Left := L + CmdEdit.Width + ScaleX(10);
      CopyBtn.Top := CmdEdit.Top;
      CopyBtn.Width := ScaleX(140);
      CopyBtn.Height := ScaleY(24);
      CopyBtn.Caption := CustomMessage('CopyBtn');
      CopyBtn.OnClick := @CopyOnClick;
    end;
  end;
end;