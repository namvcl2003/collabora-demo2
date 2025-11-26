@echo off
echo Starting Collabora Demo...

REM Check Docker
where docker >nul 2>nul
if %ERRORLEVEL% neq 0 (
    echo Docker chua duoc cai dat!
    pause
    exit /b 1
)

REM 1. Start Collabora
echo [1/3] Khoi dong Collabora Online...
docker-compose up -d

echo Doi Collabora khoi dong (30 giay)...
timeout /t 30 /nobreak

REM 2. Start Backend
echo [2/3] Khoi dong Backend...
cd backend

if not exist "venv" (
    echo Tao virtual environment...
    python -m venv venv
)

call venv\Scripts\activate
pip install -r requirements.txt

start "Backend" cmd /k "uvicorn main:app --reload --host 0.0.0.0 --port 8000"

cd ..

REM 3. Start Frontend
echo [3/3] Khoi dong Frontend...
cd frontend

if not exist "node_modules" (
    echo Cai dat dependencies...
    npm install
)

start "Frontend" cmd /k "npm run dev"

cd ..

echo.
echo He thong da khoi dong thanh cong!
echo.
echo Truy cap: http://localhost:3000
echo.
pause
