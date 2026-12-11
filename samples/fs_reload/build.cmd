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
cl /nologo /EHsc /MD /Zi /std:c++14 /LD fs_reload_guest.cpp /Fe:out\fs_reload_guest.dll /Fo:out\fs_reload_guest.obj /Fd:out\fs_reload_guest_vc.pdb /link /PDB:out\fs_reload_guest.pdb || exit /b 1
if not "%~1"=="" exit /b 0

:host
if not exist out mkdir out
cl /nologo /EHsc /MD /std:c++14 fs_reload_host.cpp /Fe:out\fs_reload_host.exe /Fo:out\fs_reload_host.obj || exit /b 1
exit /b 0
