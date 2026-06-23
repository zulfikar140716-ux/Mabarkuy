@echo off
title Mabarkuy Dev Suite Starter
echo ===================================================
echo           MABARKUY DEV SUITE STARTER
echo ===================================================
echo.
echo [1/3] Membuka Backend API Server (Port 8080)...
start "Mabarkuy API Server" cmd /k "php spark serve --host 127.0.0.1 --port 8080"

echo [2/3] Membuka WebSocket Chat Server (Port 8081)...
start "Mabarkuy WebSocket Server" cmd /k "php spark websocket:serve"

echo [3/3] Membuka DevTunnel tidy-book-l3v7tvj...
start "DevTunnel Host" cmd /k "devtunnel.exe host tidy-book-l3v7tvj"

echo.
echo ===================================================
echo  Semua server telah dijalankan di jendela terpisah!
echo  Pastikan XAMPP MySQL Anda sudah aktif.
echo ===================================================
echo.
pause
