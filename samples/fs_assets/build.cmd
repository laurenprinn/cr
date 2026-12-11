@echo off
rem Builds the guest and the "before" host with MSVC 14.44, which still ships
rem <experimental/filesystem>, and the "after" host with MSVC 14.52, which
rem removed it, so cr.h has to use std::filesystem there.
rem
rem Requires both toolsets installed side by side (VS 2026 with the
rem "MSVC v14.44" component). vcvars64.bat is located with vswhere.
setlocal
cd /d "%~dp0"
if not exist out mkdir out

set "VSWHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
set "PATH=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer;%PATH%"
for /f "usebackq delims=" %%i in (`"%VSWHERE%" -latest -prerelease -products * -property installationPath`) do set "VSDIR=%%i"
set "VCVARS=%VSDIR%\VC\Auxiliary\Build\vcvars64.bat"
if not exist "%VCVARS%" (
    echo vcvars64.bat not found
    exit /b 1
)

set "COMMON=/nologo /EHsc /MD /Zi /std:c++17"

cmd /c ""%VCVARS%" -vcvars_ver=14.44 >nul && cl %COMMON% /LD fs_assets_guest.cpp /Fe:out\fs_assets_guest.dll /Fo:out\fs_assets_guest.obj /Fd:out\fs_assets_guest_vc.pdb /link /PDB:out\fs_assets_guest.pdb" || exit /b 1
cmd /c ""%VCVARS%" -vcvars_ver=14.44 >nul && cl %COMMON% fs_assets_host.cpp /Fe:out\host_before_upgrade.exe /Fo:out\host_before_upgrade.obj /Fd:out\host_before_vc.pdb" || exit /b 1
cmd /c ""%VCVARS%" -vcvars_ver=14.52 >nul && cl %COMMON% fs_assets_host.cpp /Fe:out\host_after_upgrade.exe /Fo:out\host_after_upgrade.obj /Fd:out\host_after_vc.pdb" || exit /b 1
