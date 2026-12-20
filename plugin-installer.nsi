; =============================================================================
;  SPF Framework - Plugin Installer Template (NSIS)
; =============================================================================
;
;  PURPOSE
;    This script builds a per-user Windows installer (EXE) for a plugin that
;    runs on the SPF Framework (https://github.com/TrackAndTruckDevs/SPF-Framework).
;
;    SPF Framework is a mod framework for American Truck Simulator and
;    Euro Truck Simulator 2. It lives inside the game's plugin folder:
;
;        [Game Root]\bin\win_x64\plugins\
;            spf-framework.dll      <- the framework itself
;            spfAssets\             <- framework assets / localization
;            spfPlugins\            <- plugins live HERE
;                <YourPlugin>\      <- this installer copies its content here
;
;  HOW A DEVELOPER USES THIS TEMPLATE
;    1. Copy this file next to your "dist" folder.
;    2. Put your plugin into "dist\" as a SINGLE folder named after your plugin,
;       e.g.  dist\MyPlugin\MyPlugin.dll   +   dist\MyPlugin\data\...
;       (The framework treats each folder inside spfPlugins as one plugin.)
;    3. Fill in ONLY the "DEVELOPER CONFIGURATION" block below
;       (name, version, publisher, URL, description, min framework version)
;       and optionally translate the plugin description (see the
;       IDS_PLUGIN_DESC language strings a little further down).
;    4. Optionally replace icon.ico / the header bitmaps with your own.
;    5. Compile with NSIS:  makensis plugin-installer.nsi
;       The resulting setup EXE appears in "Output\".
;
;  END USER FLOW
;    Run setup -> choose language -> read plugin description ->
;    framework detection (registry first, then disk scan) ->
;    pick which installed game(s) to install into -> confirm paths -> install.
;
;    If no game with SPF Framework is found, the installer explains that the
;    framework must be installed first and offers a link to the releases page.
;
;  All comments are in English so this template can be shared with developers.
;  Everything a developer normally needs to change lives in the
;  "DEVELOPER CONFIGURATION" section at the top.
;
; =============================================================================

; =============================================================================
;  DEVELOPER CONFIGURATION  --  EDIT THIS BLOCK ONLY
; =============================================================================
;
;  PLUGIN_NAME        = folder name inside "dist\" AND the registry sub-key.
;                       Must match the folder you placed in dist\.
;  PLUGIN_VERSION     = your plugin version (e.g. "1.0.0"). Used for the
;                       downgrade warning and the uninstall entry.
;  PLUGIN_PUBLISHER   = your name / team / company.
;  PLUGIN_URL         = your project home page (used in Programs & Features).
;  PLUGIN_MIN_FW      = minimum SPF Framework version required by this plugin
;                       (e.g. "1.2.0"). Set to "0.0.0" to skip the check.
;                       The check reads the version resource of the installed
;                       spf-framework.dll, so it also works for portable
;                       (manually copied) framework installs.
; -----------------------------------------------------------------------------
!define PLUGIN_NAME        "ExamplePlugin"
!define PLUGIN_VERSION     "1.0.0"
!define PLUGIN_PUBLISHER   "TrackAndTruckDevs"
!define PLUGIN_URL         "https://github.com/TrackAndTruckDevs"
!define PLUGIN_MIN_FW      "0.0.0"
;  PLUGIN_DESCRIPTION     = short description shown under the Welcome text.
;                          Keep it to 1-2 sentences.
!define PLUGIN_DESCRIPTION "Example plugin for the SPF Framework."

; -----------------------------------------------------------------------------
;  Optional: icons / images. Point these to files next to this script.
;  A missing file is an error at compile time; delete the !define to disable.
; -----------------------------------------------------------------------------
!define MUI_ICON "icon.ico"
!define MUI_UNICON "icon.ico"
!define MUI_HEADERIMAGE
!define MUI_HEADERIMAGE_BITMAP "150×57.bmp"
!define MUI_HEADERIMAGE_UNBITMAP "150×57.bmp"
!define MUI_WELCOMEFINISHPAGE_BITMAP "164×164.bmp"
!define MUI_UNWELCOMEFINISHPAGE_BITMAP "164×164.bmp"
!define MUI_WELCOMEFINISHPAGE_BITMAP_NOSTRETCH
!define MUI_UNWELCOMEFINISHPAGE_BITMAP_NOSTRETCH
!define MUI_WELCOMEPAGE_TITLE_3LINES
!define MUI_FINISHPAGE_TITLE_3LINES
!define MUI_WELCOMEPAGE_TEXT "$(IDS_WELCOME_TEXT)$\r$\n$\r$\n${PLUGIN_DESCRIPTION}"

; =============================================================================
;  END OF DEVELOPER CONFIGURATION
;  You should not need to change anything below this line.
; =============================================================================

; -----------------------------------------------------------------------------
;  Fixed identifiers
; -----------------------------------------------------------------------------
;  Registry key that the SPF Framework installer itself maintains per user.
!define FRAMEWORK_REG_KEY "Software\SPF_Framework"
;  Registry key for THIS plugin's own install data. Kept inside the framework
;  key so all SPF-related data stays together, but isolated under "Plugins\".
!define PLUGIN_REG_KEY "${FRAMEWORK_REG_KEY}\Plugins\${PLUGIN_NAME}"
;  Standard "Apps & Features" uninstall entry key for this plugin.
!define UNINSTALL_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\${PLUGIN_NAME}"

;  Steam AppIDs used to locate the games during the disk scan.
!define STEAM_APPID_ATS  "270880"
!define STEAM_APPID_ETS2 "227300"

;  The relative location of the framework DLL inside a game directory.
!define FW_REL_PATH "bin\win_x64\plugins\spf-framework.dll"

;  The relative location of this plugin's folder inside a game directory.
!define PLUGIN_REL_PATH "bin\win_x64\plugins\spfPlugins\${PLUGIN_NAME}"

; -----------------------------------------------------------------------------
;  Compiler settings
; -----------------------------------------------------------------------------
Unicode true
SetCompressor /SOLID lzma
RequestExecutionLevel user

Name "${PLUGIN_NAME} ${PLUGIN_VERSION}"
OutFile "Output\${PLUGIN_NAME}-setup.exe"

;  Version resource (file properties) of the produced setup EXE.
VIProductVersion "${PLUGIN_VERSION}.0"
VIAddVersionKey "FileVersion" "${PLUGIN_VERSION}.0"
VIAddVersionKey "ProductName" "${PLUGIN_NAME}"
VIAddVersionKey "FileDescription" "${PLUGIN_NAME} ${PLUGIN_VERSION} Setup"
VIAddVersionKey "ProductVersion" "${PLUGIN_VERSION}"
VIAddVersionKey "LegalCopyright" "Copyright (C) 2026 ${PLUGIN_PUBLISHER}"
VIAddVersionKey "OriginalFilename" "${PLUGIN_NAME}-setup.exe"

;  This installer does not install to its own fixed directory - it copies files
;  into the game folders - but NSIS requires a valid InstallDir.
InstallDir "$LOCALAPPDATA\Programs\${PLUGIN_NAME}"
ShowInstDetails show
ShowUnInstDetails show

; -----------------------------------------------------------------------------
;  Includes
; -----------------------------------------------------------------------------
!include "MUI2.nsh"
!include "WinMessages.nsh"
!include "FileFunc.nsh"
!include "WordFunc.nsh"
!insertmacro VersionCompare
!include "nsDialogs.nsh"
!include "LogicLib.nsh"
!include "Sections.nsh"

; -----------------------------------------------------------------------------
;  Global variables
; -----------------------------------------------------------------------------
;  Game root paths where a framework was detected ("" = not found).
Var FrameworkATS           ; full game root path for ATS
Var FrameworkETS2          ; full game root path for ETS2
Var FrameworkDllATS        ; full path to the found spf-framework.dll for ATS
Var FrameworkDllETS2       ; full path to the found spf-framework.dll for ETS2
;  Game root paths editable on the path-confirmation page.
Var ATSPath
Var ETS2Path
;  Dialog handles on the path-confirmation page.
Var ATSPathEdit
Var ETS2PathEdit
;  Plugin folders recorded at install time, read back by the uninstaller.
Var UnPluginDirATS
Var UnPluginDirETS2
Var FrameworkMissing            ; 1 = SPF Framework not found -> missing-framework page

; -----------------------------------------------------------------------------
;  Modern UI 2 setup
; -----------------------------------------------------------------------------
!define MUI_ABORTWARNING

;  Language selection dialog: shown every launch, choice remembered per user
;  (shared with the framework installer via the same registry key).
!define MUI_LANGDLL_REGISTRY_ROOT HKCU
!define MUI_LANGDLL_REGISTRY_KEY "${FRAMEWORK_REG_KEY}"
!define MUI_LANGDLL_REGISTRY_VALUENAME "Language"
!define MUI_LANGDLL_WINDOWTITLE "$(IDS_LANG_TITLE)"
!define MUI_LANGDLL_INFO "$(IDS_LANG_INFO)"
!define MUI_LANGDLL_ALLLANGUAGES
!define MUI_LANGDLL_ALWAYSSHOW

;  Page order:
;    Welcome (plugin description) -> Components (pick games) ->
;    Confirm paths (per game) -> Install -> Finish.
!insertmacro MUI_PAGE_WELCOME
; Shown only when DetectFramework found nothing (its creator skips the page
; with Abort when the framework is present)
Page custom FrameworkMissingPage FrameworkMissingLeave
!insertmacro MUI_PAGE_COMPONENTS
Page custom PageConfirmPaths PageConfirmPathsLeave
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH

;  Uninstaller pages: confirmation -> uninstall.
UninstPage custom un.ConfirmPage
!insertmacro MUI_UNPAGE_INSTFILES

; -----------------------------------------------------------------------------
;  Languages (matching the framework installer set)
; -----------------------------------------------------------------------------
!insertmacro MUI_LANGUAGE "English"
!insertmacro MUI_LANGUAGE "Ukrainian"
!insertmacro MUI_LANGUAGE "German"
!insertmacro MUI_LANGUAGE "French"
!insertmacro MUI_LANGUAGE "Spanish"
!insertmacro MUI_LANGUAGE "Polish"
!insertmacro MUI_LANGUAGE "Russian"
!insertmacro MUI_LANGUAGE "PortugueseBR"
!insertmacro MUI_LANGUAGE "Portuguese"
!insertmacro MUI_LANGUAGE "Italian"
!insertmacro MUI_LANGUAGE "Dutch"
!insertmacro MUI_LANGUAGE "Turkish"
!insertmacro MUI_LANGUAGE "Czech"
!insertmacro MUI_LANGUAGE "Hungarian"
!insertmacro MUI_LANGUAGE "SimpChinese"
!insertmacro MUI_LANGUAGE "Japanese"
!insertmacro MUI_LANGUAGE "Korean"
!insertmacro MUI_LANGUAGE "Norwegian"
!insertmacro MUI_LANGUAGE "Danish"
!insertmacro MUI_LANGUAGE "Finnish"

;  Language selection dialog must be stored first for solid compression.
!insertmacro MUI_RESERVEFILE_LANGDLL

; =============================================================================
;  Localized strings
;  NOTE FOR DEVELOPERS: the plugin description (IDS_WELCOME_TEXT) is shown on
;  the Welcome page. Translate it for the languages you care about; languages
;  you leave empty simply fall back to the English text.
; =============================================================================

; --- Language dialog ---
LangString IDS_LANG_TITLE ${LANG_ENGLISH} "Select Language"
LangString IDS_LANG_TITLE ${LANG_UKRAINIAN} "Вибір мови"
LangString IDS_LANG_TITLE ${LANG_GERMAN} "Sprache auswählen"
LangString IDS_LANG_TITLE ${LANG_FRENCH} "Choisir la langue"
LangString IDS_LANG_TITLE ${LANG_SPANISH} "Seleccionar idioma"
LangString IDS_LANG_TITLE ${LANG_POLISH} "Wybierz język"
LangString IDS_LANG_TITLE ${LANG_RUSSIAN} "Выберите язык"
LangString IDS_LANG_TITLE ${LANG_PORTUGUESEBR} "Selecionar idioma"
LangString IDS_LANG_TITLE ${LANG_PORTUGUESE} "Selecionar idioma"
LangString IDS_LANG_TITLE ${LANG_ITALIAN} "Seleziona lingua"
LangString IDS_LANG_TITLE ${LANG_DUTCH} "Taal selecteren"
LangString IDS_LANG_TITLE ${LANG_TURKISH} "Dil seçin"
LangString IDS_LANG_TITLE ${LANG_CZECH} "Vyberte jazyk"
LangString IDS_LANG_TITLE ${LANG_HUNGARIAN} "Nyelv kiválasztása"
LangString IDS_LANG_TITLE ${LANG_SIMPCHINESE} "选择语言"
LangString IDS_LANG_TITLE ${LANG_JAPANESE} "言語を選択"
LangString IDS_LANG_TITLE ${LANG_KOREAN} "언어 선택"
LangString IDS_LANG_TITLE ${LANG_NORWEGIAN} "Velg språk"
LangString IDS_LANG_TITLE ${LANG_DANISH} "Vælg sprog"
LangString IDS_LANG_TITLE ${LANG_FINNISH} "Valitse kieli"

LangString IDS_LANG_INFO ${LANG_ENGLISH} "Please select a language."
LangString IDS_LANG_INFO ${LANG_UKRAINIAN} "Будь ласка, виберіть мову."
LangString IDS_LANG_INFO ${LANG_GERMAN} "Bitte wählen Sie eine Sprache aus."
LangString IDS_LANG_INFO ${LANG_FRENCH} "Veuillez sélectionner une langue."
LangString IDS_LANG_INFO ${LANG_SPANISH} "Seleccione un idioma."
LangString IDS_LANG_INFO ${LANG_POLISH} "Wybierz język."
LangString IDS_LANG_INFO ${LANG_RUSSIAN} "Пожалуйста, выберите язык."
LangString IDS_LANG_INFO ${LANG_PORTUGUESEBR} "Selecione um idioma."
LangString IDS_LANG_INFO ${LANG_PORTUGUESE} "Selecione um idioma."
LangString IDS_LANG_INFO ${LANG_ITALIAN} "Seleziona una lingua."
LangString IDS_LANG_INFO ${LANG_DUTCH} "Selecteer een taal."
LangString IDS_LANG_INFO ${LANG_TURKISH} "Lütfen bir dil seçin."
LangString IDS_LANG_INFO ${LANG_CZECH} "Vyberte prosím jazyk."
LangString IDS_LANG_INFO ${LANG_HUNGARIAN} "Válasszon nyelvet."
LangString IDS_LANG_INFO ${LANG_SIMPCHINESE} "请选择语言。"
LangString IDS_LANG_INFO ${LANG_JAPANESE} "言語を選択してください。"
LangString IDS_LANG_INFO ${LANG_KOREAN} "언어를 선택하세요."
LangString IDS_LANG_INFO ${LANG_NORWEGIAN} "Velg et språk."
LangString IDS_LANG_INFO ${LANG_DANISH} "Vælg et sprog."
LangString IDS_LANG_INFO ${LANG_FINNISH} "Valitse kieli."

; --- Welcome page: plugin description (translate as you wish) ---
LangString IDS_WELCOME_TEXT ${LANG_ENGLISH} "${PLUGIN_NAME} ${PLUGIN_VERSION} will be installed as an SPF Framework plugin for American Truck Simulator and Euro Truck Simulator 2."
LangString IDS_WELCOME_TEXT ${LANG_UKRAINIAN} "${PLUGIN_NAME} ${PLUGIN_VERSION} буде встановлено як плагін SPF Framework для American Truck Simulator і Euro Truck Simulator 2."
LangString IDS_WELCOME_TEXT ${LANG_GERMAN} "${PLUGIN_NAME} ${PLUGIN_VERSION} wird als SPF-Framework-Plugin für American Truck Simulator und Euro Truck Simulator 2 installiert."
LangString IDS_WELCOME_TEXT ${LANG_FRENCH} "${PLUGIN_NAME} ${PLUGIN_VERSION} sera installé en tant que plugin SPF Framework pour American Truck Simulator et Euro Truck Simulator 2."
LangString IDS_WELCOME_TEXT ${LANG_SPANISH} "${PLUGIN_NAME} ${PLUGIN_VERSION} se instalará como un plugin de SPF Framework para American Truck Simulator y Euro Truck Simulator 2."
LangString IDS_WELCOME_TEXT ${LANG_POLISH} "${PLUGIN_NAME} ${PLUGIN_VERSION} zostanie zainstalowany jako wtyczka SPF Framework dla American Truck Simulator i Euro Truck Simulator 2."
LangString IDS_WELCOME_TEXT ${LANG_RUSSIAN} "${PLUGIN_NAME} ${PLUGIN_VERSION} будет установлен как плагин SPF Framework для American Truck Simulator и Euro Truck Simulator 2."
LangString IDS_WELCOME_TEXT ${LANG_PORTUGUESEBR} "${PLUGIN_NAME} ${PLUGIN_VERSION} será instalado como um plugin SPF Framework para American Truck Simulator e Euro Truck Simulator 2."
LangString IDS_WELCOME_TEXT ${LANG_PORTUGUESE} "${PLUGIN_NAME} ${PLUGIN_VERSION} será instalado como um plugin SPF Framework para American Truck Simulator e Euro Truck Simulator 2."
LangString IDS_WELCOME_TEXT ${LANG_ITALIAN} "${PLUGIN_NAME} ${PLUGIN_VERSION} verrà installato come plugin SPF Framework per American Truck Simulator e Euro Truck Simulator 2."
LangString IDS_WELCOME_TEXT ${LANG_DUTCH} "${PLUGIN_NAME} ${PLUGIN_VERSION} wordt geïnstalleerd als SPF Framework-plugin voor American Truck Simulator en Euro Truck Simulator 2."
LangString IDS_WELCOME_TEXT ${LANG_TURKISH} "${PLUGIN_NAME} ${PLUGIN_VERSION}, American Truck Simulator ve Euro Truck Simulator 2 için bir SPF Framework eklentisi olarak kurulacak."
LangString IDS_WELCOME_TEXT ${LANG_CZECH} "${PLUGIN_NAME} ${PLUGIN_VERSION} bude nainstalován jako plugin SPF Framework pro American Truck Simulator a Euro Truck Simulator 2."
LangString IDS_WELCOME_TEXT ${LANG_HUNGARIAN} "${PLUGIN_NAME} ${PLUGIN_VERSION} az American Truck Simulator és Euro Truck Simulator 2 játékokhoz SPF Framework pluginjeként lesz telepítve."
LangString IDS_WELCOME_TEXT ${LANG_SIMPCHINESE} "${PLUGIN_NAME} ${PLUGIN_VERSION} 将作为 SPF Framework 插件安装到 American Truck Simulator 和 Euro Truck Simulator 2。"
LangString IDS_WELCOME_TEXT ${LANG_JAPANESE} "${PLUGIN_NAME} ${PLUGIN_VERSION} は American Truck Simulator と Euro Truck Simulator 2 用の SPF Framework プラグインとしてインストールされます。"
LangString IDS_WELCOME_TEXT ${LANG_KOREAN} "${PLUGIN_NAME} ${PLUGIN_VERSION}이(가) American Truck Simulator 및 Euro Truck Simulator 2용 SPF Framework 플러그인으로 설치됩니다."
LangString IDS_WELCOME_TEXT ${LANG_NORWEGIAN} "${PLUGIN_NAME} ${PLUGIN_VERSION} vil bli installert som et SPF Framework-tillegg for American Truck Simulator og Euro Truck Simulator 2."
LangString IDS_WELCOME_TEXT ${LANG_DANISH} "${PLUGIN_NAME} ${PLUGIN_VERSION} installeres som et SPF Framework-plugin til American Truck Simulator og Euro Truck Simulator 2."
LangString IDS_WELCOME_TEXT ${LANG_FINNISH} "${PLUGIN_NAME} ${PLUGIN_VERSION} asennetaan SPF Framework -lisäosana American Truck Simulatorille ja Euro Truck Simulator 2:lle."

; --- Component selection (games where the framework is installed) ---
LangString IDS_SEC_GAMES ${LANG_ENGLISH} "Games"
LangString IDS_SEC_GAMES ${LANG_UKRAINIAN} "Ігри"
LangString IDS_SEC_GAMES ${LANG_GERMAN} "Spiele"
LangString IDS_SEC_GAMES ${LANG_FRENCH} "Jeux"
LangString IDS_SEC_GAMES ${LANG_SPANISH} "Juegos"
LangString IDS_SEC_GAMES ${LANG_POLISH} "Gry"
LangString IDS_SEC_GAMES ${LANG_RUSSIAN} "Игры"
LangString IDS_SEC_GAMES ${LANG_PORTUGUESEBR} "Jogos"
LangString IDS_SEC_GAMES ${LANG_PORTUGUESE} "Jogos"
LangString IDS_SEC_GAMES ${LANG_ITALIAN} "Giochi"
LangString IDS_SEC_GAMES ${LANG_DUTCH} "Spellen"
LangString IDS_SEC_GAMES ${LANG_TURKISH} "Oyunlar"
LangString IDS_SEC_GAMES ${LANG_CZECH} "Hry"
LangString IDS_SEC_GAMES ${LANG_HUNGARIAN} "Játékok"
LangString IDS_SEC_GAMES ${LANG_SIMPCHINESE} "游戏"
LangString IDS_SEC_GAMES ${LANG_JAPANESE} "ゲーム"
LangString IDS_SEC_GAMES ${LANG_KOREAN} "게임"
LangString IDS_SEC_GAMES ${LANG_NORWEGIAN} "Spill"
LangString IDS_SEC_GAMES ${LANG_DANISH} "Spil"
LangString IDS_SEC_GAMES ${LANG_FINNISH} "Pelit"

LangString IDS_SEC_ATS ${LANG_ENGLISH} "American Truck Simulator"
LangString IDS_SEC_ATS ${LANG_UKRAINIAN} "American Truck Simulator"
LangString IDS_SEC_ATS ${LANG_GERMAN} "American Truck Simulator"
LangString IDS_SEC_ATS ${LANG_FRENCH} "American Truck Simulator"
LangString IDS_SEC_ATS ${LANG_SPANISH} "American Truck Simulator"
LangString IDS_SEC_ATS ${LANG_POLISH} "American Truck Simulator"
LangString IDS_SEC_ATS ${LANG_RUSSIAN} "American Truck Simulator"
LangString IDS_SEC_ATS ${LANG_PORTUGUESEBR} "American Truck Simulator"
LangString IDS_SEC_ATS ${LANG_PORTUGUESE} "American Truck Simulator"
LangString IDS_SEC_ATS ${LANG_ITALIAN} "American Truck Simulator"
LangString IDS_SEC_ATS ${LANG_DUTCH} "American Truck Simulator"
LangString IDS_SEC_ATS ${LANG_TURKISH} "American Truck Simulator"
LangString IDS_SEC_ATS ${LANG_CZECH} "American Truck Simulator"
LangString IDS_SEC_ATS ${LANG_HUNGARIAN} "American Truck Simulator"
LangString IDS_SEC_ATS ${LANG_SIMPCHINESE} "American Truck Simulator"
LangString IDS_SEC_ATS ${LANG_JAPANESE} "American Truck Simulator"
LangString IDS_SEC_ATS ${LANG_KOREAN} "American Truck Simulator"
LangString IDS_SEC_ATS ${LANG_NORWEGIAN} "American Truck Simulator"
LangString IDS_SEC_ATS ${LANG_DANISH} "American Truck Simulator"
LangString IDS_SEC_ATS ${LANG_FINNISH} "American Truck Simulator"

LangString IDS_SEC_ETS2 ${LANG_ENGLISH} "Euro Truck Simulator 2"
LangString IDS_SEC_ETS2 ${LANG_UKRAINIAN} "Euro Truck Simulator 2"
LangString IDS_SEC_ETS2 ${LANG_GERMAN} "Euro Truck Simulator 2"
LangString IDS_SEC_ETS2 ${LANG_FRENCH} "Euro Truck Simulator 2"
LangString IDS_SEC_ETS2 ${LANG_SPANISH} "Euro Truck Simulator 2"
LangString IDS_SEC_ETS2 ${LANG_POLISH} "Euro Truck Simulator 2"
LangString IDS_SEC_ETS2 ${LANG_RUSSIAN} "Euro Truck Simulator 2"
LangString IDS_SEC_ETS2 ${LANG_PORTUGUESEBR} "Euro Truck Simulator 2"
LangString IDS_SEC_ETS2 ${LANG_PORTUGUESE} "Euro Truck Simulator 2"
LangString IDS_SEC_ETS2 ${LANG_ITALIAN} "Euro Truck Simulator 2"
LangString IDS_SEC_ETS2 ${LANG_DUTCH} "Euro Truck Simulator 2"
LangString IDS_SEC_ETS2 ${LANG_TURKISH} "Euro Truck Simulator 2"
LangString IDS_SEC_ETS2 ${LANG_CZECH} "Euro Truck Simulator 2"
LangString IDS_SEC_ETS2 ${LANG_HUNGARIAN} "Euro Truck Simulator 2"
LangString IDS_SEC_ETS2 ${LANG_SIMPCHINESE} "Euro Truck Simulator 2"
LangString IDS_SEC_ETS2 ${LANG_JAPANESE} "Euro Truck Simulator 2"
LangString IDS_SEC_ETS2 ${LANG_KOREAN} "Euro Truck Simulator 2"
LangString IDS_SEC_ETS2 ${LANG_NORWEGIAN} "Euro Truck Simulator 2"
LangString IDS_SEC_ETS2 ${LANG_DANISH} "Euro Truck Simulator 2"
LangString IDS_SEC_ETS2 ${LANG_FINNISH} "Euro Truck Simulator 2"

LangString IDS_SEC_SHORTCUT ${LANG_ENGLISH} "Create desktop shortcut to the plugin folder"
LangString IDS_SEC_SHORTCUT ${LANG_UKRAINIAN} "Створити ярлик на робочому столі до папки плагіна"
LangString IDS_SEC_SHORTCUT ${LANG_GERMAN} "Desktop-Verknüpfung zum Plugin-Ordner erstellen"
LangString IDS_SEC_SHORTCUT ${LANG_FRENCH} "Créer un raccourci sur le bureau vers le dossier du plugin"
LangString IDS_SEC_SHORTCUT ${LANG_SPANISH} "Crear acceso directo en el escritorio a la carpeta del plugin"
LangString IDS_SEC_SHORTCUT ${LANG_POLISH} "Utwórz skrót na pulpicie do folderu wtyczki"
LangString IDS_SEC_SHORTCUT ${LANG_RUSSIAN} "Создать ярлык на рабочем столе в папку плагина"
LangString IDS_SEC_SHORTCUT ${LANG_PORTUGUESEBR} "Criar atalho na área de trabalho para a pasta do plugin"
LangString IDS_SEC_SHORTCUT ${LANG_PORTUGUESE} "Criar atalho na área de trabalho para a pasta do plugin"
LangString IDS_SEC_SHORTCUT ${LANG_ITALIAN} "Crea scorciatoia sul desktop per la cartella del plugin"
LangString IDS_SEC_SHORTCUT ${LANG_DUTCH} "Bureaublad-snelkoppeling naar de plugin-map maken"
LangString IDS_SEC_SHORTCUT ${LANG_TURKISH} "Masaüstünde eklenti klasörüne kısayol oluştur"
LangString IDS_SEC_SHORTCUT ${LANG_CZECH} "Vytvořit zástupce na ploše pro složku pluginu"
LangString IDS_SEC_SHORTCUT ${LANG_HUNGARIAN} "Asztali parancsikon létrehozása a bővítmény mappájához"
LangString IDS_SEC_SHORTCUT ${LANG_SIMPCHINESE} "创建指向插件文件夹的桌面快捷方式"
LangString IDS_SEC_SHORTCUT ${LANG_JAPANESE} "プラグインフォルダーへのデスクトップショートカットを作成"
LangString IDS_SEC_SHORTCUT ${LANG_KOREAN} "플러그인 폴더의 바탕화면 바로가기 만들기"
LangString IDS_SEC_SHORTCUT ${LANG_NORWEGIAN} "Opprett snarvei på skrivebordet til plugin-mappen"
LangString IDS_SEC_SHORTCUT ${LANG_DANISH} "Opret skrivebordsgenvej til plugin-mappen"
LangString IDS_SEC_SHORTCUT ${LANG_FINNISH} "Luo työpöydän pikakuvake lisäosakansioon"

; --- Path confirmation page ---
LangString IDS_PATHS_TITLE ${LANG_ENGLISH} "Installation paths"
LangString IDS_PATHS_TITLE ${LANG_UKRAINIAN} "Шляхи встановлення"
LangString IDS_PATHS_TITLE ${LANG_GERMAN} "Installationspfade"
LangString IDS_PATHS_TITLE ${LANG_FRENCH} "Chemins d'installation"
LangString IDS_PATHS_TITLE ${LANG_SPANISH} "Rutas de instalación"
LangString IDS_PATHS_TITLE ${LANG_POLISH} "Ścieżki instalacji"
LangString IDS_PATHS_TITLE ${LANG_RUSSIAN} "Пути установки"
LangString IDS_PATHS_TITLE ${LANG_PORTUGUESEBR} "Caminhos de instalação"
LangString IDS_PATHS_TITLE ${LANG_PORTUGUESE} "Caminhos de instalação"
LangString IDS_PATHS_TITLE ${LANG_ITALIAN} "Percorsi di installazione"
LangString IDS_PATHS_TITLE ${LANG_DUTCH} "Installatiepaden"
LangString IDS_PATHS_TITLE ${LANG_TURKISH} "Kurulum yolları"
LangString IDS_PATHS_TITLE ${LANG_CZECH} "Cesty instalace"
LangString IDS_PATHS_TITLE ${LANG_HUNGARIAN} "Telepítési útvonalak"
LangString IDS_PATHS_TITLE ${LANG_SIMPCHINESE} "安装路径"
LangString IDS_PATHS_TITLE ${LANG_JAPANESE} "インストールパス"
LangString IDS_PATHS_TITLE ${LANG_KOREAN} "설치 경로"
LangString IDS_PATHS_TITLE ${LANG_NORWEGIAN} "Installasjonsbaner"
LangString IDS_PATHS_TITLE ${LANG_DANISH} "Installationsstier"
LangString IDS_PATHS_TITLE ${LANG_FINNISH} "Asennuspolut"

LangString IDS_PATHS_DESC ${LANG_ENGLISH} "Please confirm the game folders where the plugin will be installed. The folder must contain an installed SPF Framework."
LangString IDS_PATHS_DESC ${LANG_UKRAINIAN} "Підтвердіть папки ігор, куди буде встановлено плагін. У папці має бути встановлений SPF Framework."
LangString IDS_PATHS_DESC ${LANG_GERMAN} "Bitte bestätigen Sie die Spielforder, in die das Plugin installiert werden soll. Der Ordner muss ein installiertes SPF Framework enthalten."
LangString IDS_PATHS_DESC ${LANG_FRENCH} "Veuillez confirmer les dossiers de jeu où le plugin sera installé. Le dossier doit contenir un SPF Framework installé."
LangString IDS_PATHS_DESC ${LANG_SPANISH} "Confirme las carpetas de juego donde se instalará el plugin. La carpeta debe contener un SPF Framework instalado."
LangString IDS_PATHS_DESC ${LANG_POLISH} "Potwierdź foldery gier, do których zostanie zainstalowana wtyczka. Folder musi zawierać zainstalowany SPF Framework."
LangString IDS_PATHS_DESC ${LANG_RUSSIAN} "Подтвердите папки игр, куда будет установлен плагин. В папке должен быть установлен SPF Framework."
LangString IDS_PATHS_DESC ${LANG_PORTUGUESEBR} "Confirme as pastas de jogos onde o plugin será instalado. A pasta deve conter um SPF Framework instalado."
LangString IDS_PATHS_DESC ${LANG_PORTUGUESE} "Confirme as pastas de jogos onde o plugin será instalado. A pasta deve conter um SPF Framework instalado."
LangString IDS_PATHS_DESC ${LANG_ITALIAN} "Conferma le cartelle di gioco in cui verrà installato il plugin. La cartella deve contenere un SPF Framework installato."
LangString IDS_PATHS_DESC ${LANG_DUTCH} "Bevestig de spelmapen waarin de plugin wordt geïnstalleerd. De map moet een geïnstalleerd SPF Framework bevatten."
LangString IDS_PATHS_DESC ${LANG_TURKISH} "Eklentinin kurulacağı oyun klasörlerini onaylayın. Klasörde kurulu bir SPF Framework bulunmalıdır."
LangString IDS_PATHS_DESC ${LANG_CZECH} "Potvrďte složky her, do kterých bude plugin nainstalován. Složka musí obsahovat nainstalovaný SPF Framework."
LangString IDS_PATHS_DESC ${LANG_HUNGARIAN} "Erősítse meg a játékkönyvtárakat, ahová a bővítmény telepítésre kerül. A könyvtárnak tartalmaznia kell egy telepített SPF Framework-öt."
LangString IDS_PATHS_DESC ${LANG_SIMPCHINESE} "请确认将插件安装到的游戏文件夹。该文件夹必须包含已安装的 SPF Framework。"
LangString IDS_PATHS_DESC ${LANG_JAPANESE} "プラグインをインストールするゲームフォルダーを確認してください。フォルダーにはインストール済みの SPF Framework が必要です。"
LangString IDS_PATHS_DESC ${LANG_KOREAN} "플러그인을 설치할 게임 폴더를 확인하세요. 폴더에는 설치된 SPF Framework가 있어야 합니다."
LangString IDS_PATHS_DESC ${LANG_NORWEGIAN} "Bekreft spillmappene som pluginen skal installeres i. Mappen må inneholde et installert SPF Framework."
LangString IDS_PATHS_DESC ${LANG_DANISH} "Bekræft spilmapperne, som pluginen skal installeres i. Mappen skal indeholde et installeret SPF Framework."
LangString IDS_PATHS_DESC ${LANG_FINNISH} "Vahvista pelikansiot, joihin lisäosa asennetaan. Kansion pitää sisältää asennettu SPF Framework."

LangString IDS_ATS_PATH ${LANG_ENGLISH} "American Truck Simulator path:"
LangString IDS_ATS_PATH ${LANG_UKRAINIAN} "Шлях до American Truck Simulator:"
LangString IDS_ATS_PATH ${LANG_GERMAN} "Pfad zu American Truck Simulator:"
LangString IDS_ATS_PATH ${LANG_FRENCH} "Chemin d'American Truck Simulator :"
LangString IDS_ATS_PATH ${LANG_SPANISH} "Ruta de American Truck Simulator:"
LangString IDS_ATS_PATH ${LANG_POLISH} "Ścieżka do American Truck Simulator:"
LangString IDS_ATS_PATH ${LANG_RUSSIAN} "Путь к American Truck Simulator:"
LangString IDS_ATS_PATH ${LANG_PORTUGUESEBR} "Caminho do American Truck Simulator:"
LangString IDS_ATS_PATH ${LANG_PORTUGUESE} "Caminho do American Truck Simulator:"
LangString IDS_ATS_PATH ${LANG_ITALIAN} "Percorso di American Truck Simulator:"
LangString IDS_ATS_PATH ${LANG_DUTCH} "Pad naar American Truck Simulator:"
LangString IDS_ATS_PATH ${LANG_TURKISH} "American Truck Simulator yolu:"
LangString IDS_ATS_PATH ${LANG_CZECH} "Cesta k American Truck Simulator:"
LangString IDS_ATS_PATH ${LANG_HUNGARIAN} "American Truck Simulator útvonala:"
LangString IDS_ATS_PATH ${LANG_SIMPCHINESE} "American Truck Simulator 路径："
LangString IDS_ATS_PATH ${LANG_JAPANESE} "American Truck Simulator のパス："
LangString IDS_ATS_PATH ${LANG_KOREAN} "American Truck Simulator 경로:"
LangString IDS_ATS_PATH ${LANG_NORWEGIAN} "Sti til American Truck Simulator:"
LangString IDS_ATS_PATH ${LANG_DANISH} "Sti til American Truck Simulator:"
LangString IDS_ATS_PATH ${LANG_FINNISH} "Polku kansioon American Truck Simulator:"

LangString IDS_ETS2_PATH ${LANG_ENGLISH} "Euro Truck Simulator 2 path:"
LangString IDS_ETS2_PATH ${LANG_UKRAINIAN} "Шлях до Euro Truck Simulator 2:"
LangString IDS_ETS2_PATH ${LANG_GERMAN} "Pfad zu Euro Truck Simulator 2:"
LangString IDS_ETS2_PATH ${LANG_FRENCH} "Chemin d'Euro Truck Simulator 2 :"
LangString IDS_ETS2_PATH ${LANG_SPANISH} "Ruta de Euro Truck Simulator 2:"
LangString IDS_ETS2_PATH ${LANG_POLISH} "Ścieżka do Euro Truck Simulator 2:"
LangString IDS_ETS2_PATH ${LANG_RUSSIAN} "Путь к Euro Truck Simulator 2:"
LangString IDS_ETS2_PATH ${LANG_PORTUGUESEBR} "Caminho do Euro Truck Simulator 2:"
LangString IDS_ETS2_PATH ${LANG_PORTUGUESE} "Caminho do Euro Truck Simulator 2:"
LangString IDS_ETS2_PATH ${LANG_ITALIAN} "Percorso di Euro Truck Simulator 2:"
LangString IDS_ETS2_PATH ${LANG_DUTCH} "Pad naar Euro Truck Simulator 2:"
LangString IDS_ETS2_PATH ${LANG_TURKISH} "Euro Truck Simulator 2 yolu:"
LangString IDS_ETS2_PATH ${LANG_CZECH} "Cesta k Euro Truck Simulator 2:"
LangString IDS_ETS2_PATH ${LANG_HUNGARIAN} "Euro Truck Simulator 2 útvonala:"
LangString IDS_ETS2_PATH ${LANG_SIMPCHINESE} "Euro Truck Simulator 2 路径："
LangString IDS_ETS2_PATH ${LANG_JAPANESE} "Euro Truck Simulator 2 のパス："
LangString IDS_ETS2_PATH ${LANG_KOREAN} "Euro Truck Simulator 2 경로:"
LangString IDS_ETS2_PATH ${LANG_NORWEGIAN} "Sti til Euro Truck Simulator 2:"
LangString IDS_ETS2_PATH ${LANG_DANISH} "Sti til Euro Truck Simulator 2:"
LangString IDS_ETS2_PATH ${LANG_FINNISH} "Polku kansioon Euro Truck Simulator 2:"

LangString IDS_BROWSE ${LANG_ENGLISH} "Browse..."
LangString IDS_BROWSE ${LANG_UKRAINIAN} "Огляд..."
LangString IDS_BROWSE ${LANG_GERMAN} "Durchsuchen..."
LangString IDS_BROWSE ${LANG_FRENCH} "Parcourir..."
LangString IDS_BROWSE ${LANG_SPANISH} "Examinar..."
LangString IDS_BROWSE ${LANG_POLISH} "Przeglądaj..."
LangString IDS_BROWSE ${LANG_RUSSIAN} "Обзор..."
LangString IDS_BROWSE ${LANG_PORTUGUESEBR} "Procurar..."
LangString IDS_BROWSE ${LANG_PORTUGUESE} "Procurar..."
LangString IDS_BROWSE ${LANG_ITALIAN} "Sfoglia..."
LangString IDS_BROWSE ${LANG_DUTCH} "Bladeren..."
LangString IDS_BROWSE ${LANG_TURKISH} "Gözat..."
LangString IDS_BROWSE ${LANG_CZECH} "Procházet..."
LangString IDS_BROWSE ${LANG_HUNGARIAN} "Tallózás..."
LangString IDS_BROWSE ${LANG_SIMPCHINESE} "浏览..."
LangString IDS_BROWSE ${LANG_JAPANESE} "参照..."
LangString IDS_BROWSE ${LANG_KOREAN} "찾아보기..."
LangString IDS_BROWSE ${LANG_NORWEGIAN} "Bla gjennom..."
LangString IDS_BROWSE ${LANG_DANISH} "Gennemse..."
LangString IDS_BROWSE ${LANG_FINNISH} "Selaa..."

LangString IDS_SELECT_ATS ${LANG_ENGLISH} "Select American Truck Simulator folder"
LangString IDS_SELECT_ATS ${LANG_UKRAINIAN} "Виберіть папку American Truck Simulator"
LangString IDS_SELECT_ATS ${LANG_GERMAN} "American Truck Simulator-Ordner auswählen"
LangString IDS_SELECT_ATS ${LANG_FRENCH} "Sélectionner le dossier American Truck Simulator"
LangString IDS_SELECT_ATS ${LANG_SPANISH} "Seleccionar la carpeta de American Truck Simulator"
LangString IDS_SELECT_ATS ${LANG_POLISH} "Wybierz folder American Truck Simulator"
LangString IDS_SELECT_ATS ${LANG_RUSSIAN} "Выберите папку American Truck Simulator"
LangString IDS_SELECT_ATS ${LANG_PORTUGUESEBR} "Selecionar a pasta do American Truck Simulator"
LangString IDS_SELECT_ATS ${LANG_PORTUGUESE} "Selecionar a pasta do American Truck Simulator"
LangString IDS_SELECT_ATS ${LANG_ITALIAN} "Seleziona la cartella di American Truck Simulator"
LangString IDS_SELECT_ATS ${LANG_DUTCH} "Selecteer de map American Truck Simulator"
LangString IDS_SELECT_ATS ${LANG_TURKISH} "American Truck Simulator klasörünü seçin"
LangString IDS_SELECT_ATS ${LANG_CZECH} "Vyberte složku American Truck Simulator"
LangString IDS_SELECT_ATS ${LANG_HUNGARIAN} "Válassza ki az American Truck Simulator mappáját"
LangString IDS_SELECT_ATS ${LANG_SIMPCHINESE} "选择 American Truck Simulator 文件夹"
LangString IDS_SELECT_ATS ${LANG_JAPANESE} "American Truck Simulator フォルダーを選択"
LangString IDS_SELECT_ATS ${LANG_KOREAN} "American Truck Simulator 폴더 선택"
LangString IDS_SELECT_ATS ${LANG_NORWEGIAN} "Velg American Truck Simulator-mappe"
LangString IDS_SELECT_ATS ${LANG_DANISH} "Vælg American Truck Simulator-mappen"
LangString IDS_SELECT_ATS ${LANG_FINNISH} "Valitse American Truck Simulator -kansio"

LangString IDS_SELECT_ETS2 ${LANG_ENGLISH} "Select Euro Truck Simulator 2 folder"
LangString IDS_SELECT_ETS2 ${LANG_UKRAINIAN} "Виберіть папку Euro Truck Simulator 2"
LangString IDS_SELECT_ETS2 ${LANG_GERMAN} "Euro Truck Simulator 2-Ordner auswählen"
LangString IDS_SELECT_ETS2 ${LANG_FRENCH} "Sélectionner le dossier Euro Truck Simulator 2"
LangString IDS_SELECT_ETS2 ${LANG_SPANISH} "Seleccionar la carpeta de Euro Truck Simulator 2"
LangString IDS_SELECT_ETS2 ${LANG_POLISH} "Wybierz folder Euro Truck Simulator 2"
LangString IDS_SELECT_ETS2 ${LANG_RUSSIAN} "Выберите папку Euro Truck Simulator 2"
LangString IDS_SELECT_ETS2 ${LANG_PORTUGUESEBR} "Selecionar a pasta do Euro Truck Simulator 2"
LangString IDS_SELECT_ETS2 ${LANG_PORTUGUESE} "Selecionar a pasta do Euro Truck Simulator 2"
LangString IDS_SELECT_ETS2 ${LANG_ITALIAN} "Seleziona la cartella di Euro Truck Simulator 2"
LangString IDS_SELECT_ETS2 ${LANG_DUTCH} "Selecteer de map Euro Truck Simulator 2"
LangString IDS_SELECT_ETS2 ${LANG_TURKISH} "Euro Truck Simulator 2 klasörünü seçin"
LangString IDS_SELECT_ETS2 ${LANG_CZECH} "Vyberte složku Euro Truck Simulator 2"
LangString IDS_SELECT_ETS2 ${LANG_HUNGARIAN} "Válassza ki a Euro Truck Simulator 2 mappáját"
LangString IDS_SELECT_ETS2 ${LANG_SIMPCHINESE} "选择 Euro Truck Simulator 2 文件夹"
LangString IDS_SELECT_ETS2 ${LANG_JAPANESE} "Euro Truck Simulator 2 フォルダーを選択"
LangString IDS_SELECT_ETS2 ${LANG_KOREAN} "Euro Truck Simulator 2 폴더 선택"
LangString IDS_SELECT_ETS2 ${LANG_NORWEGIAN} "Velg Euro Truck Simulator 2-mappe"
LangString IDS_SELECT_ETS2 ${LANG_DANISH} "Vælg Euro Truck Simulator 2-mappen"
LangString IDS_SELECT_ETS2 ${LANG_FINNISH} "Valitse Euro Truck Simulator 2 -kansio"

LangString IDS_INVALID_ATS ${LANG_ENGLISH} "SPF Framework was not found in the selected folder. Please select the root folder of American Truck Simulator where SPF Framework is installed."
LangString IDS_INVALID_ATS ${LANG_UKRAINIAN} "SPF Framework не знайдено у вибраній папці. Виберіть кореневу папку American Truck Simulator, куди встановлено SPF Framework."
LangString IDS_INVALID_ATS ${LANG_GERMAN} "SPF Framework wurde im ausgewählten Ordner nicht gefunden. Bitte wählen Sie den Stammordner von American Truck Simulator, in dem SPF Framework installiert ist."
LangString IDS_INVALID_ATS ${LANG_FRENCH} "SPF Framework est introuvable dans le dossier sélectionné. Veuillez sélectionner le dossier racine d'American Truck Simulator où SPF Framework est installé."
LangString IDS_INVALID_ATS ${LANG_SPANISH} "SPF Framework no se encontró en la carpeta seleccionada. Seleccione la carpeta raíz de American Truck Simulator donde está instalado SPF Framework."
LangString IDS_INVALID_ATS ${LANG_POLISH} "Nie znaleziono SPF Framework w wybranym folderze. Wybierz folder główny American Truck Simulator, w którym zainstalowano SPF Framework."
LangString IDS_INVALID_ATS ${LANG_RUSSIAN} "SPF Framework не найден в выбранной папке. Выберите корневую папку American Truck Simulator, куда установлен SPF Framework."
LangString IDS_INVALID_ATS ${LANG_PORTUGUESEBR} "SPF Framework não foi encontrado na pasta selecionada. Selecione a pasta raiz do American Truck Simulator onde o SPF Framework está instalado."
LangString IDS_INVALID_ATS ${LANG_PORTUGUESE} "SPF Framework não foi encontrado na pasta selecionada. Selecione a pasta raiz do American Truck Simulator onde o SPF Framework está instalado."
LangString IDS_INVALID_ATS ${LANG_ITALIAN} "SPF Framework non è stato trovato nella cartella selezionata. Seleziona la cartella root di American Truck Simulator in cui è installato SPF Framework."
LangString IDS_INVALID_ATS ${LANG_DUTCH} "SPF Framework is niet gevonden in de geselecteerde map. Selecteer de hoofdmap van American Truck Simulator waarin SPF Framework is geïnstalleerd."
LangString IDS_INVALID_ATS ${LANG_TURKISH} "Seçilen klasörde SPF Framework bulunamadı. SPF Framework'un kurulu olduğu American Truck Simulator kök klasörünü seçin."
LangString IDS_INVALID_ATS ${LANG_CZECH} "SPF Framework nebyl ve vybrané složce nalezen. Vyberte kořenovou složku American Truck Simulator, kde je SPF Framework nainstalován."
LangString IDS_INVALID_ATS ${LANG_HUNGARIAN} "Az SPF Framework nem található a kiválasztott mappában. Válassza ki annak az American Truck Simulatornak a gyökérmappáját, ahová az SPF Framework telepítve van."
LangString IDS_INVALID_ATS ${LANG_SIMPCHINESE} "在所选文件夹中未找到 SPF Framework。请选择已安装 SPF Framework 的 American Truck Simulator 根文件夹。"
LangString IDS_INVALID_ATS ${LANG_JAPANESE} "選択されたフォルダーに SPF Framework が見つかりませんでした。SPF Framework がインストールされている American Truck Simulator のルートフォルダーを選択してください。"
LangString IDS_INVALID_ATS ${LANG_KOREAN} "선택한 폴더에서 SPF Framework를 찾을 수 없습니다. SPF Framework가 설치된 American Truck Simulator 루트 폴더를 선택하세요."
LangString IDS_INVALID_ATS ${LANG_NORWEGIAN} "SPF Framework ble ikke funnet i den valgte mappen. Velg rotmappen til American Truck Simulator der SPF Framework er installert."
LangString IDS_INVALID_ATS ${LANG_DANISH} "SPF Framework blev ikke fundet i den valgte mappe. Vælg American Truck Simulator-rodmappen, hvor SPF Framework er installeret."
LangString IDS_INVALID_ATS ${LANG_FINNISH} "SPF Frameworkia ei löytynyt valitusta kansioosta. Valitse American Truck Simulatorin juurikansio, johon SPF Framework on asennettu."

LangString IDS_INVALID_ETS2 ${LANG_ENGLISH} "SPF Framework was not found in the selected folder. Please select the root folder of Euro Truck Simulator 2 where SPF Framework is installed."
LangString IDS_INVALID_ETS2 ${LANG_UKRAINIAN} "SPF Framework не знайдено у вибраній папці. Виберіть кореневу папку Euro Truck Simulator 2, куди встановлено SPF Framework."
LangString IDS_INVALID_ETS2 ${LANG_GERMAN} "SPF Framework wurde im ausgewählten Ordner nicht gefunden. Bitte wählen Sie den Stammordner von Euro Truck Simulator 2, in dem SPF Framework installiert ist."
LangString IDS_INVALID_ETS2 ${LANG_FRENCH} "SPF Framework est introuvable dans le dossier sélectionné. Veuillez sélectionner le dossier racine d'Euro Truck Simulator 2 où SPF Framework est installé."
LangString IDS_INVALID_ETS2 ${LANG_SPANISH} "SPF Framework no se encontró en la carpeta seleccionada. Seleccione la carpeta raíz de Euro Truck Simulator 2 donde está instalado SPF Framework."
LangString IDS_INVALID_ETS2 ${LANG_POLISH} "Nie znaleziono SPF Framework w wybranym folderze. Wybierz folder główny Euro Truck Simulator 2, w którym zainstalowano SPF Framework."
LangString IDS_INVALID_ETS2 ${LANG_RUSSIAN} "SPF Framework не найден в выбранной папке. Выберите корневую папку Euro Truck Simulator 2, куда установлен SPF Framework."
LangString IDS_INVALID_ETS2 ${LANG_PORTUGUESEBR} "SPF Framework não foi encontrado na pasta selecionada. Selecione a pasta raiz do Euro Truck Simulator 2 onde o SPF Framework está instalado."
LangString IDS_INVALID_ETS2 ${LANG_PORTUGUESE} "SPF Framework não foi encontrado na pasta selecionada. Selecione a pasta raiz do Euro Truck Simulator 2 onde o SPF Framework está instalado."
LangString IDS_INVALID_ETS2 ${LANG_ITALIAN} "SPF Framework non è stato trovato nella cartella selezionata. Seleziona la cartella root di Euro Truck Simulator 2 in cui è installato SPF Framework."
LangString IDS_INVALID_ETS2 ${LANG_DUTCH} "SPF Framework is niet gevonden in de geselecteerde map. Selecteer de hoofdmap van Euro Truck Simulator 2 waarin SPF Framework is geïnstalleerd."
LangString IDS_INVALID_ETS2 ${LANG_TURKISH} "Seçilen klasörde SPF Framework bulunamadı. SPF Framework'un kurulu olduğu Euro Truck Simulator 2 kök klasörünü seçin."
LangString IDS_INVALID_ETS2 ${LANG_CZECH} "SPF Framework nebyl ve vybrané složce nalezen. Vyberte kořenovou složku Euro Truck Simulator 2, kde je SPF Framework nainstalován."
LangString IDS_INVALID_ETS2 ${LANG_HUNGARIAN} "Az SPF Framework nem található a kiválasztott mappában. Válassza ki annak a Euro Truck Simulator 2-nek a gyökérmappáját, ahová az SPF Framework telepítve van."
LangString IDS_INVALID_ETS2 ${LANG_SIMPCHINESE} "在所选文件夹中未找到 SPF Framework。请选择已安装 SPF Framework 的 Euro Truck Simulator 2 根文件夹。"
LangString IDS_INVALID_ETS2 ${LANG_JAPANESE} "選択されたフォルダーに SPF Framework が見つかりませんでした。SPF Framework がインストールされている Euro Truck Simulator 2 のルートフォルダーを選択してください。"
LangString IDS_INVALID_ETS2 ${LANG_KOREAN} "선택한 폴더에서 SPF Framework를 찾을 수 없습니다. SPF Framework가 설치된 Euro Truck Simulator 2 루트 폴더를 선택하세요."
LangString IDS_INVALID_ETS2 ${LANG_NORWEGIAN} "SPF Framework ble ikke funnet i den valgte mappen. Velg rotmappen til Euro Truck Simulator 2 der SPF Framework er installert."
LangString IDS_INVALID_ETS2 ${LANG_DANISH} "SPF Framework blev ikke fundet i den valgte mappe. Vælg Euro Truck Simulator 2-rodmappen, hvor SPF Framework er installeret."
LangString IDS_INVALID_ETS2 ${LANG_FINNISH} "SPF Frameworkia ei löytynyt valitusta kansioosta. Valitse Euro Truck Simulator 2:n juurikansio, johon SPF Framework on asennettu."

; --- SPF Framework not found: explain that the framework must be installed
;     first; choosing "Yes" opens the download page, then the installer closes. ---
LangString IDS_NO_FRAMEWORK ${LANG_ENGLISH} "To use this plugin you need to install SPF Framework first.$\r$\n$\r$\nDownload and install SPF Framework, then run this installer again.$\r$\n$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nOpen the download page now?"
LangString IDS_NO_FRAMEWORK ${LANG_UKRAINIAN} "Для роботи цього плагіна спочатку потрібно встановити SPF Framework.$\r$\n$\r$\nСкачайте та встановіть SPF Framework, після чого запустіть цей інсталятор ще раз.$\r$\n$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nВідкрити сторінку завантаження зараз?"
LangString IDS_NO_FRAMEWORK ${LANG_GERMAN} "Um dieses Plugin zu nutzen, müssen Sie zuerst SPF Framework installieren.$\r$\n$\r$\nLaden Sie SPF Framework herunter und installieren Sie es, führen Sie diesen Installer dann erneut aus.$\r$\n$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nDownload-Seite jetzt öffnen?"
LangString IDS_NO_FRAMEWORK ${LANG_FRENCH} "Pour utiliser ce plugin, vous devez d'abord installer SPF Framework.$\r$\n$\r$\nTéléchargez et installez SPF Framework, puis relancez cet installateur.$\r$\n$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nOuvrir la page de téléchargement maintenant ?"
LangString IDS_NO_FRAMEWORK ${LANG_SPANISH} "Para usar este plugin primero debe instalar SPF Framework.$\r$\n$\r$\nDescargue e instale SPF Framework y después vuelva a ejecutar este instalador.$\r$\n$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\n¿Abrir la página de descarga ahora?"
LangString IDS_NO_FRAMEWORK ${LANG_POLISH} "Aby użyć tej wtyczki, najpierw musisz zainstalować SPF Framework.$\r$\n$\r$\nPobierz i zainstaluj SPF Framework, a następnie uruchom ten instalator ponownie.$\r$\n$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nOtworzyć stronę pobierania teraz?"
LangString IDS_NO_FRAMEWORK ${LANG_RUSSIAN} "Чтобы использовать этот плагин, сначала необходимо установить SPF Framework.$\r$\n$\r$\nСкачайте и установите SPF Framework, затем запустите этот установщик повторно.$\r$\n$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nОткрыть страницу загрузки сейчас?"
LangString IDS_NO_FRAMEWORK ${LANG_PORTUGUESEBR} "Para usar este plugin é preciso instalar o SPF Framework primeiro.$\r$\n$\r$\nBaixe e instale o SPF Framework e depois execute este instalador novamente.$\r$\n$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nAbrir a página de download agora?"
LangString IDS_NO_FRAMEWORK ${LANG_PORTUGUESE} "Para usar este plugin é preciso instalar o SPF Framework primeiro.$\r$\n$\r$\nBaixe e instale o SPF Framework e depois execute este instalador novamente.$\r$\n$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nAbrir a página de download agora?"
LangString IDS_NO_FRAMEWORK ${LANG_ITALIAN} "Per usare questo plugin devi prima installare SPF Framework.$\r$\n$\r$\nScarica e installa SPF Framework, poi esegui di nuovo questo installatore.$\r$\n$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nAprire la pagina di download adesso?"
LangString IDS_NO_FRAMEWORK ${LANG_DUTCH} "Om deze plugin te gebruiken moet je eerst SPF Framework installeren.$\r$\n$\r$\nDownload en installeer SPF Framework en voer deze installer daarna opnieuw uit.$\r$\n$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nDownloadpagina nu openen?"
LangString IDS_NO_FRAMEWORK ${LANG_TURKISH} "Bu eklentiyi kullanmak için önce SPF Framework'u kurmanız gerekir.$\r$\n$\r$\nSPF Framework'u indirip kurun, ardından bu yükleyiciyi yeniden çalıştırın.$\r$\n$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nİndirme sayfası şimdi açılsın mı?"
LangString IDS_NO_FRAMEWORK ${LANG_CZECH} "Pro použití tohoto pluginu je nejprve nutné nainstalovat SPF Framework.$\r$\n$\r$\nStáhněte a nainstalujte SPF Framework a poté spusťte tento instalátor znovu.$\r$\n$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nOtevřít stránku ke stažení nyní?"
LangString IDS_NO_FRAMEWORK ${LANG_HUNGARIAN} "A bővítmény használatához előbb telepíteni kell az SPF Framework-öt.$\r$\n$\r$\nTöltse le és telepítse az SPF Framework-öt, majd futtassa újra ezt a telepítőt.$\r$\n$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nMegnyitja most a letöltési oldalt?"
LangString IDS_NO_FRAMEWORK ${LANG_SIMPCHINESE} "要使用此插件，您需要先安装 SPF Framework。$\r$\n$\r$\n下载并安装 SPF Framework，然后重新运行此安装程序。$\r$\n$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\n现在打开下载页面吗？"
LangString IDS_NO_FRAMEWORK ${LANG_JAPANESE} "このプラグインを使用するには、まず SPF Framework をインストールする必要があります。$\r$\n$\r$\nSPF Framework をダウンロードしてインストールし、その後このインストーラーを再度実行してください。$\r$\n$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nダウンロードページを開きますか？"
LangString IDS_NO_FRAMEWORK ${LANG_KOREAN} "이 플러그인을 사용하려면 먼저 SPF Framework를 설치해야 합니다.$\r$\n$\r$\nSPF Framework를 다운로드하여 설치한 다음 이 설치 프로그램을 다시 실행하세요.$\r$\n$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\n지금 다운로드 페이지를 열까요?"
LangString IDS_NO_FRAMEWORK ${LANG_NORWEGIAN} "For å bruke dette tillegget må du først installere SPF Framework.$\r$\n$\r$\nLast ned og installer SPF Framework, og kjør deretter denne installereren på nytt.$\r$\n$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nÅpne nedlastingssiden nå?"
LangString IDS_NO_FRAMEWORK ${LANG_DANISH} "For at bruge dette plugin skal du først installere SPF Framework.$\r$\n$\r$\nDownload og installer SPF Framework, og kør derefter denne installator igen.$\r$\n$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nÅbn download-siden nu?"
LangString IDS_NO_FRAMEWORK ${LANG_FINNISH} "Tämän lisäosan käyttämiseksi on ensin asennettava SPF Framework.$\r$\n$\r$\nLataa ja asenna SPF Framework ja käynnistä sitten tämä asennusohjelma uudelleen.$\r$\n$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nAvataanko lataussivu nyt?"

; --- Installed plugin version is newer than this installer's version ---
LangString IDS_DOWNGRADE ${LANG_ENGLISH} "Version $0 of ${PLUGIN_NAME} is already installed.$\r$\n$\r$\nDo you really want to downgrade to version ${PLUGIN_VERSION}?"
LangString IDS_DOWNGRADE ${LANG_UKRAINIAN} "Вже встановлена версія $0 плагіна ${PLUGIN_NAME}.$\r$\n$\r$\nВи дійсно хочете понизити версію до ${PLUGIN_VERSION}?"
LangString IDS_DOWNGRADE ${LANG_GERMAN} "Version $0 von ${PLUGIN_NAME} ist bereits installiert.$\r$\n$\r$\nMöchten Sie wirklich auf Version ${PLUGIN_VERSION} zurückstufen?"
LangString IDS_DOWNGRADE ${LANG_FRENCH} "La version $0 de ${PLUGIN_NAME} est déjà installée.$\r$\n$\r$\nVoulez-vous vraiment rétrograder vers la version ${PLUGIN_VERSION} ?"
LangString IDS_DOWNGRADE ${LANG_SPANISH} "La versión $0 de ${PLUGIN_NAME} ya está instalada.$\r$\n$\r$\n¿Realmente desea retroceder a la versión ${PLUGIN_VERSION}?"
LangString IDS_DOWNGRADE ${LANG_POLISH} "Wersja $0 ${PLUGIN_NAME} jest już zainstalowana.$\r$\n$\r$\nCzy na pewno chcesz cofnąć do wersji ${PLUGIN_VERSION}?"
LangString IDS_DOWNGRADE ${LANG_RUSSIAN} "Версия $0 ${PLUGIN_NAME} уже установлена.$\r$\n$\r$\nВы действительно хотите понизить версию до ${PLUGIN_VERSION}?"
LangString IDS_DOWNGRADE ${LANG_PORTUGUESEBR} "A versão $0 de ${PLUGIN_NAME} já está instalada.$\r$\n$\r$\nDeseja realmente rebaixar para a versão ${PLUGIN_VERSION}?"
LangString IDS_DOWNGRADE ${LANG_PORTUGUESE} "A versão $0 de ${PLUGIN_NAME} já está instalada.$\r$\n$\r$\nDeseja realmente rebaixar para a versão ${PLUGIN_VERSION}?"
LangString IDS_DOWNGRADE ${LANG_ITALIAN} "La versione $0 di ${PLUGIN_NAME} è già installata.$\r$\n$\r$\nVuoi davvero ripiegare alla versione ${PLUGIN_VERSION}?"
LangString IDS_DOWNGRADE ${LANG_DUTCH} "Versie $0 van ${PLUGIN_NAME} is al geïnstalleerd.$\r$\n$\r$\nWil je echt terug naar versie ${PLUGIN_VERSION}?"
LangString IDS_DOWNGRADE ${LANG_TURKISH} "${PLUGIN_NAME} sürüm $0 zaten kurulu.$\r$\n$\r$\nGerçekten ${PLUGIN_VERSION} sürümüne düşürmek istiyor musunuz?"
LangString IDS_DOWNGRADE ${LANG_CZECH} "Verze $0 ${PLUGIN_NAME} je již nainstalována.$\r$\n$\r$\nOpravdu chcete přejít na verzi ${PLUGIN_VERSION}?"
LangString IDS_DOWNGRADE ${LANG_HUNGARIAN} "A(z) ${PLUGIN_NAME} $0 verziója már telepítve van.$\r$\n$\r$\nValóban vissza akar térni a(z) ${PLUGIN_VERSION} verzióra?"
LangString IDS_DOWNGRADE ${LANG_SIMPCHINESE} "已安装 ${PLUGIN_NAME} 的 $0 版本。$\r$\n$\r$\n确定要降级到 ${PLUGIN_VERSION} 版本吗？"
LangString IDS_DOWNGRADE ${LANG_JAPANESE} "${PLUGIN_NAME} のバージョン $0 は既にインストールされています。$\r$\n$\r$\n本当にバージョン ${PLUGIN_VERSION} にダウングレードしますか？"
LangString IDS_DOWNGRADE ${LANG_KOREAN} "${PLUGIN_NAME} 버전 $0이(가) 이미 설치되어 있습니다.$\r$\n$\r$\n${PLUGIN_VERSION} 버전으로 다운그레이드하시겠습니까?"
LangString IDS_DOWNGRADE ${LANG_NORWEGIAN} "Versjon $0 av ${PLUGIN_NAME} er allerede installert.$\r$\n$\r$\nVil du virkelig nedgradere til versjon ${PLUGIN_VERSION}?"
LangString IDS_DOWNGRADE ${LANG_DANISH} "Version $0 af ${PLUGIN_NAME} er allerede installeret.$\r$\n$\r$\nVil du virkelig nedgradere til version ${PLUGIN_VERSION}?"
LangString IDS_DOWNGRADE ${LANG_FINNISH} "${PLUGIN_NAME}:n versio $0 on jo asennettu.$\r$\n$\r$\nHaluatko todella palata versioon ${PLUGIN_VERSION}?"

; --- Installed SPF Framework is older than PLUGIN_MIN_FW ---
LangString IDS_MIN_FW ${LANG_ENGLISH} "The installed SPF Framework version ($0) is older than the minimum required version ${PLUGIN_MIN_FW} for this plugin.$\r$\n$\r$\nPlease update SPF Framework first:$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nInstall anyway?"
LangString IDS_MIN_FW ${LANG_UKRAINIAN} "Встановлена версія SPF Framework ($0) старіша за мінімально потрібну ${PLUGIN_MIN_FW} для цього плагіна.$\r$\n$\r$\nСпочатку оновіть SPF Framework:$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nВсе одно встановити?"
LangString IDS_MIN_FW ${LANG_GERMAN} "Die installierte SPF-Framework-Version ($0) ist älter als die Mindestversion ${PLUGIN_MIN_FW} für dieses Plugin.$\r$\n$\r$\nBitte aktualisieren Sie zuerst SPF Framework:$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nTrotzdem installieren?"
LangString IDS_MIN_FW ${LANG_FRENCH} "La version installée de SPF Framework ($0) est antérieure à la version minimale requise ${PLUGIN_MIN_FW} pour ce plugin.$\r$\n$\r$\nVeuillez d'abord mettre à jour SPF Framework :$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nInstaller quand même ?"
LangString IDS_MIN_FW ${LANG_SPANISH} "La versión instalada de SPF Framework ($0) es anterior a la versión mínima requerida ${PLUGIN_MIN_FW} para este plugin.$\r$\n$\r$\nActualice primero SPF Framework:$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\n¿Instalar de todos modos?"
LangString IDS_MIN_FW ${LANG_POLISH} "Zainstalowana wersja SPF Framework ($0) jest starsza niż minimalna wymagana wersja ${PLUGIN_MIN_FW} dla tej wtyczki.$\r$\n$\r$\nNajpierw zaktualizuj SPF Framework:$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nZainstalować mimo to?"
LangString IDS_MIN_FW ${LANG_RUSSIAN} "Установленная версия SPF Framework ($0) старше минимально требуемой ${PLUGIN_MIN_FW} для этого плагина.$\r$\n$\r$\nСначала обновите SPF Framework:$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nВсё равно установить?"
LangString IDS_MIN_FW ${LANG_PORTUGUESEBR} "A versão instalada do SPF Framework ($0) é anterior à versão mínima exigida ${PLUGIN_MIN_FW} para este plugin.$\r$\n$\r$\nAtualize primeiro o SPF Framework:$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nInstalar mesmo assim?"
LangString IDS_MIN_FW ${LANG_PORTUGUESE} "A versão instalada do SPF Framework ($0) é anterior à versão mínima exigida ${PLUGIN_MIN_FW} para este plugin.$\r$\n$\r$\nAtualize primeiro o SPF Framework:$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nInstalar mesmo assim?"
LangString IDS_MIN_FW ${LANG_ITALIAN} "La versione installata di SPF Framework ($0) è precedente alla versione minima richiesta ${PLUGIN_MIN_FW} per questo plugin.$\r$\n$\r$\nAggiorna prima SPF Framework:$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nInstallare comunque?"
LangString IDS_MIN_FW ${LANG_DUTCH} "De geïnstalleerde SPF Framework-versie ($0) is ouder dan de vereiste minimale versie ${PLUGIN_MIN_FW} voor deze plugin.$\r$\n$\r$\nUpdate eerst SPF Framework:$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nToch installeren?"
LangString IDS_MIN_FW ${LANG_TURKISH} "Kurulu SPF Framework sürümü ($0), bu eklenti için gereken minimum sürüm ${PLUGIN_MIN_FW}'den eski.$\r$\n$\r$\nÖnce SPF Framework'u güncelleyin:$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nYine de kurulsun mu?"
LangString IDS_MIN_FW ${LANG_CZECH} "Nainstalovaná verze SPF Framework ($0) je starší než minimální požadovaná verze ${PLUGIN_MIN_FW} pro tento plugin.$\r$\n$\r$\nNejprve aktualizujte SPF Framework:$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nPřesto nainstalovat?"
LangString IDS_MIN_FW ${LANG_HUNGARIAN} "A telepített SPF Framework verziója ($0) régebbi, mint az ehhez a bővítményhez szükséges legkisebb verzió ${PLUGIN_MIN_FW}.$\r$\n$\r$\nElőbb frissítse az SPF Framework-öt:$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nEnnek ellenére telepítsem?"
LangString IDS_MIN_FW ${LANG_SIMPCHINESE} "已安装的 SPF Framework 版本 ($0) 低于此插件所需的最低版本 ${PLUGIN_MIN_FW}。$\r$\n$\r$\n请先更新 SPF Framework：$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\n仍要安装吗？"
LangString IDS_MIN_FW ${LANG_JAPANESE} "インストールされている SPF Framework のバージョン ($0) は、このプラグインに必要な最低バージョン ${PLUGIN_MIN_FW} より古いです。$\r$\n$\r$\n先に SPF Framework を更新してください：$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nそれでもインストールしますか？"
LangString IDS_MIN_FW ${LANG_KOREAN} "설치된 SPF Framework 버전($0)이 이 플러그인에 필요한 최소 버전 ${PLUGIN_MIN_FW}보다 오래되었습니다.$\r$\n$\r$\n먼저 SPF Framework를 업데이트하세요:$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\n그래도 설치할까요?"
LangString IDS_MIN_FW ${LANG_NORWEGIAN} "Den installerte SPF Framework-versjonen ($0) er eldre enn minimumskravet ${PLUGIN_MIN_FW} for dette tillegget.$\r$\n$\r$\nOppdater SPF Framework først:$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nInstallere likevel?"
LangString IDS_MIN_FW ${LANG_DANISH} "Den installerede SPF Framework-version ($0) er ældre end den krævede mindsteversion ${PLUGIN_MIN_FW} for dette plugin.$\r$\n$\r$\nOpdater først SPF Framework:$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nInstallere alligevel?"
LangString IDS_MIN_FW ${LANG_FINNISH} "Asennettu SPF Framework -versio ($0) on vanhempi kuin tämän lisäosan vaatima vähimmäisversio ${PLUGIN_MIN_FW}.$\r$\n$\r$\nPäivitä SPF Framework ensin:$\r$\nhttps://github.com/TrackAndTruckDevs/SPF-Framework/releases$\r$\n$\r$\nAsennetaanko silti?"

; --- Uninstall confirmation page ---
LangString IDS_UNCONF_TITLE ${LANG_ENGLISH} "Uninstall ${PLUGIN_NAME}"
LangString IDS_UNCONF_TITLE ${LANG_UKRAINIAN} "Видалення ${PLUGIN_NAME}"
LangString IDS_UNCONF_TITLE ${LANG_GERMAN} "${PLUGIN_NAME} deinstallieren"
LangString IDS_UNCONF_TITLE ${LANG_FRENCH} "Désinstaller ${PLUGIN_NAME}"
LangString IDS_UNCONF_TITLE ${LANG_SPANISH} "Desinstalar ${PLUGIN_NAME}"
LangString IDS_UNCONF_TITLE ${LANG_POLISH} "Odinstaluj ${PLUGIN_NAME}"
LangString IDS_UNCONF_TITLE ${LANG_RUSSIAN} "Удаление ${PLUGIN_NAME}"
LangString IDS_UNCONF_TITLE ${LANG_PORTUGUESEBR} "Desinstalar ${PLUGIN_NAME}"
LangString IDS_UNCONF_TITLE ${LANG_PORTUGUESE} "Desinstalar ${PLUGIN_NAME}"
LangString IDS_UNCONF_TITLE ${LANG_ITALIAN} "Disinstalla ${PLUGIN_NAME}"
LangString IDS_UNCONF_TITLE ${LANG_DUTCH} "${PLUGIN_NAME} verwijderen"
LangString IDS_UNCONF_TITLE ${LANG_TURKISH} "${PLUGIN_NAME} kaldır"
LangString IDS_UNCONF_TITLE ${LANG_CZECH} "Odinstalovat ${PLUGIN_NAME}"
LangString IDS_UNCONF_TITLE ${LANG_HUNGARIAN} "${PLUGIN_NAME} eltávolítása"
LangString IDS_UNCONF_TITLE ${LANG_SIMPCHINESE} "卸载 ${PLUGIN_NAME}"
LangString IDS_UNCONF_TITLE ${LANG_JAPANESE} "${PLUGIN_NAME} のアンインストール"
LangString IDS_UNCONF_TITLE ${LANG_KOREAN} "${PLUGIN_NAME} 제거"
LangString IDS_UNCONF_TITLE ${LANG_NORWEGIAN} "Avinstaller ${PLUGIN_NAME}"
LangString IDS_UNCONF_TITLE ${LANG_DANISH} "Afinstaller ${PLUGIN_NAME}"
LangString IDS_UNCONF_TITLE ${LANG_FINNISH} "Poista ${PLUGIN_NAME}"

LangString IDS_UNCONF_SUBTITLE ${LANG_ENGLISH} "Uninstall ${PLUGIN_NAME} from your computer."
LangString IDS_UNCONF_SUBTITLE ${LANG_UKRAINIAN} "Видалити ${PLUGIN_NAME} з вашого комп'ютера."
LangString IDS_UNCONF_SUBTITLE ${LANG_GERMAN} "${PLUGIN_NAME} von Ihrem Computer entfernen."
LangString IDS_UNCONF_SUBTITLE ${LANG_FRENCH} "Désinstaller ${PLUGIN_NAME} de votre ordinateur."
LangString IDS_UNCONF_SUBTITLE ${LANG_SPANISH} "Desinstalar ${PLUGIN_NAME} de su ordenador."
LangString IDS_UNCONF_SUBTITLE ${LANG_POLISH} "Odinstaluj ${PLUGIN_NAME} z tego komputera."
LangString IDS_UNCONF_SUBTITLE ${LANG_RUSSIAN} "Удалить ${PLUGIN_NAME} с вашего компьютера."
LangString IDS_UNCONF_SUBTITLE ${LANG_PORTUGUESEBR} "Desinstalar ${PLUGIN_NAME} do seu computador."
LangString IDS_UNCONF_SUBTITLE ${LANG_PORTUGUESE} "Desinstalar ${PLUGIN_NAME} do seu computador."
LangString IDS_UNCONF_SUBTITLE ${LANG_ITALIAN} "Disinstalla ${PLUGIN_NAME} dal tuo computer."
LangString IDS_UNCONF_SUBTITLE ${LANG_DUTCH} "${PLUGIN_NAME} van je computer verwijderen."
LangString IDS_UNCONF_SUBTITLE ${LANG_TURKISH} "${PLUGIN_NAME} bilgisayarınızdan kaldır."
LangString IDS_UNCONF_SUBTITLE ${LANG_CZECH} "Odinstalovat ${PLUGIN_NAME} z vašeho počítače."
LangString IDS_UNCONF_SUBTITLE ${LANG_HUNGARIAN} "A(z) ${PLUGIN_NAME} eltávolítása a számítógépről."
LangString IDS_UNCONF_SUBTITLE ${LANG_SIMPCHINESE} "从您的计算机卸载 ${PLUGIN_NAME}。"
LangString IDS_UNCONF_SUBTITLE ${LANG_JAPANESE} "コンピューターから ${PLUGIN_NAME} をアンインストールします。"
LangString IDS_UNCONF_SUBTITLE ${LANG_KOREAN} "이 컴퓨터에서 ${PLUGIN_NAME}을(를) 제거합니다."
LangString IDS_UNCONF_SUBTITLE ${LANG_NORWEGIAN} "Avinstaller ${PLUGIN_NAME} fra datamaskinen."
LangString IDS_UNCONF_SUBTITLE ${LANG_DANISH} "Afinstaller ${PLUGIN_NAME} fra denne computer."
LangString IDS_UNCONF_SUBTITLE ${LANG_FINNISH} "Poista ${PLUGIN_NAME} tietokoneelta."

LangString IDS_UNCONF_TEXT ${LANG_ENGLISH} "The following plugin folder will be removed:"
LangString IDS_UNCONF_TEXT ${LANG_UKRAINIAN} "Буде видалено наступну папку плагіна:"
LangString IDS_UNCONF_TEXT ${LANG_GERMAN} "Der folgende Plugin-Ordner wird entfernt:"
LangString IDS_UNCONF_TEXT ${LANG_FRENCH} "Le dossier de plugin suivant sera supprimé :"
LangString IDS_UNCONF_TEXT ${LANG_SPANISH} "Se eliminará la siguiente carpeta del plugin:"
LangString IDS_UNCONF_TEXT ${LANG_POLISH} "Następny folder wtyczki zostanie usunięty:"
LangString IDS_UNCONF_TEXT ${LANG_RUSSIAN} "Будет удалена следующая папка плагина:"
LangString IDS_UNCONF_TEXT ${LANG_PORTUGUESEBR} "A seguinte pasta do plugin será removida:"
LangString IDS_UNCONF_TEXT ${LANG_PORTUGUESE} "A seguinte pasta do plugin será removida:"
LangString IDS_UNCONF_TEXT ${LANG_ITALIAN} "La seguente cartella del plugin verrà rimossa:"
LangString IDS_UNCONF_TEXT ${LANG_DUTCH} "De volgende plugin-map wordt verwijderd:"
LangString IDS_UNCONF_TEXT ${LANG_TURKISH} "Aşağıdaki eklenti klasörü kaldırılacak:"
LangString IDS_UNCONF_TEXT ${LANG_CZECH} "Následující složka pluginu bude odstraněna:"
LangString IDS_UNCONF_TEXT ${LANG_HUNGARIAN} "A következő bővítmény-mappa eltávolításra kerül:"
LangString IDS_UNCONF_TEXT ${LANG_SIMPCHINESE} "将删除以下插件文件夹："
LangString IDS_UNCONF_TEXT ${LANG_JAPANESE} "次のプラグインフォルダーが削除されます："
LangString IDS_UNCONF_TEXT ${LANG_KOREAN} "다음 플러그인 폴더가 삭제됩니다:"
LangString IDS_UNCONF_TEXT ${LANG_NORWEGIAN} "Følgende plugin-mappe vil bli fjernet:"
LangString IDS_UNCONF_TEXT ${LANG_DANISH} "Følgende plugin-mappe fjernes:"
LangString IDS_UNCONF_TEXT ${LANG_FINNISH} "Seuraava lisäosakansio poistetaan:"

LangString IDS_UNCONF_NOTE ${LANG_ENGLISH} "SPF Framework, other plugins and game files will NOT be touched."
LangString IDS_UNCONF_NOTE ${LANG_UKRAINIAN} "SPF Framework, інші плагіни та файли гри НЕ буде зачеплено."
LangString IDS_UNCONF_NOTE ${LANG_GERMAN} "SPF Framework, andere Plugins und Spieldateien werden NICHT verändert."
LangString IDS_UNCONF_NOTE ${LANG_FRENCH} "SPF Framework, les autres plugins et les fichiers du jeu ne seront PAS modifiés."
LangString IDS_UNCONF_NOTE ${LANG_SPANISH} "SPF Framework, otros plugins y archivos del juego NO se modificarán."
LangString IDS_UNCONF_NOTE ${LANG_POLISH} "SPF Framework, inne wtyczki i pliki gry NIE zostaną zmienione."
LangString IDS_UNCONF_NOTE ${LANG_RUSSIAN} "SPF Framework, другие плагины и файлы игры НЕ будут затронуты."
LangString IDS_UNCONF_NOTE ${LANG_PORTUGUESEBR} "SPF Framework, outros plugins e arquivos do jogo NÃO serão alterados."
LangString IDS_UNCONF_NOTE ${LANG_PORTUGUESE} "SPF Framework, outros plugins e ficheiros do jogo NÃO serão alterados."
LangString IDS_UNCONF_NOTE ${LANG_ITALIAN} "SPF Framework, gli altri plugin e i file di gioco NON saranno modificati."
LangString IDS_UNCONF_NOTE ${LANG_DUTCH} "SPF Framework, andere plugins en spelbestanden worden NIET gewijzigd."
LangString IDS_UNCONF_NOTE ${LANG_TURKISH} "SPF Framework, diğer eklentiler ve oyun dosyaları DEĞİŞTİRİLMEYECEK."
LangString IDS_UNCONF_NOTE ${LANG_CZECH} "SPF Framework, ostatní pluginy a soubory hry NEBUDOU změněny."
LangString IDS_UNCONF_NOTE ${LANG_HUNGARIAN} "Az SPF Framework, a többi bővítmény és a játékfájlok NEM sérülnek."
LangString IDS_UNCONF_NOTE ${LANG_SIMPCHINESE} "SPF Framework、其他插件和游戏文件不会被改动。"
LangString IDS_UNCONF_NOTE ${LANG_JAPANESE} "SPF Framework、他のプラグイン、ゲームファイルは変更されません。"
LangString IDS_UNCONF_NOTE ${LANG_KOREAN} "SPF Framework, 다른 플러그인 및 게임 파일은 변경되지 않습니다."
LangString IDS_UNCONF_NOTE ${LANG_NORWEGIAN} "SPF Framework, andre tillegg og spillfiler blir IKKE berørt."
LangString IDS_UNCONF_NOTE ${LANG_DANISH} "SPF Framework, andre plugins og spilfiler ændres IKKE."
LangString IDS_UNCONF_NOTE ${LANG_FINNISH} "SPF Frameworkia, muita lisäosoja ja pelitiedostoja EI muuteta."

; =============================================================================
;  Sections
;  Section order here defines the display order on the Components page.
;  SecCore is read-only and always installed: it carries the uninstaller and
;  the plugin's registry entry.
; =============================================================================

Section "${PLUGIN_NAME} (required)" SecCore
  SectionIn RO

  ; --- Uninstaller + install location for Apps & Features ---
  SetOutPath "$INSTDIR"
  WriteUninstaller "$INSTDIR\uninstall.exe"
  File "icon.ico"                      ; icon shown in Apps & Features

  ; --- Plugin registry entry (HKCU\Software\SPF_Framework\Plugins\<name>) ---
  WriteRegStr HKCU "${PLUGIN_REG_KEY}" "Name"        "${PLUGIN_NAME}"
  WriteRegStr HKCU "${PLUGIN_REG_KEY}" "Version"     "${PLUGIN_VERSION}"
  WriteRegStr HKCU "${PLUGIN_REG_KEY}" "Publisher"   "${PLUGIN_PUBLISHER}"

  ; --- InstallDate: ${GetTime} "" "L" -> day month year ... ---
  ${GetTime} "" "L" $0 $1 $2 $3 $4 $5 $6
  WriteRegStr HKCU "${PLUGIN_REG_KEY}" "InstallDate" "$2-$1-$0"

  ; --- Standard uninstall entry (Apps & Features) ---
  WriteRegStr HKCU "${UNINSTALL_KEY}" "DisplayName"     "${PLUGIN_NAME}"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "DisplayVersion"  "${PLUGIN_VERSION}"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "Publisher"       "${PLUGIN_PUBLISHER}"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "URLInfoAbout"    "${PLUGIN_URL}"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "DisplayIcon"     "$INSTDIR\icon.ico"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "UninstallString" '"$INSTDIR\uninstall.exe"'
  WriteRegDWORD HKCU "${UNINSTALL_KEY}" "NoModify" 1
  WriteRegDWORD HKCU "${UNINSTALL_KEY}" "NoRepair" 1

  ; --- EstimatedSize (KB) for Apps & Features ---
  ${GetSize} "$INSTDIR" "/S=0K" $0 $1 $2
  WriteRegDWORD HKCU "${UNINSTALL_KEY}" "EstimatedSize" $0
SectionEnd

; --- Game sections: each copies dist\<PLUGIN_NAME>\* into that game's       ---
; --- spfPlugins\<PLUGIN_NAME> folder and records the folder in the registry. ---
SectionGroup /e "$(IDS_SEC_GAMES)" SecGames

  Section "$(IDS_SEC_ATS)" SecATS
    SetOutPath "$ATSPath\${PLUGIN_REL_PATH}"
    File /r "dist\${PLUGIN_NAME}\*"
    WriteRegStr HKCU "${PLUGIN_REG_KEY}" "PluginDirATS" "$ATSPath\${PLUGIN_REL_PATH}"
  SectionEnd

  Section "$(IDS_SEC_ETS2)" SecETS2
    SetOutPath "$ETS2Path\${PLUGIN_REL_PATH}"
    File /r "dist\${PLUGIN_NAME}\*"
    WriteRegStr HKCU "${PLUGIN_REG_KEY}" "PluginDirETS2" "$ETS2Path\${PLUGIN_REL_PATH}"
  SectionEnd

SectionGroupEnd

; --- Optional desktop shortcuts (one per installed game) ---
Section /o "$(IDS_SEC_SHORTCUT)" SecShortcut
  Call IsSecATS
  Pop $0
  ${If} $0 = 1
    CreateShortcut "$DESKTOP\${PLUGIN_NAME} (ATS).lnk" "$ATSPath\${PLUGIN_REL_PATH}"
  ${EndIf}
  Call IsSecETS2
  Pop $0
  ${If} $0 = 1
    CreateShortcut "$DESKTOP\${PLUGIN_NAME} (ETS2).lnk" "$ETS2Path\${PLUGIN_REL_PATH}"
  ${EndIf}
SectionEnd

!insertmacro MUI_FUNCTION_DESCRIPTION_BEGIN
  !insertmacro MUI_DESCRIPTION_TEXT ${SecATS}   "$(IDS_SEC_ATS_DESC)"
  !insertmacro MUI_DESCRIPTION_TEXT ${SecETS2}  "$(IDS_SEC_ETS2_DESC)"
  !insertmacro MUI_DESCRIPTION_TEXT ${SecShortcut} "$(IDS_SEC_SHORTCUT_DESC)"
!insertmacro MUI_FUNCTION_DESCRIPTION_END

LangString IDS_SEC_ATS_DESC ${LANG_ENGLISH} "Install ${PLUGIN_NAME} for American Truck Simulator."
LangString IDS_SEC_ATS_DESC ${LANG_UKRAINIAN} "Встановити ${PLUGIN_NAME} для American Truck Simulator."
LangString IDS_SEC_ATS_DESC ${LANG_GERMAN} "${PLUGIN_NAME} für American Truck Simulator installieren."
LangString IDS_SEC_ATS_DESC ${LANG_FRENCH} "Installer ${PLUGIN_NAME} pour American Truck Simulator."
LangString IDS_SEC_ATS_DESC ${LANG_SPANISH} "Instalar ${PLUGIN_NAME} para American Truck Simulator."
LangString IDS_SEC_ATS_DESC ${LANG_POLISH} "Zainstaluj ${PLUGIN_NAME} dla American Truck Simulator."
LangString IDS_SEC_ATS_DESC ${LANG_RUSSIAN} "Установить ${PLUGIN_NAME} для American Truck Simulator."
LangString IDS_SEC_ATS_DESC ${LANG_PORTUGUESEBR} "Instalar ${PLUGIN_NAME} para American Truck Simulator."
LangString IDS_SEC_ATS_DESC ${LANG_PORTUGUESE} "Instalar ${PLUGIN_NAME} para American Truck Simulator."
LangString IDS_SEC_ATS_DESC ${LANG_ITALIAN} "Installa ${PLUGIN_NAME} per American Truck Simulator."
LangString IDS_SEC_ATS_DESC ${LANG_DUTCH} "${PLUGIN_NAME} installeren voor American Truck Simulator."
LangString IDS_SEC_ATS_DESC ${LANG_TURKISH} "American Truck Simulator için ${PLUGIN_NAME} kur."
LangString IDS_SEC_ATS_DESC ${LANG_CZECH} "Nainstalovat ${PLUGIN_NAME} pro American Truck Simulator."
LangString IDS_SEC_ATS_DESC ${LANG_HUNGARIAN} "${PLUGIN_NAME} telepítése American Truck Simulatorhöz."
LangString IDS_SEC_ATS_DESC ${LANG_SIMPCHINESE} "为 American Truck Simulator 安装 ${PLUGIN_NAME}。"
LangString IDS_SEC_ATS_DESC ${LANG_JAPANESE} "American Truck Simulator 用の ${PLUGIN_NAME} をインストールします。"
LangString IDS_SEC_ATS_DESC ${LANG_KOREAN} "American Truck Simulator용 ${PLUGIN_NAME} 설치."
LangString IDS_SEC_ATS_DESC ${LANG_NORWEGIAN} "Installer ${PLUGIN_NAME} for American Truck Simulator."
LangString IDS_SEC_ATS_DESC ${LANG_DANISH} "Installér ${PLUGIN_NAME} til American Truck Simulator."
LangString IDS_SEC_ATS_DESC ${LANG_FINNISH} "Asenna ${PLUGIN_NAME} American Truck Simulatoriin."

LangString IDS_SEC_ETS2_DESC ${LANG_ENGLISH} "Install ${PLUGIN_NAME} for Euro Truck Simulator 2."
LangString IDS_SEC_ETS2_DESC ${LANG_UKRAINIAN} "Встановити ${PLUGIN_NAME} для Euro Truck Simulator 2."
LangString IDS_SEC_ETS2_DESC ${LANG_GERMAN} "${PLUGIN_NAME} für Euro Truck Simulator 2 installieren."
LangString IDS_SEC_ETS2_DESC ${LANG_FRENCH} "Installer ${PLUGIN_NAME} pour Euro Truck Simulator 2."
LangString IDS_SEC_ETS2_DESC ${LANG_SPANISH} "Instalar ${PLUGIN_NAME} para Euro Truck Simulator 2."
LangString IDS_SEC_ETS2_DESC ${LANG_POLISH} "Zainstaluj ${PLUGIN_NAME} dla Euro Truck Simulator 2."
LangString IDS_SEC_ETS2_DESC ${LANG_RUSSIAN} "Установить ${PLUGIN_NAME} для Euro Truck Simulator 2."
LangString IDS_SEC_ETS2_DESC ${LANG_PORTUGUESEBR} "Instalar ${PLUGIN_NAME} para Euro Truck Simulator 2."
LangString IDS_SEC_ETS2_DESC ${LANG_PORTUGUESE} "Instalar ${PLUGIN_NAME} para Euro Truck Simulator 2."
LangString IDS_SEC_ETS2_DESC ${LANG_ITALIAN} "Installa ${PLUGIN_NAME} per Euro Truck Simulator 2."
LangString IDS_SEC_ETS2_DESC ${LANG_DUTCH} "${PLUGIN_NAME} installeren voor Euro Truck Simulator 2."
LangString IDS_SEC_ETS2_DESC ${LANG_TURKISH} "Euro Truck Simulator 2 için ${PLUGIN_NAME} kur."
LangString IDS_SEC_ETS2_DESC ${LANG_CZECH} "Nainstalovat ${PLUGIN_NAME} pro Euro Truck Simulator 2."
LangString IDS_SEC_ETS2_DESC ${LANG_HUNGARIAN} "${PLUGIN_NAME} telepítése Euro Truck Simulator 2-höz."
LangString IDS_SEC_ETS2_DESC ${LANG_SIMPCHINESE} "为 Euro Truck Simulator 2 安装 ${PLUGIN_NAME}。"
LangString IDS_SEC_ETS2_DESC ${LANG_JAPANESE} "Euro Truck Simulator 2 用の ${PLUGIN_NAME} をインストールします。"
LangString IDS_SEC_ETS2_DESC ${LANG_KOREAN} "Euro Truck Simulator 2용 ${PLUGIN_NAME} 설치."
LangString IDS_SEC_ETS2_DESC ${LANG_NORWEGIAN} "Installer ${PLUGIN_NAME} for Euro Truck Simulator 2."
LangString IDS_SEC_ETS2_DESC ${LANG_DANISH} "Installér ${PLUGIN_NAME} til Euro Truck Simulator 2."
LangString IDS_SEC_ETS2_DESC ${LANG_FINNISH} "Asenna ${PLUGIN_NAME} Euro Truck Simulator 2:een."

LangString IDS_SEC_SHORTCUT_DESC ${LANG_ENGLISH} "Create a shortcut to the installed plugin folder on your desktop."
LangString IDS_SEC_SHORTCUT_DESC ${LANG_UKRAINIAN} "Створити ярлик до встановленої папки плагіна на робочому столі."
LangString IDS_SEC_SHORTCUT_DESC ${LANG_GERMAN} "Verknüpfung zum installierten Plugin-Ordner auf dem Desktop erstellen."
LangString IDS_SEC_SHORTCUT_DESC ${LANG_FRENCH} "Créer un raccourci vers le dossier du plugin installé sur votre bureau."
LangString IDS_SEC_SHORTCUT_DESC ${LANG_SPANISH} "Crear un acceso directo a la carpeta del plugin instalado en el escritorio."
LangString IDS_SEC_SHORTCUT_DESC ${LANG_POLISH} "Utwórz skrót do zainstalowanego katalogu wtyczki na pulpicie."
LangString IDS_SEC_SHORTCUT_DESC ${LANG_RUSSIAN} "Создать ярлык к установленной папке плагина на рабочем столе."
LangString IDS_SEC_SHORTCUT_DESC ${LANG_PORTUGUESEBR} "Criar um atalho para a pasta do plugin instalado na área de trabalho."
LangString IDS_SEC_SHORTCUT_DESC ${LANG_PORTUGUESE} "Criar um atalho para a pasta do plugin instalado no desktop."
LangString IDS_SEC_SHORTCUT_DESC ${LANG_ITALIAN} "Crea un collegamento alla cartella del plugin installato sul desktop."
LangString IDS_SEC_SHORTCUT_DESC ${LANG_DUTCH} "Snelkoppeling naar de geïnsteld plugin-map op uw bureaublad maken."
LangString IDS_SEC_SHORTCUT_DESC ${LANG_TURKISH} "Masaüstünde kurulu eklenti klasörüne kısayol oluştur."
LangString IDS_SEC_SHORTCUT_DESC ${LANG_CZECH} "Vytvořit zástupce do složky nainstalovaného pluginu na ploše."
LangString IDS_SEC_SHORTCUT_DESC ${LANG_HUNGARIAN} "Parancsikon létrehozása az asztalon a telepített bővítmény mappájához."
LangString IDS_SEC_SHORTCUT_DESC ${LANG_SIMPCHINESE} "在桌面创建指向已安装插件文件夹的快捷方式。"
LangString IDS_SEC_SHORTCUT_DESC ${LANG_JAPANESE} "デスクトップにインストール済みプラグインフォルダへのショートカットを作成します。"
LangString IDS_SEC_SHORTCUT_DESC ${LANG_KOREAN} "데스크톱에 설치된 플러그인 폴더 바로가기 만들기."
LangString IDS_SEC_SHORTCUT_DESC ${LANG_NORWEGIAN} "Opprett en snarvei til den installerte plugin-mappen på skrivebordet."
LangString IDS_SEC_SHORTCUT_DESC ${LANG_DANISH} "Opret en genvej til den installerede plugin-mappe på skrivebordet."
LangString IDS_SEC_SHORTCUT_DESC ${LANG_FINNISH} "Luo työpöydälle oikoreite asennetun lisäosan kansioon."

; =============================================================================
;  Helper: extract Nth quoted token from a VDF line (identical to the
;  framework installer, so the template stays self-contained).
;  Usage: !insertmacro GET_STRING_TOKEN <input> <part> -> leaves result on stack
; =============================================================================
!macro GET_STRING_TOKEN INPUT PART
  Push $R0
  Push $R1
  Push $R2
  StrCpy $R0 -1
  IntOp $R1 ${PART} * 2
  IntOp $R1 $R1 - 1
  findStart_loop_${PART}:
    IntOp $R0 $R0 + 1
    StrCpy $R2 ${INPUT} 1 $R0
    StrCmp $R2 "" error_${PART}
    StrCmp $R2 '"' 0 findStart_loop_${PART}
    IntOp $R1 $R1 - 1
    IntCmp $R1 0 0 0 findStart_loop_${PART}
    IntOp $R1 $R0 + 1
  findEnd_loop_${PART}:
    IntOp $R0 $R0 + 1
    StrCpy $R2 ${INPUT} 1 $R0
    StrCmp $R2 "" error_${PART}
    StrCmp $R2 '"' 0 findEnd_loop_${PART}
    IntOp $R0 $R0 - $R1
    StrCpy $R0 ${INPUT} $R0 $R1
    Goto done_${PART}
  error_${PART}:
    StrCpy $R0 "error"
  done_${PART}:
    Pop $R2
    Pop $R1
    Exch $R0
!macroend

; ---------------------------------------------------------------------------
; Locate a game's install dir from the Steam library.
; in:  $0 = Steam AppID
; out: $R0 = "<lib>\common\<installdir>" ("" if not found)
; ---------------------------------------------------------------------------
Function GetGamePath
  Push $R0
  Push $0
  Push $1
  Push $2
  Push $3
  Push $4
  Push $5
  StrCpy $R0 ""
  StrCpy $5 $0                      ; $5 = AppID (preserved)

  ; 1. Locate the Steam root (kept in $1, NOT in $R0 which is our result)
  Call GetSteamRoot
  StrCpy $1 $R0                  ; $1 = steam root
  StrCpy $R0 ""                  ; clear result register (GetSteamRoot wrote it)
  StrCmp $1 "" getpath_done 0

  ; 2. Open libraryfolders.vdf and scan every "path" entry.
  FileOpen $2 "$1\steamapps\libraryfolders.vdf" r
  IfErrors 0 getpath_loop_start
  FileOpen $2 "$1\config\libraryfolders.vdf" r
  IfErrors getpath_done
  getpath_loop_start:
  getpath_loop:
    FileRead $2 $3
    IfErrors getpath_close
    StrCpy $0 $3                  ; keep the raw line in $0

    ; --- extract first quoted token of this line ---
    !insertmacro GET_STRING_TOKEN $0 1
    Pop $4
    StrCmp $4 "path" 0 getpath_loop

    ; --- this is a "path" entry: value = library root ---
    !insertmacro GET_STRING_TOKEN $0 2
    Pop $4

    ; the path in the VDF uses escaped backslashes and may or may not end
    ; with \steamapps depending on the Steam version
    ${WordReplace} $4 "\\" "\" "+*" $4

    ; check manifest in <lib> first, then <lib>\steamapps
    IfFileExists "$4\appmanifest_$5.acf" 0 try_steamapps
      Call GetManifestInstalldir
      Goto getpath_close
    try_steamapps:
    IfFileExists "$4\steamapps\appmanifest_$5.acf" 0 getpath_loop
      StrCpy $4 "$4\steamapps"
      Call GetManifestInstalldir
      Goto getpath_close

  getpath_close:
    FileClose $2

  getpath_done:
  Pop $5
  Pop $4
  Pop $3
  Pop $2
  Pop $1
  Pop $0
  Exch $R0
FunctionEnd

; ---------------------------------------------------------------------------
; Read "installdir" from an appmanifest_<appid>.acf and build the game dir.
; in:  $4 = library dir (already has \steamapps if needed), $5 = AppID
; out: $R0 = "<lib>\common\<installdir>" ("" if not found)
; ---------------------------------------------------------------------------
Function GetManifestInstalldir
  Push $1
  Push $2
  Push $3
  Push $6
  StrCpy $R0 ""
  FileOpen $6 "$4\appmanifest_$5.acf" r
  IfErrors gmi_done
  gmi_loop:
    FileRead $6 $3
    IfErrors gmi_close
    StrCpy $1 $3
    !insertmacro GET_STRING_TOKEN $1 1
    Pop $2
    StrCmp $2 "installdir" 0 gmi_loop
    !insertmacro GET_STRING_TOKEN $1 2
    Pop $2
    StrCpy $R0 "$4\common\$2"
    Goto gmi_close
  gmi_close:
    FileClose $6
  gmi_done:
  Pop $6
  Pop $3
  Pop $2
  Pop $1
FunctionEnd

; ---------------------------------------------------------------------------
; Locate the Steam install directory.
; out: $R0 = steam root ("" if not found)
; ---------------------------------------------------------------------------
Function GetSteamRoot
  StrCpy $R0 ""

  ; 1. HKCU — user-level install, no admin needed
  ReadRegStr $R0 HKCU "Software\Valve\Steam" "Path"
  IfErrors 0 check_steamexe
  ReadRegStr $R0 HKCU "Software\Valve\Steam" "SteamPath"
  IfErrors 0 check_steamexe

  ; 2. HKLM 64-bit view
  SetRegView 64
  ReadRegStr $R0 HKLM "Software\Valve\Steam" "InstallPath"
  IfErrors 0 check_steamexe

  ; 3. HKLM 32-bit view
  SetRegView 32
  ReadRegStr $R0 HKLM "Software\Valve\Steam" "InstallPath"
  IfErrors 0 check_steamexe

  ; 4. Common default paths
  StrCpy $R0 "$PROGRAMFILES32\Steam"
  IfFileExists "$R0\steam.exe" check_steamexe
  StrCpy $R0 "$PROGRAMFILES\Steam"
  IfFileExists "$R0\steam.exe" check_steamexe
  StrCpy $R0 "$COMMONFILES\Steam"
  IfFileExists "$R0\steam.exe" check_steamexe
  StrCpy $R0 ""
  Return

  check_steamexe:
  IfFileExists "$R0\steam.exe" 0 steam_root_bad
    ; modern Steam writes SteamPath with forward slashes; normalize to backslashes
    ${WordReplace} $R0 "/" "\" "+*" $R0
    Return
  steam_root_bad:
  StrCpy $R0 ""
FunctionEnd

; ---------------------------------------------------------------------------
; Helpers for section-selected checks
; ---------------------------------------------------------------------------
Function IsSecATS
  SectionGetFlags ${SecATS} $0
  IntOp $0 $0 & ${SF_SELECTED}
  StrCmp $0 ${SF_SELECTED} 0 isec_ats_zero
    Push 1
    Return
  isec_ats_zero:
    Push 0
FunctionEnd

Function IsSecETS2
  SectionGetFlags ${SecETS2} $0
  IntOp $0 $0 & ${SF_SELECTED}
  StrCmp $0 ${SF_SELECTED} 0 isec_ets2_zero
    Push 1
    Return
  isec_ets2_zero:
    Push 0
FunctionEnd

; ---------------------------------------------------------------------------
; Framework detection.
; Order: registry DllPath* -> Steam disk scan -> portable install (write key).
; Aborts with a download link if SPF Framework is found nowhere.
; out: $FrameworkATS/$FrameworkETS2      = game roots
;      $FrameworkDllATS/$FrameworkDllETS2 = full path to spf-framework.dll ("" = not found)
; ---------------------------------------------------------------------------
Function DetectFramework
  StrCpy $FrameworkATS ""
  StrCpy $FrameworkETS2 ""
  StrCpy $FrameworkDllATS ""
  StrCpy $FrameworkDllETS2 ""
  StrCpy $FrameworkMissing "0"

  ; --- ATS: registry first ---
  ClearErrors
  ReadRegStr $0 HKCU "${FRAMEWORK_REG_KEY}" "DllPathATS"
  IfErrors df_ats_disk
  IfFileExists "$0" 0 df_ats_disk
    StrCpy $FrameworkDllATS "$0"
    ; game root = dll path minus "\bin\win_x64\plugins\spf-framework.dll"
    StrLen $1 "${FW_REL_PATH}"
    IntOp $1 $1 + 1
    StrLen $2 "$0"
    IntOp $2 $2 - $1
    ${If} $2 > 0
      StrCpy $3 "$0" $1 $2
      ${If} $3 == "\${FW_REL_PATH}"
        StrCpy $FrameworkATS "$0" $2
      ${EndIf}
    ${EndIf}
  df_ats_disk:
  ${If} $FrameworkDllATS == ""
    StrCpy $0 "${STEAM_APPID_ATS}"
    Call GetGamePath
    Pop $1
    ${If} $1 != ""
      ${If} ${FileExists} "$1\${FW_REL_PATH}"
        StrCpy $FrameworkATS "$1"
        StrCpy $FrameworkDllATS "$1\${FW_REL_PATH}"
        ; portable install (no registry value): record it
        WriteRegStr HKCU "${FRAMEWORK_REG_KEY}" "DllPathATS" "$FrameworkDllATS"
      ${EndIf}
    ${EndIf}
  ${EndIf}

  ; --- ETS2: registry first ---
  ClearErrors
  ReadRegStr $0 HKCU "${FRAMEWORK_REG_KEY}" "DllPathETS2"
  IfErrors df_ets2_disk
  IfFileExists "$0" 0 df_ets2_disk
    StrCpy $FrameworkDllETS2 "$0"
    StrLen $1 "${FW_REL_PATH}"
    IntOp $1 $1 + 1
    StrLen $2 "$0"
    IntOp $2 $2 - $1
    ${If} $2 > 0
      StrCpy $3 "$0" $1 $2
      ${If} $3 == "\${FW_REL_PATH}"
        StrCpy $FrameworkETS2 "$0" $2
      ${EndIf}
    ${EndIf}
  df_ets2_disk:
  ${If} $FrameworkDllETS2 == ""
    StrCpy $0 "${STEAM_APPID_ETS2}"
    Call GetGamePath
    Pop $1
    ${If} $1 != ""
      ${If} ${FileExists} "$1\${FW_REL_PATH}"
        StrCpy $FrameworkETS2 "$1"
        StrCpy $FrameworkDllETS2 "$1\${FW_REL_PATH}"
        WriteRegStr HKCU "${FRAMEWORK_REG_KEY}" "DllPathETS2" "$FrameworkDllETS2"
      ${EndIf}
    ${EndIf}
  ${EndIf}

  ; --- Nothing found: raise the flag; the dedicated page after Welcome ---
  ; --- explains everything with the releases link and closes the installer. ---
  ${If} $FrameworkDllATS == ""
    ${If} $FrameworkDllETS2 == ""
      StrCpy $FrameworkMissing "1"
    ${EndIf}
  ${EndIf}
FunctionEnd

; ---------------------------------------------------------------------------
; Minimum framework version check (PLUGIN_MIN_FW "0.0.0" = disabled).
; Reads the FILEVERSION resource of each found spf-framework.dll; aborts
; (with an "install anyway?" prompt) when it is older than PLUGIN_MIN_FW.
; ---------------------------------------------------------------------------
Function CheckFrameworkVersion
  ${If} "${PLUGIN_MIN_FW}" != "0.0.0"
    ${If} $FrameworkDllATS != ""
      StrCpy $0 "$FrameworkDllATS"
      Call CheckOneDllVersion
    ${EndIf}
    ${If} $FrameworkDllETS2 != ""
      StrCpy $0 "$FrameworkDllETS2"
      Call CheckOneDllVersion
    ${EndIf}
  ${EndIf}
FunctionEnd

; in: $0 = full path to spf-framework.dll
Function CheckOneDllVersion
  ClearErrors
  GetDLLVersion "$0" $R0 $R1
  IfErrors cvd_done                 ; no version resource -> skip the check
  ; $R0 = major<<16|minor, $R1 = build<<16|revision
  IntOp $R2 $R0 >>> 16
  IntOp $R3 $R0 & 0xFFFF
  IntOp $R4 $R1 >>> 16
  StrCpy $R5 "$R2.$R3.$R4"
  ${VersionCompare} "${PLUGIN_MIN_FW}" "$R5" $R6
  ${If} $R6 == 1                    ; PLUGIN_MIN_FW > installed -> too old
    StrCpy $0 "$R5"                 ; installed version for the message
    MessageBox MB_ICONEXCLAMATION|MB_YESNO "$(IDS_MIN_FW)" IDYES cvd_done
      Abort
  ${EndIf}
  cvd_done:
FunctionEnd

; ---------------------------------------------------------------------------
; Custom path-confirm page: shows the detected game paths, allows browsing.
; Fields are only shown for sections the user left selected.
; ---------------------------------------------------------------------------
Function PageConfirmPaths
  nsDialogs::Create 1018
  Pop $0
  ${If} $0 == error
    Abort
  ${EndIf}

  ${NSD_CreateLabel} 0 0 100% 12u "$(IDS_PATHS_TITLE)"
  Pop $0
  ${NSD_CreateLabel} 0 20u 100% 12u "$(IDS_PATHS_DESC)"
  Pop $0

  Call IsSecATS
  Pop $0
  ${If} $0 = 1
    ${NSD_CreateLabel} 0 40u 100% 12u "$(IDS_ATS_PATH)"
    Pop $0
    ${NSD_CreateDirRequest} 0 55u 75% 12u "$ATSPath"
    Pop $ATSPathEdit
    ${NSD_CreateBrowseButton} 78% 55u 22% 12u "$(IDS_BROWSE)"
    Pop $0
    ${NSD_OnClick} $0 OnBrowseATSPath
  ${EndIf}

  Call IsSecETS2
  Pop $0
  ${If} $0 = 1
    ${NSD_CreateLabel} 0 80u 100% 12u "$(IDS_ETS2_PATH)"
    Pop $0
    ${NSD_CreateDirRequest} 0 95u 75% 12u "$ETS2Path"
    Pop $ETS2PathEdit
    ${NSD_CreateBrowseButton} 78% 95u 22% 12u "$(IDS_BROWSE)"
    Pop $0
    ${NSD_OnClick} $0 OnBrowseETS2Path
  ${EndIf}

  nsDialogs::Show
FunctionEnd

Function OnBrowseATSPath
  ${NSD_GetText} $ATSPathEdit $0
  nsDialogs::SelectFolderDialog "$(IDS_SELECT_ATS)" "$0"
  Pop $0
  ${If} $0 != error
    ${NSD_SetText} $ATSPathEdit "$0"
  ${EndIf}
FunctionEnd

Function OnBrowseETS2Path
  ${NSD_GetText} $ETS2PathEdit $0
  nsDialogs::SelectFolderDialog "$(IDS_SELECT_ETS2)" "$0"
  Pop $0
  ${If} $0 != error
    ${NSD_SetText} $ETS2PathEdit "$0"
  ${EndIf}
FunctionEnd

; leave-validate: the folder must contain the SPF Framework dll
Function PageConfirmPathsLeave
  Call IsSecATS
  Pop $0
  ${If} $0 = 1
    ${NSD_GetText} $ATSPathEdit $ATSPath
    ${IfNot} ${FileExists} "$ATSPath\${FW_REL_PATH}"
      MessageBox MB_ICONEXCLAMATION|MB_OK "$(IDS_INVALID_ATS)"
      Abort
    ${EndIf}
  ${EndIf}

  Call IsSecETS2
  Pop $0
  ${If} $0 = 1
    ${NSD_GetText} $ETS2PathEdit $ETS2Path
    ${IfNot} ${FileExists} "$ETS2Path\${FW_REL_PATH}"
      MessageBox MB_ICONEXCLAMATION|MB_OK "$(IDS_INVALID_ETS2)"
      Abort
    ${EndIf}
  ${EndIf}
FunctionEnd

; ---------------------------------------------------------------------------
; Missing-framework page: shown only when DetectFramework found nothing
; (the creator calls Abort to skip the page when the framework is present).
; Explains that SPF Framework must be installed first; the button opens the
; releases page and closes the installer, and Next closes it too - nothing
; can be installed without SPF Framework.
; ---------------------------------------------------------------------------
Function FrameworkMissingPage
  ${If} $FrameworkMissing == 0
    Abort                      ; framework found -> skip this page entirely
  ${EndIf}
  nsDialogs::Create 1018
  Pop $0
  ${If} $0 == error
    Abort
  ${EndIf}
  !insertmacro MUI_HEADER_TEXT "$(IDS_NOFW_TITLE)" "$(IDS_NOFW_SUBTITLE)"
  ${NSD_CreateLabel} 0 0 100% 80u "$(IDS_NO_FRAMEWORK)"
  Pop $0
  ${NSD_CreateButton} 0 85u 100% 22u "$(IDS_NOFW_OPEN)"
  Pop $0
  ${NSD_OnClick} $0 OnOpenFrameworkSite
  nsDialogs::Show
FunctionEnd

Function OnOpenFrameworkSite
  ExecShell "open" "https://github.com/TrackAndTruckDevs/SPF-Framework/releases"
  Quit                          ; following the link closes the installer
FunctionEnd

Function FrameworkMissingLeave
  Quit                          ; Next closes the installer: no framework -> no install
FunctionEnd

LangString IDS_NOFW_TITLE ${LANG_ENGLISH} "SPF Framework required"
LangString IDS_NOFW_TITLE ${LANG_UKRAINIAN} "Потрібен SPF Framework"
LangString IDS_NOFW_TITLE ${LANG_GERMAN} "SPF Framework erforderlich"
LangString IDS_NOFW_TITLE ${LANG_FRENCH} "SPF Framework requis"
LangString IDS_NOFW_TITLE ${LANG_SPANISH} "Se requiere SPF Framework"
LangString IDS_NOFW_TITLE ${LANG_POLISH} "Wymagany SPF Framework"
LangString IDS_NOFW_TITLE ${LANG_RUSSIAN} "Требуется SPF Framework"
LangString IDS_NOFW_TITLE ${LANG_PORTUGUESEBR} "SPF Framework necessário"
LangString IDS_NOFW_TITLE ${LANG_PORTUGUESE} "SPF Framework necessário"
LangString IDS_NOFW_TITLE ${LANG_ITALIAN} "SPF Framework richiesto"
LangString IDS_NOFW_TITLE ${LANG_DUTCH} "SPF Framework vereist"
LangString IDS_NOFW_TITLE ${LANG_TURKISH} "SPF Framework gerekli"
LangString IDS_NOFW_TITLE ${LANG_CZECH} "Vyžaduje se SPF Framework"
LangString IDS_NOFW_TITLE ${LANG_HUNGARIAN} "SPF Framework szükséges"
LangString IDS_NOFW_TITLE ${LANG_SIMPCHINESE} "需要 SPF Framework"
LangString IDS_NOFW_TITLE ${LANG_JAPANESE} "SPF Framework が必要です"
LangString IDS_NOFW_TITLE ${LANG_KOREAN} "SPF Framework 필요"
LangString IDS_NOFW_TITLE ${LANG_NORWEGIAN} "SPF Framework kreves"
LangString IDS_NOFW_TITLE ${LANG_DANISH} "SPF Framework kræves"
LangString IDS_NOFW_TITLE ${LANG_FINNISH} "SPF Framework vaaditaan"

LangString IDS_NOFW_SUBTITLE ${LANG_ENGLISH} "This plugin needs it to work"
LangString IDS_NOFW_SUBTITLE ${LANG_UKRAINIAN} "Цей плагін не працюватиме без нього"
LangString IDS_NOFW_SUBTITLE ${LANG_GERMAN} "Dieses Plugin braucht es zum Funktionieren"
LangString IDS_NOFW_SUBTITLE ${LANG_FRENCH} "Ce plugin en a besoin pour fonctionner"
LangString IDS_NOFW_SUBTITLE ${LANG_SPANISH} "Este plugin lo necesita para funcionar"
LangString IDS_NOFW_SUBTITLE ${LANG_POLISH} "Ta wtyczka potrzebuje go do działania"
LangString IDS_NOFW_SUBTITLE ${LANG_RUSSIAN} "Этому плагину он нужен для работы"
LangString IDS_NOFW_SUBTITLE ${LANG_PORTUGUESEBR} "Este plugin precisa dele para funcionar"
LangString IDS_NOFW_SUBTITLE ${LANG_PORTUGUESE} "Este plugin precisa dele para funcionar"
LangString IDS_NOFW_SUBTITLE ${LANG_ITALIAN} "Questo plugin ne ha bisogno per funzionare"
LangString IDS_NOFW_SUBTITLE ${LANG_DUTCH} "Deze plugin heeft het nodig om te werken"
LangString IDS_NOFW_SUBTITLE ${LANG_TURKISH} "Bu eklentinin çalışması için gerekli"
LangString IDS_NOFW_SUBTITLE ${LANG_CZECH} "Tento plugin potřebuje k fungování"
LangString IDS_NOFW_SUBTITLE ${LANG_HUNGARIAN} "A bővítménynek működéshez szüksége van rá"
LangString IDS_NOFW_SUBTITLE ${LANG_SIMPCHINESE} "此插件需要它才能运行"
LangString IDS_NOFW_SUBTITLE ${LANG_JAPANESE} "このプラグインの動作に必要です"
LangString IDS_NOFW_SUBTITLE ${LANG_KOREAN} "이 플러그인은 없으면 작동하지 않습니다"
LangString IDS_NOFW_SUBTITLE ${LANG_NORWEGIAN} "Dette tillegget trenger det for å fungere"
LangString IDS_NOFW_SUBTITLE ${LANG_DANISH} "Dette plugin har brug for det for at fungere"
LangString IDS_NOFW_SUBTITLE ${LANG_FINNISH} "Tämä lisäosa tarvitsee sen toimiakseen"

LangString IDS_NOFW_OPEN ${LANG_ENGLISH} "Open the SPF Framework download page"
LangString IDS_NOFW_OPEN ${LANG_UKRAINIAN} "Відкрити сторінку завантаження SPF Framework"
LangString IDS_NOFW_OPEN ${LANG_GERMAN} "SPF-Framework-Download-Seite öffnen"
LangString IDS_NOFW_OPEN ${LANG_FRENCH} "Ouvrir la page de téléchargement de SPF Framework"
LangString IDS_NOFW_OPEN ${LANG_SPANISH} "Abrir la página de descarga de SPF Framework"
LangString IDS_NOFW_OPEN ${LANG_POLISH} "Otwórz stronę pobierania SPF Framework"
LangString IDS_NOFW_OPEN ${LANG_RUSSIAN} "Открыть страницу загрузки SPF Framework"
LangString IDS_NOFW_OPEN ${LANG_PORTUGUESEBR} "Abrir a página de download do SPF Framework"
LangString IDS_NOFW_OPEN ${LANG_PORTUGUESE} "Abrir a página de descarga do SPF Framework"
LangString IDS_NOFW_OPEN ${LANG_ITALIAN} "Apri la pagina di download di SPF Framework"
LangString IDS_NOFW_OPEN ${LANG_DUTCH} "Open de downloadpagina van SPF Framework"
LangString IDS_NOFW_OPEN ${LANG_TURKISH} "SPF Framework indirme sayfasını aç"
LangString IDS_NOFW_OPEN ${LANG_CZECH} "Otevřít stránku ke stažení SPF Framework"
LangString IDS_NOFW_OPEN ${LANG_HUNGARIAN} "SPF Framework letöltési oldalának megnyitása"
LangString IDS_NOFW_OPEN ${LANG_SIMPCHINESE} "打开 SPF Framework 下载页面"
LangString IDS_NOFW_OPEN ${LANG_JAPANESE} "SPF Framework のダウンロードページを開く"
LangString IDS_NOFW_OPEN ${LANG_KOREAN} "SPF Framework 다운로드 페이지 열기"
LangString IDS_NOFW_OPEN ${LANG_NORWEGIAN} "Åpne nedlastingssiden for SPF Framework"
LangString IDS_NOFW_OPEN ${LANG_DANISH} "Åbn download-siden for SPF Framework"
LangString IDS_NOFW_OPEN ${LANG_FINNISH} "Avaa SPF Frameworkin lataussivu"

; ---------------------------------------------------------------------------
; Init: language dialog -> plugin downgrade check -> framework detection ->
; minimum framework version -> disable sections for games with no framework.
; ---------------------------------------------------------------------------
Function .onInit
  !insertmacro MUI_LANGDLL_DISPLAY

  ; --- Plugin downgrade check: warn ONLY when the installed version is
  ; --- newer than this package; the same version is a plain reinstall ---
  ClearErrors
  ReadRegStr $0 HKCU "${PLUGIN_REG_KEY}" "Version"
  IfErrors version_check_done
  ${VersionCompare} "${PLUGIN_VERSION}" "$0" $1
  ${If} $1 == 2
    MessageBox MB_ICONEXCLAMATION|MB_YESNO "$(IDS_DOWNGRADE)" IDYES version_check_done
    Abort
  ${EndIf}
  version_check_done:

  ; --- Framework detection (aborts with a download link if absent) ---
  Call DetectFramework

  ; --- Minimum framework version (aborts unless "install anyway") ---
  Call CheckFrameworkVersion

  ; --- Pre-fill the path-confirm page with the detected roots ---
  StrCpy $ATSPath $FrameworkATS
  StrCpy $ETS2Path $FrameworkETS2

  ; --- Games without the framework: section read-only and unselected ---
  ${If} $FrameworkDllATS == ""
    SectionSetFlags ${SecATS} ${SF_RO}
  ${EndIf}
  ${If} $FrameworkDllETS2 == ""
    SectionSetFlags ${SecETS2} ${SF_RO}
  ${EndIf}
FunctionEnd

; ---------------------------------------------------------------------------
; Uninstaller: read-only confirm page listing only this plugin's folders.
; Never touches HKCU\Software\SPF_Framework itself, other plugins or the games.
; ---------------------------------------------------------------------------
Function un.onInit
  !insertmacro MUI_UNGETLANGUAGE
  ReadRegStr $UnPluginDirATS  HKCU "${PLUGIN_REG_KEY}" "PluginDirATS"
  ReadRegStr $UnPluginDirETS2 HKCU "${PLUGIN_REG_KEY}" "PluginDirETS2"
FunctionEnd

Function un.ConfirmPage
  nsDialogs::Create 1018
  Pop $0
  ${If} $0 == error
    Abort
  ${EndIf}
  !insertmacro MUI_HEADER_TEXT "$(IDS_UNCONF_TITLE)" "$(IDS_UNCONF_SUBTITLE)"

  ${NSD_CreateLabel} 0 0 100% 12u "$(IDS_UNCONF_TEXT)"
  Pop $0

  ; --- list the folders this plugin was installed into ---
  StrCpy $0 ""
  ${If} $UnPluginDirATS != ""
    StrCpy $0 "$0$UnPluginDirATS$\r$\n"
  ${EndIf}
  ${If} $UnPluginDirETS2 != ""
    StrCpy $0 "$0$UnPluginDirETS2$\r$\n"
  ${EndIf}
  ${NSD_CreateLabel} 0 20u 100% 40u "$0"
  Pop $0

  ${NSD_CreateLabel} 0 65u 100% 12u "$(IDS_UNCONF_NOTE)"
  Pop $0

  nsDialogs::Show
FunctionEnd

; ---------------------------------------------------------------------------
; Uninstall: only this plugin's folders, shortcuts and registry keys.
; ---------------------------------------------------------------------------
Section "Uninstall"
  ; --- plugin folders (guarded: only paths ending in spfPlugins\<name>) ---
  ${If} $UnPluginDirATS != ""
    StrLen $1 "$UnPluginDirATS"
    StrLen $2 "\spfPlugins\${PLUGIN_NAME}"
    IntOp $3 $1 - $2
    ${If} $3 >= 0
      StrCpy $4 "$UnPluginDirATS" $2 $3
      ${If} $4 == "\spfPlugins\${PLUGIN_NAME}"
        RMDir /r "$UnPluginDirATS"
      ${EndIf}
    ${EndIf}
  ${EndIf}
  ${If} $UnPluginDirETS2 != ""
    StrLen $1 "$UnPluginDirETS2"
    StrLen $2 "\spfPlugins\${PLUGIN_NAME}"
    IntOp $3 $1 - $2
    ${If} $3 >= 0
      StrCpy $4 "$UnPluginDirETS2" $2 $3
      ${If} $4 == "\spfPlugins\${PLUGIN_NAME}"
        RMDir /r "$UnPluginDirETS2"
      ${EndIf}
    ${EndIf}
  ${EndIf}

  ; --- shortcuts created by SecShortcut ---
  Delete "$DESKTOP\${PLUGIN_NAME} (ATS).lnk"
  Delete "$DESKTOP\${PLUGIN_NAME} (ETS2).lnk"

  ; --- this plugin's keys ONLY; Software\SPF_Framework itself is untouched ---
  DeleteRegKey HKCU "${PLUGIN_REG_KEY}"
  DeleteRegKey HKCU "${UNINSTALL_KEY}"

  ; --- uninstaller files ---
  Delete "$INSTDIR\icon.ico"
  Delete "$INSTDIR\uninstall.exe"
  RMDir "$INSTDIR"
SectionEnd
