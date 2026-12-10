; StartPage Manager installer 1.0.1 - Inno Setup 6 Unicode
; Ulozte vedle index.html a adresare assets.
[Setup]
AppId=ElfovoSkladiste.StartPageManager
AppName=StartPage Manager
AppVersion=1.0.0
DefaultDirName={src}\StartPageManager
DisableDirPage=no
DisableWelcomePage=no
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
Uninstallable=yes
OutputDir={#SourcePath}\Output
OutputBaseFilename=StartPageManager-1.0.1-Setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
[Languages]
Name: "czech"; MessagesFile: "compiler:Languages\Czech.isl"
[Messages]
WelcomeLabel1=Vítejte v instalaci programu StartPage Manager.
WelcomeLabel2=Tento program slouží k vytvoření vlastní úvodní stránky internetového prohlížeče s vlastním nastavením.
SelectDirLabel3=Zadejte složku, kam má být rozcestník instalován, nebo vytvořte složku novou.
[Files]
Source: "index.html"; DestDir: "{app}"; Flags: ignoreversion
Source: "assets\*"; DestDir: "{app}\assets"; Flags: ignoreversion recursesubdirs createallsubdirs
[Code]
var
  NewPath, NewName, UrlEdit: TNewEdit;
  BrowserPage: TWizardPage;
  BrowserList: TNewCheckListBox;
  BrowserExe, BrowserSettings: array of String;
  OpenCheck: TNewCheckBox;

function UrlCreateFromPath(pszPath: String; pszUrl: String; var pcchUrl: LongWord; dwFlags: LongWord): LongInt;
  external 'UrlCreateFromPathW@shlwapi.dll stdcall';

function LocalURL: String;
var N: LongWord; B: String;
begin
  N := 32768; SetLength(B, N);
  if UrlCreateFromPath(AddBackslash(WizardDirValue) + 'index.html', B, N, 0) = 0 then begin
    SetLength(B, N); Result := B;
  end else Result := AddBackslash(WizardDirValue) + 'index.html';
end;

procedure BrowseParent(Sender: TObject);
var P: String;
begin
  P := NewPath.Text;
  if BrowseForFolder('Vyberte cestu pro novou složku', P, True) then NewPath.Text := P;
end;

procedure UseNewFolder(Sender: TObject);
var N: String;
begin
  N := Trim(NewName.Text);
  if (N = '') or (N = '.') or (N = '..') or (Pos('\', N) > 0) or (Pos('/', N) > 0) or (Pos(':', N) > 0) or (Pos('*', N) > 0) or (Pos('?', N) > 0) or (Pos('"', N) > 0) or (Pos('<', N) > 0) or (Pos('>', N) > 0) or (Pos('|', N) > 0) then begin
    MsgBox('Zadejte platný název složky.', mbError, MB_OK); exit;
  end;
  if not DirExists(NewPath.Text) then begin
    MsgBox('Vyberte existující nadřazenou složku.', mbError, MB_OK); exit;
  end;
  WizardForm.DirEdit.Text := AddBackslash(NewPath.Text) + N;
end;

procedure AddBrowser(Name, Exe, Settings: String);
var I: Integer;
begin
  if not FileExists(Exe) then exit;
  for I := 0 to GetArrayLength(BrowserExe)-1 do
    if CompareText(BrowserExe[I], Exe) = 0 then exit;
  I := GetArrayLength(BrowserExe);
  SetArrayLength(BrowserExe, I+1); SetArrayLength(BrowserSettings, I+1);
  BrowserExe[I] := Exe; BrowserSettings[I] := Settings;
  BrowserList.AddCheckBox(Name, '', 0, False, True, False, False, nil);
end;

procedure Detect(Name, RelativePath, Settings: String);
begin
  AddBrowser(Name, ExpandConstant('{localappdata}\') + RelativePath, Settings);
  AddBrowser(Name, ExpandConstant('{commonpf32}\') + RelativePath, Settings);
  if IsWin64 then AddBrowser(Name, ExpandConstant('{commonpf64}\') + RelativePath, Settings);
end;


procedure DetectAppPath(Name, ExeName, Settings: String; Root: Integer);
var P: String;
begin
  if RegQueryStringValue(Root, 'Software\Microsoft\Windows\CurrentVersion\App Paths\' + ExeName, '', P) then begin
    P := RemoveQuotes(Trim(P));
    AddBrowser(Name, P, Settings);
  end;
end;

procedure DetectRegistered(Root: Integer);
var Keys: TArrayOfString; I, Q: Integer; K, P, N, U: String;
begin
  if not RegGetSubkeyNames(Root, 'Software\Clients\StartMenuInternet', Keys) then exit;
  for I := 0 to GetArrayLength(Keys)-1 do begin
    K := 'Software\Clients\StartMenuInternet\' + Keys[I];
    if not RegQueryStringValue(Root, K + '\shell\open\command', '', P) then continue;
    N := Keys[I];
    RegQueryStringValue(Root, K, '', N);
    P := Trim(P);
    if P = '' then continue;
    if P[1] = '"' then begin
      Delete(P, 1, 1); Q := Pos('"', P);
      if Q > 0 then P := Copy(P, 1, Q-1);
    end else begin
      Q := Pos('.exe', Lowercase(P));
      if Q > 0 then P := Copy(P, 1, Q+3);
    end;
    U := '';
    if Pos('opera', Lowercase(N + ' ' + Keys[I])) > 0 then U := 'opera://settings/onStartup'
    else if Pos('chrome', Lowercase(N + ' ' + Keys[I])) > 0 then U := 'chrome://settings/onStartup'
    else if Pos('edge', Lowercase(N + ' ' + Keys[I])) > 0 then U := 'edge://settings/startHomeNTP'
    else if Pos('firefox', Lowercase(N + ' ' + Keys[I])) > 0 then U := 'about:preferences#home'
    else if Pos('brave', Lowercase(N + ' ' + Keys[I])) > 0 then U := 'brave://settings/onStartup'
    else if Pos('vivaldi', Lowercase(N + ' ' + Keys[I])) > 0 then U := 'vivaldi://settings/general/';
    if U <> '' then AddBrowser(N, P, U);
  end;
end;

procedure BrowseBrowser(Sender: TObject);
var P, N, U: String;
begin
  P := '';
  if not GetOpenFileName('Vyberte spustitelný soubor prohlížeče', P, '', 'Program (*.exe)|*.exe', 'exe') then exit;
  N := Lowercase(ExtractFileName(P)); U := '';
  if (N = 'opera.exe') or (N = 'launcher.exe') then begin
    if (N = 'launcher.exe') and (Pos('opera', Lowercase(P)) = 0) then begin
      MsgBox('Pro Operu vyberte opera.exe nebo launcher.exe ze složky Opery.', mbInformation, MB_OK); exit;
    end;
    N := 'Opera'; U := 'opera://settings/onStartup';
  end else if N = 'chrome.exe' then begin N := 'Google Chrome'; U := 'chrome://settings/onStartup'; end
  else if N = 'msedge.exe' then begin N := 'Microsoft Edge'; U := 'edge://settings/startHomeNTP'; end
  else if N = 'firefox.exe' then begin N := 'Mozilla Firefox'; U := 'about:preferences#home'; end
  else if N = 'brave.exe' then begin N := 'Brave'; U := 'brave://settings/onStartup'; end
  else if N = 'vivaldi.exe' then begin N := 'Vivaldi'; U := 'vivaldi://settings/general/'; end;
  if U = '' then begin
    MsgBox('Tento prohlížeč nastavte ručně pomocí zobrazené adresy.', mbInformation, MB_OK); exit;
  end;
  AddBrowser(N, P, U);
end;

procedure OpenSettings(Sender: TObject);
var I, Err: Integer; Any: Boolean;
begin
  Any := False;
  for I := 0 to BrowserList.Items.Count-1 do
    if BrowserList.Checked[I] then begin
      Any := True;
      if not Exec(BrowserExe[I], BrowserSettings[I], '', SW_SHOWNORMAL, ewNoWait, Err) then
        MsgBox('Nastavení prohlížeče se nepodařilo otevřít. Otevřete jej ručně.', mbInformation, MB_OK);
    end;

end;

procedure InitializeWizard;
var L: TNewStaticText; B: TNewButton;
begin
  L := TNewStaticText.Create(WizardForm); L.Parent := WizardForm.SelectDirPage;
  L.Left := 0; L.Top := ScaleY(125); L.Width := WizardForm.SelectDirPage.Width; L.AutoSize := False; L.WordWrap := True; L.Height := ScaleY(35);
  L.Caption := 'Vyberte cestu, kde má být vytvořena nová složka a zadejte její název.';
  NewPath := TNewEdit.Create(WizardForm); NewPath.Parent := WizardForm.SelectDirPage;
  NewPath.Left := 0; NewPath.Top := ScaleY(165); NewPath.Width := ScaleX(300); NewPath.Text := ExpandConstant('{src}');
  B := TNewButton.Create(WizardForm); B.Parent := WizardForm.SelectDirPage; B.Left := ScaleX(310); B.Top := NewPath.Top; B.Width := ScaleX(90); B.Caption := 'Procházet...'; B.OnClick := @BrowseParent;
  NewName := TNewEdit.Create(WizardForm); NewName.Parent := WizardForm.SelectDirPage; NewName.Left := 0; NewName.Top := ScaleY(195); NewName.Width := ScaleX(300); NewName.Text := 'StartPageManager';
  B := TNewButton.Create(WizardForm); B.Parent := WizardForm.SelectDirPage; B.Left := ScaleX(310); B.Top := NewName.Top; B.Width := ScaleX(90); B.Caption := 'Použít'; B.OnClick := @UseNewFolder;
  BrowserPage := CreateCustomPage(wpSelectDir, 'Nastavení úvodní stránky', 'Vyberte prohlížeče před instalací.');
  L := TNewStaticText.Create(WizardForm); L.Parent := BrowserPage.Surface; L.Left := 0; L.Top := 0; L.Width := BrowserPage.SurfaceWidth; L.AutoSize := False; L.WordWrap := True; L.Height := ScaleY(38);
  L.Caption := 'Označte prohlížeče. Po instalaci se otevře jejich nastavení. Zkopírujte adresu (Ctrl+C) a vložte ji jako stránku při spuštění.';
  UrlEdit := TNewEdit.Create(WizardForm); UrlEdit.Parent := BrowserPage.Surface; UrlEdit.Left := 0; UrlEdit.Top := ScaleY(42); UrlEdit.Width := BrowserPage.SurfaceWidth; UrlEdit.ReadOnly := True;
  BrowserList := TNewCheckListBox.Create(WizardForm); BrowserList.Parent := BrowserPage.Surface; BrowserList.Left := 0; BrowserList.Top := ScaleY(72); BrowserList.Width := BrowserPage.SurfaceWidth; BrowserList.Height := ScaleY(105);
  Detect('Google Chrome', 'Google\Chrome\Application\chrome.exe', 'chrome://settings/onStartup');
  Detect('Microsoft Edge', 'Microsoft\Edge\Application\msedge.exe', 'edge://settings/startHomeNTP');
  Detect('Mozilla Firefox', 'Mozilla Firefox\firefox.exe', 'about:preferences#home');
  Detect('Brave', 'BraveSoftware\Brave-Browser\Application\brave.exe', 'brave://settings/onStartup');
  Detect('Vivaldi', 'Vivaldi\Application\vivaldi.exe', 'vivaldi://settings/general/');
  Detect('Opera', 'Programs\Opera\launcher.exe', 'opera://settings/onStartup');
  Detect('Opera', 'Opera\launcher.exe', 'opera://settings/onStartup');
  Detect('Opera GX', 'Programs\Opera GX\launcher.exe', 'opera://settings/onStartup');
  Detect('Opera GX', 'Opera GX\launcher.exe', 'opera://settings/onStartup');
  Detect('Opera', 'Programs\Opera\opera.exe', 'opera://settings/onStartup');
  Detect('Opera', 'Opera\opera.exe', 'opera://settings/onStartup');
  Detect('Opera GX', 'Programs\Opera GX\opera.exe', 'opera://settings/onStartup');
  Detect('Opera GX', 'Opera GX\opera.exe', 'opera://settings/onStartup');
  DetectRegistered(HKCU);
  DetectRegistered(HKLM32);
  if IsWin64 then DetectRegistered(HKLM64);
  DetectAppPath('Opera', 'opera.exe', 'opera://settings/onStartup', HKCU);
  DetectAppPath('Opera', 'opera.exe', 'opera://settings/onStartup', HKLM32);
  if IsWin64 then DetectAppPath('Opera', 'opera.exe', 'opera://settings/onStartup', HKLM64);
  B := TNewButton.Create(WizardForm); B.Parent := BrowserPage.Surface; B.Left := 0; B.Top := ScaleY(181); B.Width := ScaleX(220); B.Caption := 'Vybrat prohlížeč ručně...'; B.OnClick := @BrowseBrowser;
  OpenCheck := TNewCheckBox.Create(WizardForm); OpenCheck.Parent := BrowserPage.Surface; OpenCheck.Left := 0; OpenCheck.Top := ScaleY(215); OpenCheck.Width := BrowserPage.SurfaceWidth; OpenCheck.Caption := 'Po dokončení otevřít StartPage Manager'; OpenCheck.Checked := True;
end;

procedure CurPageChanged(CurPageID: Integer);
begin
  if CurPageID = BrowserPage.ID then begin
    UrlEdit.Text := LocalURL;
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
var Err: Integer;
begin
  if (CurStep = ssDone) and not WizardSilent then begin
    OpenSettings(nil);
    if OpenCheck.Checked then
      ShellExec('open', ExpandConstant('{app}\index.html'), '', '', SW_SHOWNORMAL, ewNoWait, Err);
  end;
end;
