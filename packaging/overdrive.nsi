; OVERDRIVE Windows Installer Script (NSIS)
Name "OVERDRIVE"
OutFile "dist/OVERDRIVE-Setup-x86_64.exe"
InstallDir "$PROGRAMFILES64\OVERDRIVE"
Section "Install"
  SetOutPath "$INSTDIR"
  File /r "build\windows\*.*"
  CreateShortcut "$DESKTOP\OVERDRIVE.lnk" "$INSTDIR\OVERDRIVE.exe"
SectionEnd
