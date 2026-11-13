@echo off
chcp 936 >nul
title spacedesk 还原英文版
net session >nul 2>&1
if errorlevel 1 (
  echo.
  echo   [!] 需要管理员权限
  echo.
  echo   请关闭本窗口，右键本文件，选择“以管理员身份运行”。
  echo.
  pause
  exit /b 1
)
set "DST=C:\Program Files\datronicsoft\spacedesk"
set "BAK=%~dp0backup"
if not exist "%BAK%\spacedeskConsole.exe" (
  echo.
  echo   [!] 找不到备份文件 backup\spacedeskConsole.exe，无法还原。
  echo.
  pause
  exit /b 1
)
echo.
echo   正在关闭 spacedesk 界面进程...
taskkill /f /im spacedeskConsole.exe >nul 2>&1
taskkill /f /im spacedeskServiceTray.exe >nul 2>&1
timeout /t 1 >nul
echo   正在还原官方英文版...
copy /y "%BAK%\spacedeskConsole.exe" "%DST%" >nul
copy /y "%BAK%\spacedeskServiceTray.exe" "%DST%" >nul
if errorlevel 1 (
  echo.
  echo   [!] 还原失败，请确认以管理员身份运行。
  echo.
  pause
  exit /b 1
)
start "" "%DST%\spacedeskServiceTray.exe"
echo.
echo   ============================================
echo    已还原为官方英文版
echo   ============================================
echo.
pause
