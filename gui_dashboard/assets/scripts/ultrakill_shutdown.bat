@echo off
setlocal EnableExtensions
chcp 65001 >nul
title HWcontrol // ULTRAKILL - FINAL DIAGNOSTIC
color 0C
cls
echo ============================================================
echo              HWCONTROL // FINAL DIAGNOSTIC
echo ============================================================
echo.
call :log "WARNING: SHUTDOWN REQUEST ACCEPTED"
call :log "DIAGNOSTIC SESSION INITIALIZED"
call :log "PLATFORM IDENTIFIED: WINDOWS"
call :log "PROCESS: HWCONTROL DASHBOARD"
call :log "EXIT MODE: GRACEFUL"
call :log "FLUTTER UI: DISPOSAL REQUESTED"
call :log "WINDOW EVENT LOOP: TERMINATING"
call :log "TELEMETRY POLLING: STOPPING"
call :log "BRIDGE CLIENT SESSION: CLOSING"
call :log "LOCAL IPC SOCKET: DISCONNECTING"
call :log "OPTIONAL AI WORKER: TERMINATION REQUESTED"
call :log "AUDIO SERVICE: RELEASE REQUESTED"
call :log "PENDING UI OPERATIONS: DRAINING"
call :log "USER CONFIGURATION: LAST SAVED STATE PRESERVED"
call :log "BACKGROUND TASKS: CANCELLATION REQUESTED"
call :log "RESOURCE CLEANUP: IN PROGRESS"
call :log "GUI PROCESS: EXITING"
call :log "CONTROL INTERFACE: UNAVAILABLE"
call :log "MONITORING CLIENT: OFFLINE"
call :log "FINAL DIAGNOSTIC: COMPLETE"
echo.
call :log "I DON'T WANT TO DIE."
call :log "I DON'T WANT TO DIE."
call :log "I DON'T WANT TO DIE."
echo.
call :log "-!- SHUTDOWN COMPLETE -!-"
timeout /t 2 /nobreak >nul
exit /b 0

:log
echo [%TIME%] %~1
timeout /t 1 /nobreak >nul
exit /b 0
