; Compile with ISCC.exe /DPayloadDir=<clean Windows bundle directory> /O<output directory>.
#ifndef PayloadDir
  #error Specify PayloadDir with /D
#endif

#define AppName "LocalSend Chat Inbox"
#define AppVersion "1.1.0"
#define AppExe "localsend_app.exe"

[Setup]
AppId=LocalSendChatInbox.Windows
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher=LocalSend Chat Inbox contributors
AppPublisherURL=https://github.com/zahi852/localsend-chat-inbox
AppUpdatesURL=https://github.com/zahi852/localsend-chat-inbox/releases
DefaultDirName={localappdata}\Programs\LocalSend Chat Inbox
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
MinVersion=10.0
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputBaseFilename=LocalSend-Chat-Inbox-{#AppVersion}-windows-x64-setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; Flags: unchecked

[Files]
Source: "{#PayloadDir}\{#AppExe}"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#PayloadDir}\*.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#PayloadDir}\data\*"; DestDir: "{app}\data"; Flags: ignoreversion recursesubdirs
Source: "{#PayloadDir}\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#PayloadDir}\settings.json"; DestDir: "{app}"; Flags: onlyifdoesntexist uninsneveruninstall

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExe}"; WorkingDir: "{app}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExe}"; WorkingDir: "{app}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent
