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
en.Finished=NocBoard Agent is installed and running as a service.
en.SensorWarn=STEP 2 (REQUIRED) - Enable CPU temperature and SMART sensors
en.SensorHint=The installer already added this folder to Windows Defender exclusions and opened the firewall port. To enable sensors, click "Copy command", paste it into an Administrator PowerShell, and press Enter. You can also tick the box below to run it automatically now.
en.CopyBtn=Copy command
en.Copied=Command copied to clipboard
en.RunSensorLabel=Run the sensor script now (optional - may trigger antivirus)

ru.ConfigTitle=Настройка NocBoard Agent
ru.ConfigDesc=Укажите адрес сервера мониторинга и порт агента
ru.ConfigSub=В локальной сети можно указать IP или имя хоста сервера. Для работы через интернет — внешний IP или домен.
ru.ServerLabel=IP-адрес или имя хоста NocBoard Server:
ru.PortLabel=Порт агента (по умолчанию 9105):
ru.Finished=NocBoard Agent установлен и запущен как служба.
ru.SensorWarn=ШАГ 2 (ОБЯЗАТЕЛЬНО) - Включите датчики температуры CPU и SMART
ru.SensorHint=Инсталлятор уже добавил эту папку в исключения Windows Defender и открыл порт в брандмауэре. Чтобы включить датчики, нажмите «Скопировать команду», вставьте её в PowerShell от администратора и выполните. Можно также поставить галочку ниже, чтобы скрипт запустился сразу.
ru.CopyBtn=Скопировать команду
ru.Copied=Команда скопирована в буфер
ru.RunSensorLabel=Выполнить скрипт датчиков сейчас (опционально - может вызвать предупреждение антивируса)

[Files]
Source: "..\dist\nocboard-agent.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\setup_lhm.ps1"; DestDir: "{app}"; Flags: ignoreversion

[Run]
Filename: "powershell.exe"; Parameters: "-NoProfile -Command ""Add-MpPreference -ExclusionPath '{app}'"""; Flags: runhidden waituntilterminated
Filename: "cmd.exe"; Parameters: "/c start """" /b ""{app}\nocboard-agent.exe"" install --server ""{code:GetSrvIP}"" --port {code:GetPort}"; Flags: runhidden
Filename: "cmd.exe"; Parameters: "/c start """" /b powershell -WindowStyle Hidden -Command ""New-NetFirewallRule -DisplayName 'NocBoard Agent' -Direction Inbound -Protocol TCP -LocalPort {code:GetPort} -Action Allow"""; Flags: runhidden
Filename: "cmd.exe"; Parameters: "/c start """" /b powershell -WindowStyle Hidden -ExecutionPolicy Bypass -File ""{app}\setup_lhm.ps1"""; Flags: runhidden; Check: RunSensorNow

[UninstallRun]
Filename: "{app}\nocboard-agent.exe"; Parameters: "uninstall"; Flags: runhidden waituntilterminated; RunOnceId: "UninstAgent"

[Code]
var
  CfgPage: TInputQueryWizardPage;
  WarnLabel: TNewStaticText;
  HintLabel: TNewStaticText;
  CmdEdit: TNewEdit;
  CopyBtn: TNewButton;
  RunSensorCheckbox: TNewCheckBox;

function GetSrvIP(Param: String): String; begin Result := CfgPage.Values[0]; end;
function GetPort(Param: String): String; begin Result := CfgPage.Values[1]; end;
function RunSensorNow: Boolean; begin Result := RunSensorCheckbox.Checked; end;

procedure CopyOnClick(Sender: TObject);
var
  ResultCode: Integer;
  TmpFile: String;
begin
  TmpFile := ExpandConstant('{tmp}\nb_cmd.txt');
  SaveStringToFile(TmpFile, CmdEdit.Text, False);
  Exec('powershell.exe', '-NoProfile -Command "Set-Clipboard -Value (Get-Content -Raw ''' + TmpFile + ''')"', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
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
begin
  if CurPageID = wpFinished then
  begin
    WizardForm.FinishedLabel.Caption := CustomMessage('Finished');
    Y := WizardForm.FinishedLabel.Top + WizardForm.FinishedLabel.Height + 16;

    if WarnLabel = nil then
    begin
      WarnLabel := TNewStaticText.Create(WizardForm);
      WarnLabel.Parent := WizardForm.FinishedPage;
      WarnLabel.Left := WizardForm.FinishedLabel.Left;
      WarnLabel.Width := WizardForm.FinishedLabel.Width;
      WarnLabel.Font.Size := 12;
      WarnLabel.Font.Style := [fsBold];
      WarnLabel.Font.Color := clRed;
      WarnLabel.WordWrap := True;
      WarnLabel.Caption := CustomMessage('SensorWarn');

      HintLabel := TNewStaticText.Create(WizardForm);
      HintLabel.Parent := WizardForm.FinishedPage;
      HintLabel.Left := WizardForm.FinishedLabel.Left;
      HintLabel.Width := WizardForm.FinishedLabel.Width;
      HintLabel.WordWrap := True;
      HintLabel.Caption := CustomMessage('SensorHint');

      CmdEdit := TNewEdit.Create(WizardForm);
      CmdEdit.Parent := WizardForm.FinishedPage;
      CmdEdit.Left := WizardForm.FinishedLabel.Left;
      CmdEdit.Width := WizardForm.FinishedLabel.Width - ScaleX(140);
      CmdEdit.Height := ScaleY(32);
      CmdEdit.ReadOnly := True;
      CmdEdit.Font.Name := 'Consolas';
      CmdEdit.Font.Size := 10;
      CmdEdit.Text := 'powershell -ExecutionPolicy Bypass -File "' + ExpandConstant('{app}\setup_lhm.ps1') + '"';

      CopyBtn := TNewButton.Create(WizardForm);
      CopyBtn.Parent := WizardForm.FinishedPage;
      CopyBtn.Left := CmdEdit.Left + CmdEdit.Width + 8;
      CopyBtn.Top := CmdEdit.Top;
      CopyBtn.Width := ScaleX(132);
      CopyBtn.Height := CmdEdit.Height;
      CopyBtn.Caption := CustomMessage('CopyBtn');
      CopyBtn.OnClick := @CopyOnClick;

      RunSensorCheckbox := TNewCheckBox.Create(WizardForm);
      RunSensorCheckbox.Parent := WizardForm.FinishedPage;
      RunSensorCheckbox.Left := WizardForm.FinishedLabel.Left;
      RunSensorCheckbox.Width := WizardForm.FinishedLabel.Width;
      RunSensorCheckbox.Caption := CustomMessage('RunSensorLabel');
      RunSensorCheckbox.Checked := False;
    end;

    WarnLabel.Top := Y;
    Y := Y + WarnLabel.Height + 6;
    HintLabel.Top := Y;
    Y := Y + HintLabel.Height + 8;
    CmdEdit.Top := Y;
    CopyBtn.Top := Y;
    Y := Y + CmdEdit.Height + 10;
    RunSensorCheckbox.Top := Y;
  end;
end;