[Setup]
AppName=NocBoard Server
AppVersion=2.0
AppVerName=NocBoard Server
DefaultDirName={commonpf32}\NocBoard Server
DefaultGroupName=NocBoard Server
OutputDir=..\dist
OutputBaseFilename=NocBoard-Server-Setup
SetupIconFile=..\icon.ico
UninstallDisplayIcon={app}\nocboard-server.exe
Compression=lzma2
SolidCompression=yes
PrivilegesRequired=admin
WizardStyle=modern

[Files]
Source: "..\dist\nocboard-server.exe"; DestDir: "{app}"; Flags: ignoreversion

[Run]
Filename: "{app}\nocboard-server.exe"; Parameters: "install --port {code:GetPort} --pass {code:GetPass} --lang {code:GetSelectedLang}"; Flags: runhidden waituntilterminated

[UninstallRun]
Filename: "{app}\nocboard-server.exe"; Parameters: "uninstall"; Flags: runhidden waituntilterminated; RunOnceId: "UninstServer"

[Code]
var
  CfgPage: TInputQueryWizardPage;
  LangPage: TInputOptionWizardPage;

procedure InitializeWizard;
begin
  LangPage := CreateInputOptionPage(wpWelcome,
    'Select Language / Выберите язык',
    'Choose the default language for the web interface:',
    'Выберите язык веб-интерфейса по умолчанию:',
    True, False);
  LangPage.Add('English');
  LangPage.Add('Русский');
  LangPage.SelectedValueIndex := 0;

  CfgPage := CreateInputQueryPage(wpSelectDir,
    'Настройка NocBoard Server',
    'Укажите порт и пароль администратора',
    'Порт веб-интерфейса (по умолчанию 9100) и пароль (по умолчанию admin)');
  CfgPage.Add('Порт веб-интерфейса:', False);
  CfgPage.Add('Пароль администратора:', False);
  CfgPage.Values[0] := '9100';
  CfgPage.Values[1] := 'admin';
end;

function GetPort(Param: String): String; begin Result := CfgPage.Values[0]; end;
function GetPass(Param: String): String; begin Result := CfgPage.Values[1]; end;
function GetSelectedLang(Param: String): String;
begin
  if LangPage.SelectedValueIndex = 1 then Result := 'ru' else Result := 'en';
end;
