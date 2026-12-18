#define Version "0.1.10"
[Setup]
AppId=org.pathgrab.desktop
AppName=PathGrab
AppVersion={#Version}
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
Compression=lzma2/fast
SolidCompression=yes
UninstallDisplayIcon={app}\PathGrab.exe
UsePreviousLanguage=yes

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "korean"; MessagesFile: "compiler:Languages\Korean.isl"

[Files]
Source: "..\build\win\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\PathGrab"; Filename: "{app}\PathGrab.exe"

[Run]
Filename: "{app}\PathGrab.exe"; Description: "{cm:LaunchProgram,PathGrab}"; Flags: nowait postinstall skipifsilent
