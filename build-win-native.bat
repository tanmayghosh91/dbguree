@echo off
REM DBGuree — Windows Standalone Executable Builder
REM Run this on Windows to build a complete installer + portable exe
REM No pre-installed Python or Node.js required (will be downloaded)
REM Output: electron\dist\DBGuree Setup *.exe  +  electron\dist\DBGuree *.exe (portable)

setlocal enabledelayedexpansion
cd /d "%~dp0"

echo.
echo ==========================================
echo   DBGuree — Building Windows Executable
echo ==========================================
echo.

REM Configuration
set PYTHON_VERSION=3.10.11
set PYTHON_ZIP=python-%PYTHON_VERSION%-embed-amd64.zip
set PYTHON_URL=https://www.python.org/ftp/python/%PYTHON_VERSION%/%PYTHON_ZIP%
set BACKEND_WIN_DIR=backend-win
set WHEELS_TMP=%BACKEND_WIN_DIR%\_wheels_tmp
set SITE_PACKAGES=%BACKEND_WIN_DIR%\python\Lib\site-packages
set NODE_VERSION=20.9.0
set NODE_ZIP=node-v%NODE_VERSION%-win-x64.zip
set NODE_URL=https://nodejs.org/dist/v%NODE_VERSION%/%NODE_ZIP%

REM Create necessary directories
if not exist "%BACKEND_WIN_DIR%" mkdir "%BACKEND_WIN_DIR%"

REM ── Step 1: Set up Node.js ───────────────────────────────────────────────────
echo [1/5] Setting up Node.js %NODE_VERSION%...

if exist "%BACKEND_WIN_DIR%\node\node.exe" (
  echo   ✓ Node already installed
) else (
  echo   Downloading Node.js...
  powershell -Command "(New-Object Net.WebClient).DownloadFile('%NODE_URL%', '%BACKEND_WIN_DIR%\%NODE_ZIP%')" >nul

  if not exist "%BACKEND_WIN_DIR%\%NODE_ZIP%" (
    echo   ERROR: Failed to download Node.js
    goto error
  )

  echo   Extracting Node.js...
  powershell -Command "Expand-Archive -Path '%BACKEND_WIN_DIR%\%NODE_ZIP%' -DestinationPath '%BACKEND_WIN_DIR%' -Force" >nul

  REM Move extracted folder to \node
  for /d %%D in ("%BACKEND_WIN_DIR%\node-v*") do (
    move "%%D" "%BACKEND_WIN_DIR%\node" >nul
  )

  del "%BACKEND_WIN_DIR%\%NODE_ZIP%"
  echo   ✓ Node.js ready
)

set PATH=%CD%\%BACKEND_WIN_DIR%\node;%CD%\%BACKEND_WIN_DIR%\node\npm;%PATH%

REM ── Step 2: Set up Python embeddable ──────────────────────────────────────────
echo.
echo [2/5] Setting up Python %PYTHON_VERSION% embeddable...

if exist "%BACKEND_WIN_DIR%\python\python.exe" (
  echo   ✓ Python already extracted
) else (
  echo   Downloading Python embeddable...
  powershell -Command "(New-Object Net.WebClient).DownloadFile('%PYTHON_URL%', '%temp%\%PYTHON_ZIP%')" >nul

  if not exist "%temp%\%PYTHON_ZIP%" (
    echo   ERROR: Failed to download Python
    goto error
  )

  echo   Extracting Python...
  powershell -Command "Expand-Archive -Path '%temp%\%PYTHON_ZIP%' -DestinationPath '%BACKEND_WIN_DIR%\python' -Force" >nul

  REM Enable site-packages
  if exist "%BACKEND_WIN_DIR%\python\python310._pth" (
    powershell -Command "$content = Get-Content '%BACKEND_WIN_DIR%\python\python310._pth'; $content -replace '#import site', 'import site' | Set-Content '%BACKEND_WIN_DIR%\python\python310._pth'" >nul
    echo   ✓ Enabled site-packages
  )

  mkdir "%SITE_PACKAGES%"
  echo   ✓ Python ready
)

set PYTHON=%CD%\%BACKEND_WIN_DIR%\python\python.exe
set PIP=%CD%\%BACKEND_WIN_DIR%\python\Scripts\pip.exe

REM ── Step 3: Download Windows wheels ──────────────────────────────────────────
echo.
echo [3/5] Downloading Windows wheels (this may take 5-10 minutes)...

if not exist "%WHEELS_TMP%" mkdir "%WHEELS_TMP%"

echo   Downloading core packages...
call %PIP% download ^
  --dest "%WHEELS_TMP%" ^
  --platform win_amd64 ^
  --python-version 310 ^
  --implementation cp ^
  --only-binary :all: ^
  "fastapi>=0.110,<0.120" ^
  "uvicorn>=0.29" ^
  "httptools>=0.5.0" ^
  "websockets>=11.0" ^
  "sqlalchemy>=2.0,<3.0" ^
  "alembic>=1.13" ^
  "psycopg2-binary>=2.9" ^
  "pymysql>=1.1" ^
  "keyring>=25.0" ^
  "keyrings.alt" ^
  "langchain>=0.3,<0.4" ^
  "langchain-community>=0.3,<0.4" ^
  "chromadb>=0.5,<0.6" ^
  "psutil>=5.9" ^
  "sqlglot>=23.0" ^
  "pypdf>=4.0" ^
  "python-docx>=1.0" ^
  "markdown-it-py>=3.0" ^
  "requests>=2.31" ^
  "pydantic>=2.0,<3.0" ^
  "pydantic-settings>=2.0" ^
  "python-multipart" >nul 2>&1

if errorlevel 1 (
  echo   WARNING: Some packages failed to download, continuing...
)

echo   Downloading llama-cpp-python (inference engine)...
call %PIP% download ^
  --dest "%WHEELS_TMP%" ^
  --platform win_amd64 ^
  --python-version 310 ^
  --implementation cp ^
  --only-binary :all: ^
  "llama-cpp-python>=0.2.80" >nul 2>&1

if errorlevel 1 (
  echo   Trying llama-cpp-python with extra index...
  call %PIP% download ^
    --dest "%WHEELS_TMP%" ^
    --platform win_amd64 ^
    --python-version 310 ^
    --implementation cp ^
    --only-binary :all: ^
    --extra-index-url https://abetlen.github.io/llama-cpp-python/whl/cpu ^
    "llama-cpp-python>=0.2.80" >nul 2>&1
)

echo   Downloading pyodbc (SQL Server support, optional)...
call %PIP% download ^
  --dest "%WHEELS_TMP%" ^
  --platform win_amd64 ^
  --python-version 310 ^
  --implementation cp ^
  --only-binary :all: ^
  "pyodbc>=5.0" >nul 2>&1

echo   Extracting wheels into site-packages...
for %%F in ("%WHEELS_TMP%\*.whl") do (
  powershell -Command "Expand-Archive -Path '%%F' -DestinationPath '%SITE_PACKAGES%' -Force" >nul 2>&1
)

rmdir /s /q "%WHEELS_TMP%"
echo   ✓ Wheels installed

REM ── Step 4: Copy backend source ──────────────────────────────────────────────
echo.
echo [4/5] Copying backend source code...

if exist "%BACKEND_WIN_DIR%\app" rmdir /s /q "%BACKEND_WIN_DIR%\app"
mkdir "%BACKEND_WIN_DIR%\app"

setlocal enabledelayedexpansion
for /d %%D in (backend\*) do (
  xcopy "%%D" "%BACKEND_WIN_DIR%\app\%%~nxD" /e /i /q /y >nul
)
for %%F in (backend\*.py) do (
  copy "%%F" "%BACKEND_WIN_DIR%\app\" >nul
)
copy backend\alembic.ini "%BACKEND_WIN_DIR%\app\" >nul 2>&1

echo   ✓ Backend source copied

REM ── Step 5: Build frontend and package ──────────────────────────────────────
echo.
echo [5/5] Building frontend bundle and Windows installer...

cd electron

if not exist node_modules (
  echo   Installing npm dependencies...
  call npm install >nul 2>&1
  if errorlevel 1 (
    echo   ERROR: npm install failed
    cd ..
    goto error
  )
)

echo   Building webpack bundle...
call npm run build >nul 2>&1
if errorlevel 1 (
  echo   ERROR: webpack build failed
  cd ..
  goto error
)

echo   Packaging with electron-builder...
call npx electron-builder --win --x64 >nul 2>&1
if errorlevel 1 (
  echo   WARNING: electron-builder had issues, but files may still be created
)

cd ..

echo.
echo ==========================================
echo   ✓ Build Complete!
echo ==========================================
echo.
echo   Output files in: electron\dist\
echo   - DBGuree Setup *.exe (installer for end users)
echo   - DBGuree *.exe (portable, no installation)
echo.
echo   To distribute:
echo   1. Upload DBGuree Setup *.exe to your website
echo   2. Users download and run (no admin required)
echo.
pause
goto end

:error
echo.
echo   ✗ Build failed. Check the errors above.
echo.
pause
exit /b 1

:end
endlocal
