; Inno Setup script for the StashOfExile2 Windows installer.
;
; Built by package.ps1 (next to this file), locally or in the release
; workflow. It passes:
;   /DAppVersion=0.1.0      the version from app/pubspec.yaml
;   /DSourceDir=<path>      the Flutter Release build folder
;   /DOutputDir=<path>      where the setup .exe is written

#ifndef AppVersion
  #error AppVersion is not defined. Run package.ps1 instead of ISCC directly.
#endif
#ifndef SourceDir
  #error SourceDir is not defined. Run package.ps1 instead of ISCC directly.
#endif
#ifndef OutputDir
  #define OutputDir "."
#endif

#define AppName "StashOfExile2"
#define AppExe "stashofexile2.exe"
#define RepoRoot "..\..\.."

[Setup]
; The AppId identifies the app to Windows for upgrades and uninstalls.
; Never change it, or new versions install beside the old ones.
AppId={{0C2C55AF-DDFE-46F7-BCA5-AA07F9F43B1F}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher=StashOfExile2 contributors
AppPublisherURL=https://github.com/pseudo-cop/StashOfExile2
AppSupportURL=https://github.com/pseudo-cop/StashOfExile2/issues
AppUpdatesURL=https://github.com/pseudo-cop/StashOfExile2/releases
; A per-user install: no administrator rights needed.
PrivilegesRequired=lowest
DefaultDirName={localappdata}\Programs\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
LicenseFile={#RepoRoot}\LICENSE
SetupIconFile={#RepoRoot}\app\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#AppExe}
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
; The app lives in the tray, so an upgrade or uninstall asks to close it.
CloseApplications=yes
RestartApplications=no
OutputDir={#OutputDir}
OutputBaseFilename={#AppName}-{#AppVersion}-setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Excludes: "*.pdb,*.msix"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#RepoRoot}\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#RepoRoot}\THIRD_PARTY_NOTICES.txt"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{group}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{group}\{cm:UninstallProgram,{#AppName}}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Run]
; Runs after silent installs too, so an update from the app (/SILENT)
; starts the new version.
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall

; Logs and the trade data cache in %LOCALAPPDATA%\StashOfExile2Dart are
; kept on uninstall, like settings.
