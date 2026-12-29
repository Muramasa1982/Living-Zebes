@echo off
rem Adds the cinematics, boss intros and 30-240 FPS choice to Super Metroid: Rebirth. It does not touch the game's own files.
cd /d "%~dp0"
if not exist "SuperMetroidRebirth.exe" (
  echo Put these files in the folder that holds SuperMetroidRebirth.exe, then try again.
  pause
  exit /b 1
)
if not exist "fluido.gd" goto manca
if not exist "cinema.gd" goto manca
if not exist "sipario.gd" goto manca
if not exist "dettaglio.gdshader" goto manca
if not exist "pieghe.png" goto manca
if not exist "apertura.gd" goto manca
if not exist "boss\boss.json" goto manca
if not exist "film\film.json" goto manca
findstr /c:"Fluido=" override.cfg >nul 2>nul
if not errorlevel 1 goto cinema
>>override.cfg echo.
>>override.cfg echo [autoload]
>>override.cfg echo.
>>override.cfg echo Fluido="*res://fluido.gd"
:cinema
findstr /c:"Cinema=" override.cfg >nul 2>nul
if not errorlevel 1 goto sipario
>>override.cfg echo.
>>override.cfg echo [autoload]
>>override.cfg echo.
>>override.cfg echo Cinema="*res://cinema.gd"
:sipario
findstr /c:"Sipario=" override.cfg >nul 2>nul
if not errorlevel 1 goto apertura
>>override.cfg echo.
>>override.cfg echo [autoload]
>>override.cfg echo.
>>override.cfg echo Sipario="*res://sipario.gd"
:apertura
findstr /c:"Apertura=" override.cfg >nul 2>nul
if not errorlevel 1 goto fatto
>>override.cfg echo.
>>override.cfg echo [autoload]
>>override.cfg echo.
>>override.cfg echo Apertura="*res://apertura.gd"
:fatto
echo Done. Start the game as always. In the game, F9 changes the frame rate from 30 to 240.
pause
exit /b 0
:manca
echo Some files are missing: extract the whole zip into this folder.
pause
exit /b 1
