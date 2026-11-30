; Instalador do Arson para Windows (NSIS). Instala só para o usuário atual (não pede senha de
; administrador), cria atalhos e desinstalador. O jogo se atualiza sozinho depois de instalado.
; uso: makensis -DORIGEM=<pasta com Arson.exe> -DSAIDA=<arquivo.exe> -DVERSAO=<v> instalador.nsi
Unicode true
!include "MUI2.nsh"
!include "LogicLib.nsh"
!include "FileFunc.nsh"

Name "Arson"
OutFile "${SAIDA}"
InstallDir "$LOCALAPPDATA\Programs\Arson"
InstallDirRegKey HKCU "Software\Arson" "Pasta"
RequestExecutionLevel user
SetCompressor /SOLID lzma

!define MUI_ICON "${ORIGEM}\arson.ico"
!define MUI_UNICON "${ORIGEM}\arson.ico"
!define MUI_FINISHPAGE_RUN "$INSTDIR\Arson.exe"
!define MUI_FINISHPAGE_RUN_TEXT "Jogar agora"

!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "PortugueseBR"

!define CHAVE "Software\Microsoft\Windows\CurrentVersion\Uninstall\Arson"

; atualização automática (/S /ABRIR): espera o jogo fechar, instala e abre de novo
Function .onInit
  ${GetParameters} $0
  ClearErrors
  ${GetOptions} $0 "/ABRIR" $1
  ${IfNot} ${Errors}
    Sleep 4000
  ${EndIf}
FunctionEnd

Function .onInstSuccess
  ${GetParameters} $0
  ClearErrors
  ${GetOptions} $0 "/ABRIR" $1
  ${IfNot} ${Errors}
    Exec '"$INSTDIR\Arson.exe"'
  ${EndIf}
FunctionEnd

Section
  SetOutPath "$INSTDIR"
  File "${ORIGEM}\Arson.exe"
  File "${ORIGEM}\Arson.pck"
  File "${ORIGEM}\*.dll"
  File "${ORIGEM}\arson.ico"
  WriteUninstaller "$INSTDIR\Desinstalar.exe"
  CreateShortcut "$DESKTOP\Arson.lnk" "$INSTDIR\Arson.exe" "" "$INSTDIR\arson.ico"
  CreateDirectory "$SMPROGRAMS\Arson"
  CreateShortcut "$SMPROGRAMS\Arson\Arson.lnk" "$INSTDIR\Arson.exe" "" "$INSTDIR\arson.ico"
  CreateShortcut "$SMPROGRAMS\Arson\Desinstalar Arson.lnk" "$INSTDIR\Desinstalar.exe"
  WriteRegStr HKCU "Software\Arson" "Pasta" "$INSTDIR"
  WriteRegStr HKCU "${CHAVE}" "DisplayName" "Arson"
  WriteRegStr HKCU "${CHAVE}" "DisplayVersion" "${VERSAO}"
  WriteRegStr HKCU "${CHAVE}" "DisplayIcon" "$INSTDIR\arson.ico"
  WriteRegStr HKCU "${CHAVE}" "Publisher" "GuigaToledo"
  WriteRegStr HKCU "${CHAVE}" "UninstallString" '"$INSTDIR\Desinstalar.exe"'
  WriteRegDWORD HKCU "${CHAVE}" "NoModify" 1
  WriteRegDWORD HKCU "${CHAVE}" "NoRepair" 1
SectionEnd

; Os personagens salvos ficam em %APPDATA%\Godot e não são apagados.
Section "Uninstall"
  Delete "$INSTDIR\Arson.exe"
  Delete "$INSTDIR\Arson.pck"
  Delete "$INSTDIR\*.dll"
  Delete "$INSTDIR\arson.ico"
  Delete "$INSTDIR\Desinstalar.exe"
  RMDir "$INSTDIR"
  Delete "$DESKTOP\Arson.lnk"
  Delete "$SMPROGRAMS\Arson\Arson.lnk"
  Delete "$SMPROGRAMS\Arson\Desinstalar Arson.lnk"
  RMDir "$SMPROGRAMS\Arson"
  DeleteRegKey HKCU "${CHAVE}"
  DeleteRegKey HKCU "Software\Arson"
SectionEnd
