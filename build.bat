
@echo off
setlocal EnableExtensions

title librarY - Automated Build

echo.
echo ==========================================
echo       librarY AUTOMATED BUILD
echo ==========================================
echo.

REM ==========================================
REM PATH CONFIGURATION
REM ==========================================

set "ROOT=%~dp0"
set "UI=%ROOT%Program(py)\ui"
set "BACKEND=%ROOT%Program(py)\back\library_register_backend.py"
set "ISS=%ROOT%Inno_setup_installer_code\librarY.iss"
set "OUTPUT=%ROOT%Inno_setup_installer_code\Output"

REM ==========================================
REM CHECK REQUIRED FILES
REM ==========================================

if not exist "%BACKEND%" goto backend_missing
if not exist "%UI%\library_register_gui.py" goto gui_missing
if not exist "%UI%\icons\app_icon.ico" goto icon_missing
if not exist "%ISS%" goto iss_missing

REM ==========================================
REM FIND INNO SETUP COMPILER
REM ==========================================

echo [INFO] Searching for Inno Setup Compiler...

set "ISCC="

REM Inno Setup 7
if exist "%ProgramFiles%\Inno Setup 7\ISCC.exe" set "ISCC=%ProgramFiles%\Inno Setup 7\ISCC.exe"

REM Inno Setup 6
if not defined ISCC if exist "%ProgramFiles%\Inno Setup 6\ISCC.exe" set "ISCC=%ProgramFiles%\Inno Setup 6\ISCC.exe"

REM Search PATH
if not defined ISCC for /f "delims=" %%I in ('where ISCC.exe 2^>nul') do if not defined ISCC set "ISCC=%%I"

if not defined ISCC goto iscc_missing

echo [INFO] Found compiler:
echo "%ISCC%"

REM ==========================================
REM CHECK PYTHON
REM ==========================================

echo.
echo [INFO] Checking Python...

python --version >nul 2>&1
if errorlevel 1 goto python_missing

python -m PyInstaller --version >nul 2>&1
if errorlevel 1 goto pyinstaller_missing

REM ==========================================
REM STEP 1 - COPY BACKEND
REM ==========================================

echo.
echo [1/3] Copying backend...

copy /Y "%BACKEND%" "%UI%\library_register_backend.py" >nul
if errorlevel 1 goto copy_failed

echo [SUCCESS] Backend copied.

REM ==========================================
REM STEP 2 - BUILD EXECUTABLE
REM ==========================================

echo.
echo [2/3] Building librarY.exe using PyInstaller...

pushd "%UI%"
if errorlevel 1 goto directory_failed

python -m PyInstaller ^
    --clean ^
    --noconfirm ^
    --onefile ^
    --windowed ^
    --name librarY ^
    --icon="icons\app_icon.ico" ^
    --paths="." ^
    --hidden-import=library_register_backend ^
    --hidden-import=PIL._tkinter_finder ^
    --hidden-import=PIL.ImageTk ^
    --collect-all PIL ^
    --add-data "fonts;fonts" ^
    --add-data "icons;icons" ^
    library_register_gui.py

if errorlevel 1 goto pyinstaller_failed

popd

if not exist "%UI%\dist\librarY.exe" goto exe_missing

echo [SUCCESS] Executable created.

REM ==========================================
REM STEP 3 - COMPILE INNO SETUP INSTALLER
REM ==========================================

echo.
echo [3/3] Compiling installer...

if not exist "%OUTPUT%" mkdir "%OUTPUT%"

"%ISCC%" "%ISS%"
if errorlevel 1 goto installer_failed

echo.
echo ==========================================
echo          BUILD COMPLETED!
echo ==========================================
echo.
echo EXECUTABLE:
echo %UI%\dist\librarY.exe
echo.
echo INSTALLER:
echo %OUTPUT%\librarY_Setup.exe
echo.

if not exist "%OUTPUT%\librarY_Setup.exe" goto installer_output_missing

echo [SUCCESS] Installer verified.
echo.
pause
exit /b 0

REM ==========================================
REM ERROR HANDLERS
REM ==========================================

:backend_missing
echo [ERROR] Backend file not found:
echo %BACKEND%
goto error

:gui_missing
echo [ERROR] GUI file not found:
echo %UI%\library_register_gui.py
goto error

:icon_missing
echo [ERROR] Application icon not found:
echo %UI%\icons\app_icon.ico
goto error

:iss_missing
echo [ERROR] Inno Setup script not found:
echo %ISS%
goto error

:iscc_missing
echo [ERROR] Inno Setup Compiler not found.
echo Install Inno Setup 6 or 7.
goto error

:python_missing
echo [ERROR] Python is not installed or not available in PATH.
goto error

:pyinstaller_missing
echo [ERROR] PyInstaller is not installed.
echo Run: python -m pip install pyinstaller
goto error

:copy_failed
echo [ERROR] Backend copy failed.
goto error

:directory_failed
echo [ERROR] Could not access UI directory.
goto error

:pyinstaller_failed
popd
echo [ERROR] PyInstaller build failed.
goto error

:exe_missing
echo [ERROR] Executable was not generated.
goto error

:installer_failed
echo [ERROR] Inno Setup compilation failed.
goto error

:installer_output_missing
echo [ERROR] Installer EXE was not found at the expected location.
goto error

:error
echo.
echo ==========================================
echo             BUILD FAILED
echo ==========================================
echo.
pause
exit /b 1
