Unicode true
!include MUI2.nsh
!include LogicLib.nsh
Name "Furry in Casa"
OutFile "${OUT}"
InstallDir "$LOCALAPPDATA\Programs\FurryInCasa"
RequestExecutionLevel user
SetCompressor /SOLID lzma
!define MUI_ICON "${ICON}"
!define MUI_UNICON "${ICON}"
!define KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\FurryInCasa"
!define MUI_FINISHPAGE_RUN "$INSTDIR\furry-in-casa.exe"
!define MUI_FINISHPAGE_RUN_TEXT "$(TextRun)"
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
; la prima è quella usata quando Windows non è in nessuna delle due
!insertmacro MUI_LANGUAGE "English"
!insertmacro MUI_LANGUAGE "Italian"
LangString TextRun ${LANG_ENGLISH} "Play now"
LangString TextRun ${LANG_ITALIAN} "Gioca subito"
LangString TextOpen ${LANG_ENGLISH} "Furry in Casa is open. Close it and continue?"
LangString TextOpen ${LANG_ITALIAN} "Il gioco è aperto. Lo chiudo e continuo?"
LangString TextStuck ${LANG_ENGLISH} "Furry in Casa is still open and nothing was changed. Restart your PC and try again."
LangString TextStuck ${LANG_ITALIAN} "Il gioco è ancora aperto e non è stato cambiato niente. Riavvia il PC e riprova."

; Windows non lascia scrivere su un programma in esecuzione. $0 = 1 se è aperto.
!macro IsOpen
  StrCpy $0 0
  ${If} ${FileExists} "$INSTDIR\furry-in-casa.exe"
    ClearErrors
    FileOpen $1 "$INSTDIR\furry-in-casa.exe" a
    ${If} ${Errors}
      StrCpy $0 1
    ${Else}
      FileClose $1
    ${EndIf}
  ${EndIf}
!macroend

!macro CloseIt
  !insertmacro IsOpen
  ${If} $0 = 1
    MessageBox MB_OKCANCEL|MB_ICONQUESTION "$(TextOpen)" /SD IDOK IDOK +2
    Abort
    nsExec::Exec `taskkill /F /IM furry-in-casa.exe`
    Pop $1
    ${For} $2 1 20
      Sleep 250
      !insertmacro IsOpen
      ${If} $0 = 0
        ${ExitFor}
      ${EndIf}
    ${Next}
    ${If} $0 = 1
      MessageBox MB_ICONSTOP "$(TextStuck)" /SD IDOK
      Abort
    ${EndIf}
  ${EndIf}
!macroend

Section
  !insertmacro CloseIt
  SetOutPath "$INSTDIR"
  File /r "${SRC}/*.*"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  CreateShortcut "$SMPROGRAMS\Furry in Casa.lnk" "$INSTDIR\furry-in-casa.exe"
  CreateShortcut "$DESKTOP\Furry in Casa.lnk" "$INSTDIR\furry-in-casa.exe"
  WriteRegStr HKCU "${KEY}" "DisplayName" "Furry in Casa"
  WriteRegStr HKCU "${KEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "${KEY}" "DisplayIcon" "$INSTDIR\furry-in-casa.exe"
  WriteRegStr HKCU "${KEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  WriteRegDWORD HKCU "${KEY}" "NoModify" 1
  WriteRegDWORD HKCU "${KEY}" "NoRepair" 1
SectionEnd

; I progressi restano in AppData, per chi lo reinstalla.
Section Uninstall
  !insertmacro CloseIt
  ${If} ${FileExists} "$INSTDIR\furry-in-casa.exe"
    RMDir /r "$INSTDIR\locales"
    RMDir /r "$INSTDIR\resources"
    Delete "$INSTDIR\*.*"
    RMDir "$INSTDIR"
  ${EndIf}
  Delete "$SMPROGRAMS\Furry in Casa.lnk"
  Delete "$DESKTOP\Furry in Casa.lnk"
  DeleteRegKey HKCU "${KEY}"
SectionEnd
