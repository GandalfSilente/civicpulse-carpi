@echo off
cd /d "%~dp0"

if not exist ".venv\Scripts\python.exe" (
    echo Creazione ambiente virtuale .venv e installazione dipendenze...
    python -m venv .venv
    if errorlevel 1 (
        echo Errore: Python non trovato nel PATH. Installa Python 3.10+ da python.org.
        pause
        exit /b 1
    )
    ".venv\Scripts\python.exe" -m pip install -r requirements.txt
)

echo Avvio di CivicPulse Carpi su http://127.0.0.1:5000 ...
".venv\Scripts\python.exe" backend\app.py
pause
