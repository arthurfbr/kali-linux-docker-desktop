@echo off
cd /d "%~dp0"
echo Verificando container Kali Linux (kali-desec)...
docker compose start >nul 2>&1

if exist "C:\Program Files\WSL\msrdc.exe" (
    echo Abrindo Kali com redimensionamento dinamico real ^(msrdc.exe^)...
    start "" "C:\Program Files\WSL\msrdc.exe" "%~dp0Kali-Desec.rdp"
) else (
    echo Abrindo Kali via mstsc.exe...
    start "" mstsc.exe "%~dp0Kali-Desec.rdp"
)
