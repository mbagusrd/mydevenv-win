@echo off
setlocal enabledelayedexpansion
cd /d "%~dp0"
title MyDevEnv-Win - Control Panel

:main_menu
cls
echo =======================================================
echo          MyDevEnv-Win - Portable Dev Control Panel
echo =======================================================
echo.

:: Cek status service
set "STATUS_NGINX=[OFF]"
set "STATUS_MARIADB=[OFF]"
set "STATUS_PHP=[OFF]"

tasklist /fi "imagename eq nginx.exe" 2>nul | find /i "nginx.exe" >nul && set "STATUS_NGINX=[ON]"
tasklist /fi "imagename eq mysqld.exe" 2>nul | find /i "mysqld.exe" >nul && set "STATUS_MARIADB=[ON]"
tasklist /fi "imagename eq php-cgi.exe" 2>nul | find /i "php-cgi.exe" >nul && set "STATUS_PHP=[ON]"

set "CURRENT_PHP=8.4"
if exist ".env" (
    for /f "usebackq tokens=1,2 delims==" %%A in (".env") do (
        if "%%A"=="DEFAULT_PHP_VERSION" set "CURRENT_PHP=%%B"
    )
)

echo Status Services:
echo   Nginx   : %STATUS_NGINX% (Port 80, 8056, 8074, 8082, 8083, 8084)
echo   MariaDB : %STATUS_MARIADB% (Port 3306)
echo   PHP-CGI : %STATUS_PHP% (Default Port 80: PHP %CURRENT_PHP%)
echo.
echo -------------------------------------------------------
echo  [1] Start All Services (Background)
echo  [2] Stop All Services
echo  [3] Restart All Services
echo  [4] Switch Default PHP Version (Port 80)
echo  [5] Open Dev Terminal (cmd.bat with PATH)
echo  [6] Open Web in Browser (http://localhost)
echo  [7] Install / Re-install Dependencies (install.bat)
echo  [8] Check Status Details
echo  [9] Manage User PATH (Add/Remove from Windows PATH)
echo  [A] Manage PHP Domain Aliases (e.g. php5.local)
echo  [0] Exit
echo -------------------------------------------------------
set "CHOICE="
set /p "CHOICE=Pilih menu [0-9, A]: "

if "%CHOICE%"=="1" goto :action_start
if "%CHOICE%"=="2" goto :action_stop
if "%CHOICE%"=="3" goto :action_restart
if "%CHOICE%"=="4" goto :submenu_switch_php
if "%CHOICE%"=="5" goto :action_terminal
if "%CHOICE%"=="6" goto :action_browser
if "%CHOICE%"=="7" goto :action_install
if "%CHOICE%"=="8" goto :action_status
if "%CHOICE%"=="9" goto :submenu_path
if /i "%CHOICE%"=="A" goto :submenu_domain_alias
if "%CHOICE%"=="0" goto :action_exit

echo Pilihan tidak valid.
timeout /t 2 >nul
goto :main_menu

:action_start
echo.
echo Menjalankan services di background...
call start.bat --silent
timeout /t 2 >nul
goto :main_menu

:action_stop
echo.
echo Menghentikan seluruh services...
call stop.bat
timeout /t 1 >nul
goto :main_menu

:action_restart
echo.
echo Me-restart services...
call stop.bat
timeout /t 1 >nul
call start.bat --silent
timeout /t 2 >nul
goto :main_menu

:submenu_switch_php
cls
echo =======================================================
echo              Switch Default PHP Version
echo =======================================================
echo.
echo PHP aktif saat ini pada Port 80: PHP %CURRENT_PHP%
echo.
echo  [1] PHP 5.6 (Port 9056)
echo  [2] PHP 7.4 (Port 9074)
echo  [3] PHP 8.2 (Port 9082)
echo  [4] PHP 8.3 (Port 9083)
echo  [5] PHP 8.4 (Port 9084)
echo  [0] Kembali ke Menu Utama
echo -------------------------------------------------------
set "PHP_CHOICE="
set /p "PHP_CHOICE=Pilih versi [0-5]: "

if "%PHP_CHOICE%"=="0" goto :main_menu

set "NEW_VER="
set "NEW_PORT="
if "%PHP_CHOICE%"=="1" (set "NEW_VER=5.6" & set "NEW_PORT=9056")
if "%PHP_CHOICE%"=="2" (set "NEW_VER=7.4" & set "NEW_PORT=9074")
if "%PHP_CHOICE%"=="3" (set "NEW_VER=8.2" & set "NEW_PORT=9082")
if "%PHP_CHOICE%"=="4" (set "NEW_VER=8.3" & set "NEW_PORT=9083")
if "%PHP_CHOICE%"=="5" (set "NEW_VER=8.4" & set "NEW_PORT=9084")

if "%NEW_VER%"=="" (
    echo Pilihan tidak valid.
    timeout /t 2 >nul
    goto :submenu_switch_php
)

if exist "bin\nginx\conf" (
    echo fastcgi_pass 127.0.0.1:%NEW_PORT%; > "bin\nginx\conf\default_php.conf"
)
powershell -Command "if (Test-Path '.env') { (Get-Content '.env') -replace '^DEFAULT_PHP_VERSION=.*', 'DEFAULT_PHP_VERSION=%NEW_VER%' | Set-Content '.env' }"

tasklist /fi "imagename eq nginx.exe" 2>nul | find /i "nginx.exe" >nul
if %ERRORLEVEL% equ 0 (
    pushd "bin\nginx"
    nginx.exe -p "%~dp0bin\nginx" -s reload
    popd
)

echo.
echo [OK] Default PHP diubah ke PHP %NEW_VER%!
timeout /t 2 >nul
goto :main_menu

:action_terminal
start "" cmd.exe /c "cmd.bat"
goto :main_menu

:action_browser
start http://localhost
goto :main_menu

:action_install
cls
echo =======================================================
echo          Install / Re-install Dependencies
echo =======================================================
echo.
echo Menu ini akan menjalankan installer untuk mengunduh
echo dan mengekstrak komponen jika belum lengkap.
echo.
echo  [1] Lanjutkan Instalasi
echo  [0] Batal / Kembali ke Menu Utama
echo -------------------------------------------------------
set "INS_CHOICE="
set /p "INS_CHOICE=Pilih [0/1]: "
if "%INS_CHOICE%"=="1" (
    call install.bat
    goto :main_menu
)
goto :main_menu

:action_status
cls
echo =======================================================
echo                 Detail Status Process
echo =======================================================
echo.
echo [Process List]
tasklist | findstr /i "nginx mysqld php-cgi"
if %ERRORLEVEL% neq 0 echo Tidak ada process aktif.
echo.
echo [Listening Ports]
netstat -ano | findstr /i "LISTENING" | findstr /r ":80 :8056 :8074 :8082 :8083 :8084 :3306 :9056 :9074 :9082 :9083 :9084"
echo.
pause
goto :main_menu

:submenu_path
cls
echo =======================================================
echo            Manage Windows User PATH
echo =======================================================
echo.
echo Menambahkan folder project dan MariaDB ke User PATH
echo agar 'php', 'composer', dan 'mysql' bisa langsung
echo dipanggil di Command Prompt / PowerShell manapun.
echo.
echo  [1] Tambahkan ke User PATH (Permanent)
echo  [2] Hapus dari User PATH
echo  [0] Kembali ke Menu Utama
echo -------------------------------------------------------
set "PATH_OPT="
set /p "PATH_OPT=Pilih menu [0-2]: "

if "%PATH_OPT%"=="0" goto :main_menu

if "%PATH_OPT%"=="1" (
    powershell -NoProfile -Command ^
        "$root = (Get-Item -Path '%~dp0').FullName.TrimEnd('\');" ^
        "$mysql = Join-Path $root 'bin\mariadb\bin';" ^
        "$old = [Environment]::GetEnvironmentVariable('Path', 'User');" ^
        "$parts = @($old -split ';' | Where-Object { $_ -ne '' -and $_ -ne $root -and $_ -ne $mysql });" ^
        "$new = ($parts + @($root, $mysql)) -join ';';" ^
        "[Environment]::SetEnvironmentVariable('Path', $new, 'User');"
    echo.
    echo [OK] Berhasil ditambahkan ke User PATH!
    echo Catatan: Buka jendela CMD/PowerShell baru agar efek terasa.
    pause
    goto :main_menu
)

if "%PATH_OPT%"=="2" (
    powershell -NoProfile -Command ^
        "$root = (Get-Item -Path '%~dp0').FullName.TrimEnd('\');" ^
        "$mysql = Join-Path $root 'bin\mariadb\bin';" ^
        "$old = [Environment]::GetEnvironmentVariable('Path', 'User');" ^
        "$parts = @($old -split ';' | Where-Object { $_ -ne '' -and $_ -ne $root -and $_ -ne $mysql });" ^
        "$new = $parts -join ';';" ^
        "[Environment]::SetEnvironmentVariable('Path', $new, 'User');"
    echo.
    echo [OK] Berhasil dihapus dari User PATH!
    pause
    goto :main_menu
)

echo Pilihan tidak valid.
timeout /t 2 >nul
goto :submenu_path

:submenu_domain_alias
cls
echo =======================================================
echo           Manage PHP Domain Aliases (Port 80)
echo =======================================================
echo.
echo  [1] Tambah / Update Domain Alias (contoh: php5.local)
echo  [2] Hapus Domain Alias
echo  [3] Lihat Daftar Domain Alias
echo  [0] Kembali ke Menu Utama
echo -------------------------------------------------------
set "ALIAS_OPT="
set /p "ALIAS_OPT=Pilih menu [0-3]: "

if "%ALIAS_OPT%"=="0" goto :main_menu
if "%ALIAS_OPT%"=="1" goto :alias_add
if "%ALIAS_OPT%"=="2" goto :alias_remove
if "%ALIAS_OPT%"=="3" goto :alias_list

echo Pilihan tidak valid.
timeout /t 2 >nul
goto :submenu_domain_alias

:alias_add
echo.
set "ALIAS_DOMAIN="
set /p "ALIAS_DOMAIN=Masukkan nama domain (contoh: php5.local): "
if "%ALIAS_DOMAIN%"=="" (
    echo [ERROR] Nama domain tidak boleh kosong!
    pause
    goto :submenu_domain_alias
)

echo.
echo Pilih versi PHP untuk %ALIAS_DOMAIN%:
echo  [1] PHP 5.6 (Port 9056)
echo  [2] PHP 7.4 (Port 9074)
echo  [3] PHP 8.2 (Port 9082)
echo  [4] PHP 8.3 (Port 9083)
echo  [5] PHP 8.4 (Port 9084)
set "PHP_CHOICE="
set /p "PHP_CHOICE=Pilih versi PHP [1-5]: "

set "ALIAS_VER="
set "ALIAS_PORT="
if "%PHP_CHOICE%"=="1" ( set "ALIAS_VER=5.6" & set "ALIAS_PORT=9056" )
if "%PHP_CHOICE%"=="2" ( set "ALIAS_VER=7.4" & set "ALIAS_PORT=9074" )
if "%PHP_CHOICE%"=="3" ( set "ALIAS_VER=8.2" & set "ALIAS_PORT=9082" )
if "%PHP_CHOICE%"=="4" ( set "ALIAS_VER=8.3" & set "ALIAS_PORT=9083" )
if "%PHP_CHOICE%"=="5" ( set "ALIAS_VER=8.4" & set "ALIAS_PORT=9084" )

if "%ALIAS_PORT%"=="" (
    echo [ERROR] Pilihan versi PHP tidak valid!
    pause
    goto :submenu_domain_alias
)

set "BASE_DIR=%~dp0"
powershell -NoProfile -Command ^
    "$aliasDir = Join-Path $env:BASE_DIR 'bin\nginx\conf\aliases';" ^
    "if (-not (Test-Path $aliasDir)) { New-Item -ItemType Directory -Path $aliasDir -Force | Out-Null };" ^
    "$confPath = Join-Path $aliasDir ($env:ALIAS_DOMAIN + '.conf');" ^
    "$nginxConf = Get-Content (Join-Path $env:BASE_DIR 'bin\nginx\conf\nginx.conf') -Raw;" ^
    "if ($nginxConf -match '(?ms)(server\s*\{\s*listen\s+8084;.*?127\.0\.0\.1:9084;.*?^\s{0,4}\})') {" ^
    "    $block = $matches[1] -replace 'listen\s+8084;', 'listen       80;' -replace 'server_name\s+localhost;', ('server_name  ' + $env:ALIAS_DOMAIN + ';') -replace '127\.0\.0\.1:9084', ('127.0.0.1:' + $env:ALIAS_PORT);" ^
    "    Set-Content -Path $confPath -Value $block -Encoding ASCII;" ^
    "} else { Write-Error 'Template server block 8084 tidak ditemukan di nginx.conf'; exit 1 };" ^
    "$hosts = Join-Path $env:SystemRoot 'System32\drivers\etc\hosts';" ^
    "$content = Get-Content $hosts -ErrorAction SilentlyContinue;" ^
    "$pattern = '(?i)^\s*127\.0\.0\.1\s+' + [regex]::Escape($env:ALIAS_DOMAIN) + '(\s|$)';" ^
    "if (-not ($content -match $pattern)) {" ^
    "    $cmd = 'Add-Content -Path ''' + $hosts + ''' -Value \"`r`n127.0.0.1 ' + $env:ALIAS_DOMAIN + '\" -Encoding ASCII';" ^
    "    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator);" ^
    "    if ($isAdmin) { Invoke-Expression $cmd } else { Start-Process powershell -Verb RunAs -Wait -ArgumentList '-NoProfile','-Command',$cmd }" ^
    "}"

if %ERRORLEVEL% neq 0 (
    echo [ERROR] Gagal membuat domain alias!
    pause
    goto :submenu_domain_alias
)

tasklist /fi "imagename eq nginx.exe" | find /i "nginx.exe" >nul 2>&1
if %ERRORLEVEL% equ 0 (
    pushd "bin\nginx"
    nginx.exe -p "%~dp0bin\nginx" -s reload
    popd
)

echo.
echo [OK] Domain alias http://%ALIAS_DOMAIN% (PHP %ALIAS_VER%) berhasil dibuat!
pause
goto :submenu_domain_alias

:alias_remove
echo.
set "ALIAS_DOMAIN="
set /p "ALIAS_DOMAIN=Masukkan nama domain yang ingin dihapus: "
if "%ALIAS_DOMAIN%"=="" goto :submenu_domain_alias

set "BASE_DIR=%~dp0"
powershell -NoProfile -Command ^
    "$confPath = Join-Path $env:BASE_DIR ('bin\nginx\conf\aliases\' + $env:ALIAS_DOMAIN + '.conf');" ^
    "if (Test-Path $confPath) { Remove-Item $confPath -Force };" ^
    "$hosts = Join-Path $env:SystemRoot 'System32\drivers\etc\hosts';" ^
    "$pattern = '(?i)^\s*127\.0\.0\.1\s+' + [regex]::Escape($env:ALIAS_DOMAIN) + '(\s|$)';" ^
    "$cmd = '$c = Get-Content ''' + $hosts + ''' | Where-Object { $_ -notmatch ''' + $pattern + ''' }; Set-Content -Path ''' + $hosts + ''' -Value $c -Encoding ASCII';" ^
    "$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator);" ^
    "if ($isAdmin) { Invoke-Expression $cmd } else { Start-Process powershell -Verb RunAs -Wait -ArgumentList '-NoProfile','-Command',$cmd }"

tasklist /fi "imagename eq nginx.exe" | find /i "nginx.exe" >nul 2>&1
if %ERRORLEVEL% equ 0 (
    pushd "bin\nginx"
    nginx.exe -p "%~dp0bin\nginx" -s reload
    popd
)

echo.
echo [OK] Domain alias %ALIAS_DOMAIN% berhasil dihapus!
pause
goto :submenu_domain_alias

:alias_list
echo.
echo Daftar Domain Alias aktif:
echo -------------------------------------------------------
powershell -NoProfile -Command ^
    "$aliasDir = Join-Path '%~dp0' 'bin\nginx\conf\aliases';" ^
    "if (-not (Test-Path $aliasDir)) { Write-Host 'Belum ada domain alias.'; exit 0 };" ^
    "$files = Get-ChildItem -Path $aliasDir -Filter '*.conf';" ^
    "if ($files.Count -eq 0) { Write-Host 'Belum ada domain alias.' } else {" ^
    "    foreach ($f in $files) {" ^
    "        $raw = Get-Content $f.FullName -Raw;" ^
    "        $port = if ($raw -match '127\.0\.0\.1:(\d+)') { $matches[1] } else { '?' };" ^
    "        $ver = switch ($port) { '9056' {'5.6'} '9074' {'7.4'} '9082' {'8.2'} '9083' {'8.3'} '9084' {'8.4'} default {'?'} };" ^
    "        Write-Host ('  - http://' + $f.BaseName + '  ->  PHP ' + $ver + ' (Port ' + $port + ')');" ^
    "    }" ^
    "}"
echo.
pause
goto :submenu_domain_alias

:action_exit
exit /b 0
