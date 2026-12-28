; The installer for Windows: KampungMalaysia-Setup.exe. Made on Linux by .github/workflows/build.yml:
;   makensis -DEXE="$PWD/Kampung Malaysia.exe" -DOUT="$PWD/KampungMalaysia-Setup.exe" -DVERSION=0.1.0.93 tools/windows/setup.nsi
; (whole paths: makensis works from the folder of this script)
;
; It asks for no administrator rights and puts the game into the player's own folder (%LOCALAPPDATA%\Programs), as
; programs without such rights do. The player may write there, so the game's own update button (updater.gd) goes on
; working in an installed copy. Saved kampungs live somewhere else (%APPDATA%\Godot\app_userdata\Kampung Malaysia);
; neither installing again nor uninstalling touches them.
Unicode true
ManifestDPIAware true
RequestExecutionLevel user
SetCompressor /SOLID bzip2   ; (lzma saves 8 MB more, but takes over a minute of every build)

!include MUI2.nsh
!include x64.nsh
!include WinVer.nsh
!include FileFunc.nsh

!define GAME "Kampung Malaysia"
!define PROGRAM "Kampung Malaysia.exe"
!define LIST "Software\Microsoft\Windows\CurrentVersion\Uninstall\KampungMalaysia"

Name "${GAME}"
OutFile "${OUT}"
InstallDir "$LOCALAPPDATA\Programs\Kampung Malaysia"
BrandingText "${GAME}"
VIProductVersion "${VERSION}"
VIAddVersionKey ProductName "${GAME}"
VIAddVersionKey CompanyName "${GAME}"
VIAddVersionKey FileDescription "${GAME} Setup"
VIAddVersionKey FileVersion "${VERSION}"
VIAddVersionKey ProductVersion "${VERSION}"
VIAddVersionKey LegalCopyright "Copyright © 2026 Kampung Malaysia"

!define MUI_ICON "kampung.ico"
!define MUI_UNICON "kampung.ico"
!define MUI_WELCOMEFINISHPAGE_BITMAP side.bmp   ; (both cut from the app icon, game/icons/icon-1024.png: tools/make_store_art.py)
!define MUI_ABORTWARNING
!define MUI_WELCOMEPAGE_TITLE "$(HELLO)"
!define MUI_WELCOMEPAGE_TEXT "$(HELLO_TEXT)"
!define MUI_FINISHPAGE_RUN "$INSTDIR\${PROGRAM}"
!define MUI_FINISHPAGE_SHOWREADME ""
!define MUI_FINISHPAGE_SHOWREADME_TEXT "$(ON_DESKTOP)"
!define MUI_FINISHPAGE_SHOWREADME_FUNCTION DesktopLink
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!define MUI_UNCONFIRMPAGE_TEXT_TOP "$(KEEPS)"
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES

; The first is used when Windows speaks another language.
!insertmacro MUI_LANGUAGE "English"
!insertmacro MUI_LANGUAGE "SimpChinese"
!insertmacro MUI_LANGUAGE "Malay"

LangString HELLO ${LANG_ENGLISH} "Kampung Malaysia"
LangString HELLO ${LANG_SIMPCHINESE} "甘榜马来西亚"
LangString HELLO ${LANG_MALAY} "Kampung Malaysia"
LangString HELLO_TEXT ${LANG_ENGLISH} "The game is put on this computer for you alone; no administrator is needed.$\r$\n$\r$\nIf the game is already here, it is replaced by this version and your kampungs stay as they are."
LangString HELLO_TEXT ${LANG_SIMPCHINESE} "游戏会安装在你自己的用户文件夹里，不需要管理员权限。$\r$\n$\r$\n如果已经装过，会换成这个版本，你的甘榜都会保留。"
LangString HELLO_TEXT ${LANG_MALAY} "Permainan dipasang untuk anda sahaja; pentadbir tidak diperlukan.$\r$\n$\r$\nJika permainan sudah ada, ia diganti dengan versi ini dan kampung anda kekal seperti biasa."
LangString ON_DESKTOP ${LANG_ENGLISH} "Put a shortcut on the desktop"
LangString ON_DESKTOP ${LANG_SIMPCHINESE} "在桌面放一个快捷方式"
LangString ON_DESKTOP ${LANG_MALAY} "Letak pintasan di desktop"
LangString RUNNING ${LANG_ENGLISH} "Kampung Malaysia is open. Please close the game, then choose Retry."
LangString RUNNING ${LANG_SIMPCHINESE} "游戏还开着。请先关掉游戏，再点「重试」。"
LangString RUNNING ${LANG_MALAY} "Kampung Malaysia sedang dibuka. Sila tutup permainan, kemudian pilih Cuba semula."
LangString TOO_OLD ${LANG_ENGLISH} "Kampung Malaysia needs 64-bit Windows 10 or newer. It can also be played in the browser."
LangString TOO_OLD ${LANG_SIMPCHINESE} "游戏需要 64 位的 Windows 10 或更新的版本。也可以在浏览器里玩。"
LangString TOO_OLD ${LANG_MALAY} "Kampung Malaysia memerlukan Windows 10 64-bit atau lebih baharu. Ia juga boleh dimainkan dalam pelayar."
LangString KEEPS ${LANG_ENGLISH} "The game will be removed from this computer. Your saved kampungs are kept: if you install the game again, they are there."
LangString KEEPS ${LANG_SIMPCHINESE} "游戏会从这台电脑移除。你存下的甘榜会保留：以后再安装，它们还在。"
LangString KEEPS ${LANG_MALAY} "Permainan akan dibuang daripada komputer ini. Kampung yang disimpan kekal: jika anda memasang semula, semuanya masih ada."

Function .onInit
  ${IfNot} ${RunningX64}
  ${OrIfNot} ${AtLeastWin10}
    MessageBox MB_OK|MB_ICONSTOP "$(TOO_OLD)" /SD IDOK
    Abort
  ${EndIf}
  SetShellVarContext current
FunctionEnd

Function un.onInit
  SetShellVarContext current
FunctionEnd

; A program that is running cannot be written to: ask for it to be closed instead of failing half way.
!macro WaitClosed UN
Function ${UN}WaitClosed
  again:
  IfFileExists "$INSTDIR\${PROGRAM}" 0 done
  ClearErrors
  FileOpen $0 "$INSTDIR\${PROGRAM}" a
  IfErrors busy
  FileClose $0
  Goto done
  busy:
  MessageBox MB_RETRYCANCEL|MB_ICONEXCLAMATION "$(RUNNING)" /SD IDCANCEL IDRETRY again
  SetErrorLevel 2
  Quit
  done:
FunctionEnd
!macroend
!insertmacro WaitClosed ""
!insertmacro WaitClosed "un."

Function DesktopLink
  CreateShortcut "$DESKTOP\${GAME}.lnk" "$INSTDIR\${PROGRAM}"
FunctionEnd

Section
  Call WaitClosed
  SetOutPath "$INSTDIR"
  File "/oname=${PROGRAM}" "${EXE}"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  CreateShortcut "$SMPROGRAMS\${GAME}.lnk" "$INSTDIR\${PROGRAM}"
  ; Windows' own list of installed programs. No version in it: the game brings itself up to date later on.
  WriteRegStr HKCU "${LIST}" DisplayName "${GAME}"
  WriteRegStr HKCU "${LIST}" DisplayIcon "$INSTDIR\${PROGRAM}"
  WriteRegStr HKCU "${LIST}" Publisher "${GAME}"
  WriteRegStr HKCU "${LIST}" InstallLocation "$INSTDIR"
  WriteRegStr HKCU "${LIST}" UninstallString '"$INSTDIR\Uninstall.exe"'
  WriteRegStr HKCU "${LIST}" QuietUninstallString '"$INSTDIR\Uninstall.exe" /S'
  WriteRegDWORD HKCU "${LIST}" NoModify 1
  WriteRegDWORD HKCU "${LIST}" NoRepair 1
  ${GetSize} "$INSTDIR" "/S=0K /G=0" $0 $1 $2
  IntFmt $0 "0x%08X" $0
  WriteRegDWORD HKCU "${LIST}" EstimatedSize "$0"
SectionEnd

; Only what was put here, by this installer or by the game's own updater (its old and half-fetched programs), goes.
Section Uninstall
  Call un.WaitClosed
  Delete "$INSTDIR\${PROGRAM}"
  Delete "$INSTDIR\${PROGRAM}.new"
  Delete "$INSTDIR\${PROGRAM}.next"
  Delete "$INSTDIR\${PROGRAM}.was"
  Delete "$INSTDIR\${GAME} (old*).exe"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"
  Delete "$SMPROGRAMS\${GAME}.lnk"
  Delete "$DESKTOP\${GAME}.lnk"
  DeleteRegKey HKCU "${LIST}"
SectionEnd
