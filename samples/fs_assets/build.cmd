@echo off
rem Run from an x64 MSVC developer command prompt.
setlocal
cd /d "%~dp0"
if "%~1"=="" goto guest
if /i "%~1"=="guest" goto guest
if /i "%~1"=="host" goto host
echo Usage: build.cmd [guest^|host] >&2
exit /b 1

:guest
if not exist out mkdir out
cl /nologo /EHsc /MD /Zi /std:c++17 /LD fs_assets_guest.cpp /Fe:out\fs_assets_guest.dll /Fo:out\fs_assets_guest.obj /Fd:out\fs_assets_guest_vc.pdb /link /PDB:out\fs_assets_guest.pdb || exit /b 1
if not "%~1"=="" exit /b 0

:host
if not exist out mkdir out
cl /nologo /EHsc /MD /Zi /std:c++17 fs_assets_host.cpp /Fe:out\fs_assets_host.exe /Fo:out\fs_assets_host.obj /Fd:out\fs_assets_host_vc.pdb || exit /b 1
exit /b 0
