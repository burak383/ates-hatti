@echo off
rem Ates Hatti test botu, 2 OYUNCU: iki bot ayni anda oynar (co-op testi).
rem 4 kat hizli, pencerede, sessiz. Bitince rapor tarayicida acilir.
rem Rapor: test_raporu klasoru. Durdurmak icin Select ya da Esc.
cd /d "%~dp0"
start "" "AtesHatti.exe" -- --test-botu --iki-oyuncu --windowed --hiz 4 --sessiz
