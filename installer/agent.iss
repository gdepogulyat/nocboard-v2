[Setup]
AppName=NocBoard Agent
AppVersion=2.0
DefaultDirName={autopf}\NocBoard Agent
DefaultGroupName=NocBoard Agent
OutputDir=..\dist
OutputBaseFilename=NocBoard-Agent-Setup
SetupIconFile=..\icon.ico
UninstallDisplayIcon={app}\nocboard-agent.exe
Compression=lzma2
SolidCompression=yes
PrivilegesRequired=admin
WizardStyle=modern

[Files]
Source: "..\dist\nocboard-agent.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\setup_lhm.ps1"; DestDir: "{app}"; Flags: ignoreversion

[Run]
Filename: "{app}\nocboard-agent.exe"; Parameters: "install --server ""{code:GetSrvIP}"" --port {code:GetPort}"; Flags: runhidden waituntilterminated

[UninstallRun]
Filename: "{app}\nocboard-agent.exe"; Parameters: "uninstall"; Flags: runhidden waituntilterminated; RunOnceId: "UninstAgent"

[Code]
var
  CfgPage: TInputQueryWizardPage;
  CmdEdit: TNewEdit;

procedure InitializeWizard;
begin
  CfgPage := CreateInputQueryPage(wpSelectDir,
    'Настройка NocBoard Agent',
    'Укажите адрес сервера мониторинга и порт агента',
    'В локальной сети можно указать IP или имя хоста сервера. Для работы через интернет — внешний IP или домен.');
  CfgPage.Add('IP-адрес или имя хоста NocBoard Server:', False);
  CfgPage.Add('Порт агента (по умолчанию 9105):', False);
  CfgPage.Values[0] := '';
  CfgPage.Values[1] := '9105';
end;

function GetSrvIP(Param: String): String; begin Result := CfgPage.Values[0]; end;
function GetPort(Param: String): String; begin Result := CfgPage.Values[1]; end;

procedure CurPageChanged(CurPageID: Integer);
begin
  if CurPageID = wpFinished then
  begin
    WizardForm.FinishedLabel.Caption :=
      'NocBoard Agent установлен и запущен как служба.' + #13#10 + #13#10 +
      'Чтобы включить датчики температуры CPU, скопируйте команду ниже и выполните в PowerShell от Администратора:';
    if CmdEdit = nil then
    begin
      CmdEdit := TNewEdit.Create(WizardForm);
      CmdEdit.Parent := WizardForm.FinishedPage;
      CmdEdit.Left := WizardForm.FinishedLabel.Left;
      CmdEdit.Top := WizardForm.FinishedLabel.Top + 75;
      CmdEdit.Width := WizardForm.FinishedLabel.Width;
      CmdEdit.ReadOnly := True;
    end;
    CmdEdit.Text := 'powershell -ExecutionPolicy Bypass -File "' + ExpandConstant('{app}\setup_lhm.ps1') + '"';
  end;
end;