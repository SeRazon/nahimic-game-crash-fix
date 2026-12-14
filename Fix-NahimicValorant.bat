@echo off
setlocal EnableExtensions
title Nahimic Valorant Fix

net session >nul 2>&1
if errorlevel 1 goto elevate
goto main

:elevate
echo.
echo 这个修复需要管理员权限。
echo 请在接下来的用户账户控制窗口里点「是」。
echo 如果没弹出来，看一下任务栏有没有闪烁的盾牌图标。
echo.
powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
echo.
echo 真正干活的是新弹出的黑色窗口。
echo 如果没有新窗口，请右键本文件，选择「以管理员身份运行」。
timeout /t 8 >nul
exit /b

:main
echo.
echo 正在处理，请不要关这个窗口。
echo 如果 Valorant 开着，这个脚本会把它关掉。
echo.

echo [1/5] 停止 Nahimic 服务和相关进程...
sc stop NahimicService >nul 2>&1
taskkill /F /IM Nahimic3.exe >nul 2>&1
taskkill /F /IM NahimicSvc64.exe >nul 2>&1
taskkill /F /IM NahimicSvc32.exe >nul 2>&1
taskkill /F /IM RiotClientCrashHandler.exe >nul 2>&1
taskkill /F /IM VALORANT.exe >nul 2>&1
taskkill /F /IM VALORANT-Win64-Shipping.exe >nul 2>&1
ping -n 3 127.0.0.1 >nul
echo       完成。

echo [2/5] 恢复 ProductInfo.dll ...
call :Restore "C:\ProgramData\A-Volute\A-Volute.Nahimic\Modules\Regular\x64"
call :Restore "C:\ProgramData\A-Volute\A-Volute.Nahimic\Modules\Scheduled"
call :Restore "C:\ProgramData\A-Volute\A-Volute.Nahimic\Modules\Scheduled\x64"

echo [3/5] 停用 SysAudioHook2 注入模块...
call :DisableHook "C:\ProgramData\A-Volute\A-Volute.Nahimic\Modules\Scheduled\SysAudioHook2DaemonModule.dll"
call :DisableHook "C:\ProgramData\A-Volute\A-Volute.Nahimic\Modules\Scheduled\x64\SysAudioHook2DaemonModule.dll"

echo [4/5] 写入游戏排除列表 BlackApps.dat ...
set "CFG=C:\ProgramData\A-Volute\A-Volute.Nahimic\Modules\Scheduled\Configurator"
if not exist "%CFG%" mkdir "%CFG%"
if not exist "%CFG%" (
    echo       找不到这个目录，这台电脑可能没按预期装 Nahimic：
    echo       %CFG%
    goto step5
)
(
echo VALORANT.exe
echo VALORANT-Win64-Shipping.exe
echo RiotClientServices.exe
echo Riot Client.exe
echo vgc.exe
echo vgk.sys
echo LeagueClient.exe
echo League of Legends.exe
echo EasyAntiCheat.exe
echo EasyAntiCheat_EOS.exe
echo BEService.exe
echo cs2.exe
echo r5apex.exe
echo r5apex_dx12.exe
echo FortniteClient-Win64-Shipping.exe
echo FortniteClient-Win64-Shipping_EAC.exe
echo FortniteClient-Win64-Shipping_BE.exe
echo DeadByDaylight-Win64-Shipping.exe
echo PUBG.exe
echo TslGame.exe
echo cod.exe
echo Overwatch.exe
echo Battle.net.exe
echo Steam.exe
) > "%CFG%\BlackApps.dat"
if errorlevel 1 (
    echo       FAILED 写入排除列表失败。
) else (
    echo       已写入 %CFG%\BlackApps.dat
)

:step5
echo [5/5] 禁用会把钩子装回来的计划任务，并重新启动服务...
call :DisableTask NahimicTask64
call :DisableTask NahimicTask32
call :DisableTask NahimicSvc64Run
call :DisableTask NahimicSvc32Run
sc start NahimicService >nul 2>&1
if errorlevel 1 (
    echo       NahimicService 没有启动。服务名不同，或上面的文件仍被占用。
) else (
    echo       NahimicService 已启动。
)

echo.
echo 处理结束。请先完全退出 Valorant，再重新打开。
echo 这只是阻止 Nahimic 往这些游戏里注入音频钩子，不能保证所有崩溃都消失。
echo 如果上面有 FAILED，把窗口文字发我。
echo.
pause
exit /b

:Restore
set "DIR=%~1"
if exist "%DIR%\ProductInfo.dll.disabled" (
    move /Y "%DIR%\ProductInfo.dll.disabled" "%DIR%\ProductInfo.dll" >nul
    if errorlevel 1 (
        echo       FAILED 恢复失败，文件可能被占用：%DIR%\ProductInfo.dll
    ) else (
        echo       已恢复 %DIR%\ProductInfo.dll
    )
) else if exist "%DIR%\ProductInfo.dll" (
    echo       已存在 %DIR%\ProductInfo.dll
) else (
    echo       跳过，目录或文件不存在：%DIR%
)
exit /b

:DisableHook
set "HOOK=%~1"
if exist "%HOOK%" (
    move /Y "%HOOK%" "%HOOK%.disabled" >nul
    if errorlevel 1 (
        echo       FAILED 改名失败，文件可能被占用：%HOOK%
    ) else (
        echo       已停用 %HOOK%
    )
) else if exist "%HOOK%.disabled" (
    echo       已经停用 %HOOK%
) else (
    echo       未找到 %HOOK%
)
exit /b

:DisableTask
schtasks /End /TN "%~1" >nul 2>&1
schtasks /Change /TN "%~1" /DISABLE >nul 2>&1
if not errorlevel 1 (
    echo       已禁用计划任务 %~1
    exit /b
)
schtasks /End /TN "\%~1" >nul 2>&1
schtasks /Change /TN "\%~1" /DISABLE >nul 2>&1
if not errorlevel 1 (
    echo       已禁用计划任务 \%~1
    exit /b
)
echo       未找到计划任务 %~1，可能本来就没有。
exit /b
