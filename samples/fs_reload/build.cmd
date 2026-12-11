@echo off
rem Build the guest once, and the host twice: once the way it was built before
rem the upgrade (C++14, so cr.h uses std::experimental::filesystem) and once
rem after the upgrade (C++17 on MSVC 14.14+, so cr.h uses std::filesystem).
rem Run from a "x64 Native Tools Command Prompt for VS".
setlocal
cd /d "%~dp0"
if not exist out mkdir out

cl /nologo /EHsc /MD /Zi /std:c++14 /LD fs_reload_guest.cpp /Fe:out\fs_reload_guest.dll /Fo:out\fs_reload_guest.obj /Fd:out\fs_reload_guest_vc.pdb /link /PDB:out\fs_reload_guest.pdb || exit /b 1
cl /nologo /EHsc /MD /std:c++14 fs_reload_host.cpp /Fe:out\host_before_upgrade.exe /Fo:out\host_before_upgrade.obj || exit /b 1
cl /nologo /EHsc /MD /std:c++17 fs_reload_host.cpp /Fe:out\host_after_upgrade.exe /Fo:out\host_after_upgrade.obj || exit /b 1
