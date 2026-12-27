@echo off
title Wildbrew
set "G=%ProgramFiles(x86)%\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe"
if exist "%G%" goto found
for /f "tokens=2,*" %%a in ('reg query "HKCU\Software\Valve\Steam" /v SteamPath 2^>nul ^| find "SteamPath"') do set "G=%%b\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe"
if exist "%G%" goto found
for %%d in (C D E F G) do for %%p in ("SteamLibrary" "Steam" "Games\Steam" "Games\SteamLibrary") do if exist "%%d:\%%~p\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe" set "G=%%d:\%%~p\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe"
if exist "%G%" goto found
echo Godot was not found. Install "Godot Engine" from Steam (it is free), then run this again.
echo If it is installed somewhere unusual, open project.godot with it and press F5.
pause
exit /b 1
:found
cd /d "%~dp0"
if exist ".godot\imported" goto play
echo Preparing the game. This happens once and takes a minute or two...
"%G%" --headless --path . --import >nul 2>&1
:play
if "%~1"=="check" exit /b 0
start "" "%G%" --path .