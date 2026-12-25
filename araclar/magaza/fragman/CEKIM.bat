@echo off
rem Ates Hatti fragman cekimi. "is" klasorundeki her .txt bir cekim listesidir (satir: AD ve oyunun secenekleri).
rem Oyun sahneleri sirayla oynar, "cikis" klasorune kaydeder. DURDUR.txt gelince ya da 5 saat dolunca kendi kapanir.
title Ates Hatti fragman cekimi
cd /d "%~dp0"
if exist paket.zip (echo Oyun aciliyor, bir dakika surer... & tar -xf paket.zip && del paket.zip)
if not exist girdi mkdir girdi
if not exist is mkdir is
if not exist cikis mkdir cikis
if exist DURDUR.txt del DURDUR.txt
set /a tur=0
:don
if exist DURDUR.txt goto son
for %%F in (is\*.txt) do call :liste "%%F" %%~nF
set /a tur+=1
if %tur% gtr 9000 goto son
timeout /t 2 /nobreak >nul
goto don
:liste
if exist gecici rmdir /s /q gecici
mkdir gecici
move /y %1 gecici.txt >nul
for /f "usebackq tokens=1,*" %%A in ("gecici.txt") do (
  echo %%A
  start "" /wait /belownormal AtesHatti.exe --disable-vsync --log-file gecici\%%A.log %%B
)
tar -cf cikis\%2.yaz -C gecici .
move /y cikis\%2.yaz cikis\%2.tar >nul
exit /b
:son
del DURDUR.txt
exit
