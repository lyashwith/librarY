
@echo off
setlocal EnableExtensions

title librarY - Automated Build

echo.
echo ==========================================
echo       librarY AUTOMATED BUILD
echo ==========================================
echo.

REM Repository root
set "ROOT=%~dp0"
set "UI=%ROOT%Program(py)\ui"
set "BACKEND=%ROOT%Program(py)\back\library_register_backend.py"
set "ISS=%ROOT%Inno_setup_installer_code\librarY.iss"
set "OUTPUT=%ROOT%Inno_setup_installer_code\Output"

REM Check required files
if not exist "%BACKEND%" (
    echo [ERROR] Backend file not found:
    echo %BACKEND%
    goto :error
)

if not exist "%UI%\library_register_gui.py" (
    echo [ERROR] GUI file not found.
    goto :error
)

if not exist "%ISS%" (
    echo [ERROR] Inno Setup script not found.
    goto :error
)

REM Find Inno Setup Compiler
set "ISCC="

if exist "%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe" (
    set "ISCC=%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe"
)

if not defined ISCC if exist "%ProgramFiles%\Inno Setup 6\ISCC.exe" (
    set "ISCC=%ProgramFiles%\Inno Setup 6\ISCC.exe"
)

if not defined ISCC (
    for /f "delims=" %%I in ('where ISCC.exe 2^>nul') do (
        if not defined ISCC set "ISCC=%%I"
    )
)

if not defined ISCC (
    echo [ERROR] Inno Setup Compiler not found.
    echo Install Inno Setup 6 or add ISCC.exe to PATH.
    goto :error
)

REM Step 1 - Copy backend
echo.
echo [1/3] Copying backend...

copy /Y "%BACKEND%" "%UI%\library_register_backend.py" >nul

if errorlevel 1 (
    echo [ERROR] Backend copy failed.
    goto :error
)

echo Backend copied successfully.

REM Step 2 - Build executable
echo.
echo [2/3] Building librarY.exe using PyInstaller...

pushd "%UI%"

python -m PyInstaller ^
    --clean ^
    --noconfirm ^
    --onefile ^
    --windowed ^
    --name librarY ^
    --icon="icons/app_icon.ico" ^
    --paths="." ^
    --hidden-import=library_register_backend ^
    --hidden-import=PIL._tkinter_finder ^
    --hidden-import=PIL.ImageTk ^
    --collect-all PIL ^
    --add-data "fonts;fonts" ^
    --add-data "icons;icons" ^
    library_register_gui.py

if errorlevel 1 (
    popd
    echo [ERROR] PyInstaller build failed.
    goto :error
)

popd

if not exist "%UI%\dist\librarY.exe" (
    echo [ERROR] Executable was not generated.
    goto :error
)

echo Executable created successfully.

REM Step 3 - Compile installer
echo.
echo [3/3] Compiling Inno Setup installer...

if not exist "%OUTPUT%" mkdir "%OUTPUT%"

"%ISCC%" "%ISS%"

if errorlevel 1 (
    echo [ERROR] Inno Setup compilation failed.
    goto :error
)

echo.
echo ==========================================
echo          BUILD COMPLETED!
echo ==========================================
echo.
echo EXE:
echo %UI%\dist\librarY.exe
echo.
echo INSTALLER:
echo %OUTPUT%\librarY_Setup.exe
echo.

pause
exit /b 0

:error
echo.
echo ==========================================
echo             BUILD FAILED
echo ==========================================
echo.
pause
exit /b 1
