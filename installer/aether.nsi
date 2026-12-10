; Installateur Windows d'AETHER — Les Mondes suspendus (NSIS 3, compilé par la CI sous Linux).
; makensis -DVERSION=1.0.42 installer/aether.nsi  ->  build/windows/AETHER_Setup.exe

Unicode true
ManifestDPIAware true
SetCompressor /SOLID lzma

!ifndef VERSION
  !define VERSION "1.0.0"
!endif
!define APPNAME "AETHER"
!define FULLNAME "AETHER — Les Mondes suspendus"
!define UNINSTKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\AETHER"

Name "${FULLNAME}"
OutFile "../build/windows/AETHER_Setup.exe"
InstallDir "$PROGRAMFILES64\AETHER"
InstallDirRegKey HKLM "Software\AETHER" "InstallDir"
RequestExecutionLevel admin
BrandingText "${FULLNAME}"

VIProductVersion "${VERSION}.0"
VIAddVersionKey /LANG=1036 "ProductName" "${FULLNAME}"
VIAddVersionKey /LANG=1036 "FileDescription" "Installation de ${FULLNAME}"
VIAddVersionKey /LANG=1036 "FileVersion" "${VERSION}"
VIAddVersionKey /LANG=1036 "ProductVersion" "${VERSION}"
VIAddVersionKey /LANG=1036 "LegalCopyright" "AETHER"

!include "MUI2.nsh"
!include "nsDialogs.nsh"
!include "LogicLib.nsh"
!include "x64.nsh"

; ---------------------------------------------------------------- Apparence

!define MUI_ICON "aether.ico"
!define MUI_UNICON "aether.ico"
!define MUI_HEADERIMAGE
!define MUI_HEADERIMAGE_RIGHT
!define MUI_HEADERIMAGE_BITMAP "header.bmp"
!define MUI_HEADERIMAGE_UNBITMAP "header.bmp"
!define MUI_WELCOMEFINISHPAGE_BITMAP "welcome.bmp"
!define MUI_UNWELCOMEFINISHPAGE_BITMAP "welcome.bmp"
!define MUI_ABORTWARNING
!define MUI_COMPONENTSPAGE_NODESC

!define MUI_WELCOMEPAGE_TITLE "Bienvenue dans AETHER"
!define MUI_WELCOMEPAGE_TEXT "« Lorsque le monde s'est effondré, le ciel est devenu notre dernier refuge. »$\r$\n$\r$\nCet assistant va installer ${FULLNAME} sur ton ordinateur.$\r$\n$\r$\nLe jeu se joue avec un casque de réalité virtuelle (Quest 3 relié au PC, SteamVR…) ou au clavier et à la souris.$\r$\n$\r$\nClique sur Suivant pour découvrir les cinq mondes."

!define MUI_FINISHPAGE_TITLE "AETHER est prêt"
!define MUI_FINISHPAGE_TEXT "L'installation est terminée.$\r$\n$\r$\nTu n'es pas le dernier survivant. Tu es le premier à te réveiller."
!define MUI_FINISHPAGE_RUN "$INSTDIR\AETHER.exe"
!define MUI_FINISHPAGE_RUN_TEXT "Lancer AETHER maintenant"

!insertmacro MUI_PAGE_WELCOME
Page custom GalleryShow GalleryLeave
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH

!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES

!insertmacro MUI_LANGUAGE "French"

; ---------------------------------------------------------------- Musique et écran de démarrage

Function .onInit
  ${If} ${RunningX64}
    SetRegView 64
  ${EndIf}
  SetShellVarContext all
  InitPluginsDir
  File /oname=$PLUGINSDIR\splash.bmp "splash.bmp"
  File /oname=$PLUGINSDIR\music.wav "../assets/audio/music_0.wav"
  File /oname=$PLUGINSDIR\shot1.bmp "shots/1.bmp"
  File /oname=$PLUGINSDIR\shot2.bmp "shots/2.bmp"
  File /oname=$PLUGINSDIR\shot3.bmp "shots/3.bmp"
  File /oname=$PLUGINSDIR\shot4.bmp "shots/4.bmp"
  File /oname=$PLUGINSDIR\shot5.bmp "shots/5.bmp"
  File /oname=$PLUGINSDIR\shot6.bmp "shots/6.bmp"
  File /oname=$PLUGINSDIR\shot7.bmp "shots/7.bmp"
  File /oname=$PLUGINSDIR\shot8.bmp "shots/8.bmp"
  advsplash::show 1800 500 400 -1 "$PLUGINSDIR\splash"
  Pop $0
  ; Musique du menu titre, en boucle pendant toute l'installation
  ; (SND_ASYNC | SND_LOOP | SND_FILENAME)
  System::Call 'winmm::PlaySoundW(w "$PLUGINSDIR\music.wav", p 0, i 0x20009)'
FunctionEnd

Function .onGUIEnd
  System::Call 'winmm::PlaySoundW(p 0, p 0, i 0)'
FunctionEnd

; ---------------------------------------------------------------- Galerie des mondes

Var GalDialog
Var GalImage
Var GalHandle
Var GalCaption
Var GalIndex

Function GalleryShow
  !insertmacro MUI_HEADER_TEXT "Les cinq mondes" "Un aperçu de ce qui t'attend. Les images défilent toutes seules."
  nsDialogs::Create 1018
  Pop $GalDialog
  ${If} $GalDialog == error
    Abort
  ${EndIf}
  ${NSD_CreateBitmap} 36u 0 228u 118u ""
  Pop $GalImage
  ${NSD_CreateLabel} 0 122u 100% 14u ""
  Pop $GalCaption
  ${NSD_AddStyle} $GalCaption ${SS_CENTER}
  StrCpy $GalHandle ""
  StrCpy $GalIndex 0
  Call GalleryNext
  ${NSD_CreateTimer} GalleryNext 2800
  nsDialogs::Show
  ${If} $GalHandle != ""
    ${NSD_FreeImage} $GalHandle
    StrCpy $GalHandle ""
  ${EndIf}
FunctionEnd

Function GalleryLeave
  ${NSD_KillTimer} GalleryNext
FunctionEnd

Function GalleryNext
  ${If} $GalHandle != ""
    ${NSD_FreeImage} $GalHandle
  ${EndIf}
  IntOp $GalIndex $GalIndex + 1
  ${If} $GalIndex > 8
    StrCpy $GalIndex 1
  ${EndIf}
  ${NSD_SetStretchedImage} $GalImage "$PLUGINSDIR\shot$GalIndex.bmp" $GalHandle
  ${If} $GalIndex == 1
    ${NSD_SetText} $GalCaption "Monde 1 — Les Jardins célestes : le sanctuaire où tout commence"
  ${ElseIf} $GalIndex == 2
    ${NSD_SetText} $GalCaption "Monde 1 — Îles suspendues au-dessus d'une mer de nuages"
  ${ElseIf} $GalIndex == 3
    ${NSD_SetText} $GalCaption "Monde 2 — La Cité silencieuse, gardée par les machines"
  ${ElseIf} $GalIndex == 4
    ${NSD_SetText} $GalCaption "Monde 3 — Les Profondeurs de cristal : marcher sur les murs"
  ${ElseIf} $GalIndex == 5
    ${NSD_SetText} $GalCaption "Monde 4 — Le Désert inversé : la route passe au plafond"
  ${ElseIf} $GalIndex == 6
    ${NSD_SetText} $GalCaption "Monde 4 — Un ciel de dunes et un soleil d'ambre"
  ${ElseIf} $GalIndex == 7
    ${NSD_SetText} $GalCaption "Monde 5 — L'arène des trois gardiens"
  ${Else}
    ${NSD_SetText} $GalCaption "Monde 5 — Le Cœur de l'Aether et ses trois fins"
  ${EndIf}
FunctionEnd

; ---------------------------------------------------------------- Installation

Section "AETHER (le jeu)" SecGame
  SectionIn RO
  SetOutPath "$INSTDIR"
  File "../build/windows/AETHER.exe"
  File "aether.ico"
  WriteUninstaller "$INSTDIR\Desinstaller.exe"

  CreateDirectory "$SMPROGRAMS\AETHER"
  CreateShortcut "$SMPROGRAMS\AETHER\AETHER.lnk" "$INSTDIR\AETHER.exe" "" "$INSTDIR\aether.ico" 0
  CreateShortcut "$SMPROGRAMS\AETHER\Désinstaller AETHER.lnk" "$INSTDIR\Desinstaller.exe"

  WriteRegStr HKLM "Software\AETHER" "InstallDir" "$INSTDIR"
  WriteRegStr HKLM "${UNINSTKEY}" "DisplayName" "${FULLNAME}"
  WriteRegStr HKLM "${UNINSTKEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKLM "${UNINSTKEY}" "Publisher" "AETHER"
  WriteRegStr HKLM "${UNINSTKEY}" "DisplayIcon" "$INSTDIR\aether.ico"
  WriteRegStr HKLM "${UNINSTKEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKLM "${UNINSTKEY}" "UninstallString" '"$INSTDIR\Desinstaller.exe"'
  WriteRegDWORD HKLM "${UNINSTKEY}" "NoModify" 1
  WriteRegDWORD HKLM "${UNINSTKEY}" "NoRepair" 1
  WriteRegDWORD HKLM "${UNINSTKEY}" "EstimatedSize" 130000
SectionEnd

Section "Raccourci sur le bureau" SecDesktop
  CreateShortcut "$DESKTOP\AETHER.lnk" "$INSTDIR\AETHER.exe" "" "$INSTDIR\aether.ico" 0
SectionEnd

; ---------------------------------------------------------------- Désinstallation

Function un.onInit
  ${If} ${RunningX64}
    SetRegView 64
  ${EndIf}
  SetShellVarContext all
FunctionEnd

Section "Uninstall"
  Delete "$INSTDIR\AETHER.exe"
  Delete "$INSTDIR\aether.ico"
  Delete "$INSTDIR\Desinstaller.exe"
  RMDir "$INSTDIR"
  Delete "$DESKTOP\AETHER.lnk"
  Delete "$SMPROGRAMS\AETHER\AETHER.lnk"
  Delete "$SMPROGRAMS\AETHER\Désinstaller AETHER.lnk"
  RMDir "$SMPROGRAMS\AETHER"
  DeleteRegKey HKLM "${UNINSTKEY}"
  DeleteRegKey HKLM "Software\AETHER"
SectionEnd
