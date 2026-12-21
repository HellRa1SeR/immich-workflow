@echo off
setlocal EnableExtensions EnableDelayedExpansion

:: ============================================================================
:: README - Immich Camera Import Script (Import_to_immich.bat)
:: ============================================================================
::
:: PURPOSE:
::   Uploads photos and videos from the local "Camera Dump" folder (copied
::   from a camera SD card) to the Immich server using immich-go.exe, while
::   automatically stacking RAW + JPEG pairs with the JPEG as the cover image.
::
:: WORKFLOW:
::   1. User copies media from camera SD card into: C:\Users\siddh\Pictures\Camera Dump\
::   2. User runs this script (double-click or CLI).
::   3. Script validates prerequisites and uploads + stacks in a single pass.
::   4. User verifies the upload in Immich before clearing "Camera Dump".
::
:: FILES:
::   - Import_to_immich.bat : This launcher script (in %~dp0).
::   - immich.properties    : Local properties file holding API_KEY (gitignored, in %~dp0).
::   - immich-go.exe        : Immich CLI uploader (tested on v0.32.0, in %~dp0).
::   - Camera Dump\         : Staging folder for SD card dumps (C:\Users\siddh\Pictures\Camera Dump).
::
:: WHY SINGLE-PASS (NO SEPARATE "immich-go stack" STEP):
::   Previously, this script ran `upload from-folder` followed by `stack`.
::   `immich-go stack` has no interactive TUI (only prints a banner + log path)
::   and scans the ENTIRE Immich library on every run. Passing
::   `--manage-raw-jpeg=StackCoverJPG` directly to `upload from-folder`
::   stacks coupled RAW+JPEG pairs during the upload pass itself, with full
::   TUI progress. Only use `immich-go stack` manually if you need to
::   retroactively stack assets already on the server.
::
:: NOTES FOR FUTURE AGENTS / MODIFICATIONS:
::   - Keep `set "VAR=value"` syntax so trailing spaces are never captured.
::   - Keep the `%ERRORLEVEL%` check so failed uploads do not print "All done!".
::   - Useful immich-go upload flags if the user asks to extend this script:
::       --dry-run                  Simulate without uploading
::       --into-album="Name"        Upload all assets into a specific album
::       --folder-as-album=FOLDER   Use subfolder names as album names
::       --tag="camera/sd-import"   Tag imported assets
::       --manage-burst=Stack       Stack burst photos
::       --date-range=...           Filter by capture date
:: ============================================================================

title Immich Camera Upload and Stack
cd /d "%~dp0"

:: ==========================================
:: CONFIGURATION
:: ==========================================
set "IMMICH_URL=http://10.0.40.2:8080"
set "PROPERTIES_FILE=immich.properties"
set "TARGET_FOLDER=C:\Users\siddh\Pictures\Camera Dump"
set "LOG_FILE=immich-go.log"
set "CONCURRENT_TASKS=2"
:: ==========================================

if not exist "%PROPERTIES_FILE%" (
    echo [ERROR] %PROPERTIES_FILE% was not found in: %~dp0
    echo Copy immich.properties.example to %PROPERTIES_FILE% and set API_KEY.
    pause
    exit /b 1
)

for /f "usebackq eol=# tokens=1,* delims==" %%A in ("%PROPERTIES_FILE%") do (
    if not "%%~A"=="" set "%%~A=%%~B"
)

if not defined API_KEY (
    echo [ERROR] API_KEY is not set in %PROPERTIES_FILE%.
    pause
    exit /b 1
)

if not exist "immich-go.exe" (
    echo [ERROR] immich-go.exe was not found in: %~dp0
    pause
    exit /b 1
)

if not exist "%TARGET_FOLDER%\" (
    echo [ERROR] Folder not found: "%TARGET_FOLDER%"
    pause
    exit /b 1
)

dir /b /s /a-d "%TARGET_FOLDER%" >nul 2>&1
if errorlevel 1 (
    echo [INFO] "%TARGET_FOLDER%" is empty. Nothing to upload.
    pause
    exit /b 0
)

set "HAS_ROOT_FILES=0"
dir /b /a-d "%TARGET_FOLDER%" >nul 2>&1
if not errorlevel 1 set "HAS_ROOT_FILES=1"

set "SUBFOLDERS="
for /d %%D in ("%TARGET_FOLDER%\*") do (
    set "SUBFOLDERS=!SUBFOLDERS! "%%~fD""
)

if "%HAS_ROOT_FILES%"=="1" (
    echo ==========================================
    echo  Uploading root files from "%TARGET_FOLDER%" ^(no album^)...
    echo ==========================================
    immich-go.exe upload from-folder ^
        "--server=%IMMICH_URL%" ^
        "--api-key=%API_KEY%" ^
        "--log-file=%LOG_FILE%" ^
        --concurrent-tasks=%CONCURRENT_TASKS% ^
        --pause-immich-jobs=false ^
        --on-errors=continue ^
        --manage-raw-jpeg=StackCoverJPG ^
        --recursive=false ^
        "%TARGET_FOLDER%"

    set "UPLOAD_EXIT=!ERRORLEVEL!"
    if !UPLOAD_EXIT! neq 0 (
        echo.
        echo ==========================================
        echo  [ERROR] Root upload finished with errors ^(exit code !UPLOAD_EXIT!^).
        echo  Check "%~dp0%LOG_FILE%" before clearing "%TARGET_FOLDER%".
        echo ==========================================
        pause
        exit /b !UPLOAD_EXIT!
    )
)

if defined SUBFOLDERS (
    echo ==========================================
    echo  Uploading subfolders from "%TARGET_FOLDER%" ^(nested folders as albums^)...
    echo ==========================================
    immich-go.exe upload from-folder ^
        "--server=%IMMICH_URL%" ^
        "--api-key=%API_KEY%" ^
        "--log-file=%LOG_FILE%" ^
        --concurrent-tasks=%CONCURRENT_TASKS% ^
        --pause-immich-jobs=false ^
        --on-errors=continue ^
        --manage-raw-jpeg=StackCoverJPG ^
        --folder-as-album=PATH ^
        "--album-path-joiner= - " ^
        !SUBFOLDERS!

    set "UPLOAD_EXIT=!ERRORLEVEL!"
    if !UPLOAD_EXIT! neq 0 (
        echo.
        echo ==========================================
        echo  [ERROR] Subfolder upload finished with errors ^(exit code !UPLOAD_EXIT!^).
        echo  Check "%~dp0%LOG_FILE%" before clearing "%TARGET_FOLDER%".
        echo ==========================================
        pause
        exit /b !UPLOAD_EXIT!
    )
)

echo.
echo ==========================================
echo  All done! Verify in Immich before clearing "%TARGET_FOLDER%".
echo ==========================================
pause
