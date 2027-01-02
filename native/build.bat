@echo off
REM Builds CrispASR (translation) and CrispEmbed (search by meaning) for Windows
REM and copies folio_crispembed.dll and folio_crispasr.dll into app\windows\engines\.
REM The sources are taken from %CRISPASR_SOURCE% and %CRISPEMBED_SOURCE%, or cloned.
setlocal enabledelayedexpansion

set "HERE=%~dp0"
if "%HERE:~-1%"=="\" set "HERE=%HERE:~0,-1%"
set "APP=%HERE%\..\app"
if defined FOLIO_NATIVE_BUILD (
  set "WORK=%FOLIO_NATIVE_BUILD%"
) else (
  set "WORK=%HERE%\build"
)
if not exist "%WORK%\source" mkdir "%WORK%\source"

where cl >nul 2>&1
if errorlevel 1 (
  set "VSWHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
  if not exist "!VSWHERE!" (
    echo Visual Studio C++ Build Tools not found. Install Visual Studio 2022 Build Tools. >&2
    exit /b 1
  )
  for /f "usebackq tokens=*" %%i in (`"!VSWHERE!" -latest -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do (
    set "VS_PATH=%%i"
  )
  if not defined VS_PATH (
    echo Visual Studio C++ Build Tools not found. >&2
    exit /b 1
  )
  call "!VS_PATH!\VC\Auxiliary\Build\vcvars64.bat" || exit /b 1
)

call :source_of CrispASR cd2f78105ee9827ca272aa4cca5dd2d010f4d02f "%CRISPASR_SOURCE%" ASR || exit /b 1
call :source_of CrispEmbed 85e8781090f471f21cc1245b279557ceacdaa587 "%CRISPEMBED_SOURCE%" EMBED || exit /b 1

set "RESULT=%APP%\windows\engines"
if not exist "%RESULT%" mkdir "%RESULT%"

call :build crispembed "%EMBED%" "-DCMAKE_PROJECT_INCLUDE=%HERE%\crispembed.cmake" || exit /b 1
call :build crispasr "%HERE%\crispasr" "-DSOURCE=%ASR%" || exit /b 1
exit /b 0

:source_of
set "_name=%~1"
set "_ver=%~2"
set "_given=%~3"
set "_outvar=%~4"
if not "%_given%"=="" (
  set "%_outvar%=%_given%"
  exit /b 0
)
set "_folder=%WORK%\source\%_name%-%_ver%"
if not exist "%_folder%" (
  if exist "%_folder%.part" rmdir /s /q "%_folder%.part"
  REM A version or a commit
  git init -q "%_folder%.part" || exit /b 1
  git -C "%_folder%.part" fetch -q --depth 1 "https://github.com/CrispStrobe/%_name%.git" "%_ver%" || exit /b 1
  git -C "%_folder%.part" checkout -q FETCH_HEAD || exit /b 1
  git -C "%_folder%.part" submodule -q update --init --recursive --depth 1 || exit /b 1
  move "%_folder%.part" "%_folder%" >nul || exit /b 1
)
set "%_outvar%=%_folder%"
exit /b 0

:build
set "_engine=%~1"
set "_src=%~2"
set "_extra=%~3"
set "_out=%WORK%\windows-%_engine%"
cmake -G Ninja -S "%_src%" -B "%_out%" -DCMAKE_BUILD_TYPE=Release "%_extra%" > "%_out%.log" 2>&1 || (
  type "%_out%.log"
  exit /b 1
)
ninja -C "%_out%" folio >> "%_out%.log" 2>&1 || (
  type "%_out%.log"
  exit /b 1
)
copy /y "%_out%\folio_%_engine%.dll" "%RESULT%\" >nul || exit /b 1
dir "%RESULT%\folio_%_engine%.dll"
exit /b 0
