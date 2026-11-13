@echo off
chcp 936 >nul
title spacedesk 简体中文补丁 2.2.35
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
echo.
echo   ============================================
echo     spacedesk 驱动控制台 - 简体中文补丁
echo     适用版本：spacedesk Driver 2.2.35
echo   ============================================
echo.
echo   即将关闭 spacedesk 界面并替换为中文版本。
echo   原始英文版会自动备份，可随时还原。
echo.
echo   按任意键继续，或关闭窗口取消...
pause >nul
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\install.ps1"
if errorlevel 1 (
  echo.
  echo   [!] 汉化失败，请查看上方错误信息。
  echo.
  pause
  exit /b 1
)
echo.
echo   ============================================
echo    汉化完成，打开 spacedesk 控制台即为中文
echo   ============================================
echo.
pause
