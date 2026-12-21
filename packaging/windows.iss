#define Version "1.0.2"
[Setup]
AppId=org.pathgrab.desktop
AppName=PathGrab
AppVersion={#Version}
VersionInfoVersion={#Version}.0
AppPublisher=PathGrab contributors
AppPublisherURL=https://github.com/tigu77/PathGrab
DefaultDirName={localappdata}\Programs\PathGrab
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
DisableProgramGroupPage=yes
DisableDirPage=yes
WizardStyle=modern
SetupIconFile=..\windows\PathGrab.ico
OutputDir=..\dist
OutputBaseFilename=PathGrab-{#Version}-Windows-x64-Setup
Compression=lzma2/ultra64
SolidCompression=yes
UninstallDisplayIcon={app}\PathGrab.exe
LanguageDetectionMethod=uilanguage
ShowLanguageDialog=no
UsePreviousLanguage=no

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "korean"; MessagesFile: "compiler:Languages\Korean.isl"

[Files]
Source: "..\build\win\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\PathGrab"; Filename: "{app}\PathGrab.exe"

[Run]
Filename: "{app}\PathGrab.exe"; Description: "{cm:LaunchProgram,PathGrab}"; Flags: nowait postinstall skipifsilent

Filename: "{app}\PathGrab.exe"; Flags: nowait; Check: IsPathGrabUpdate

[Code]
function IsPathGrabUpdate: Boolean;
begin
  Result := WizardSilent and (ExpandConstant('{param:PATHGRABUPDATE|0}') = '1');
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  Command: String;
  Key: String;
begin
  if CurUninstallStep = usUninstall then begin
    Key := 'Software\Microsoft\Windows\CurrentVersion\Run';
    if RegQueryStringValue(HKCU, Key, 'PathGrab', Command) and
       (CompareText(Command, '"' + ExpandConstant('{app}\PathGrab.exe') + '"') = 0) then begin
      RegDeleteValue(HKCU, Key, 'PathGrab');
      RegDeleteValue(HKCU, 'Software\PathGrab', 'LoginInitialized');
    end;
  end;
end;
