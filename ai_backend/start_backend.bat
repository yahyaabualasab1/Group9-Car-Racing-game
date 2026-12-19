@echo off
REM RACE FUSION AI backend - double-click to run (Windows). Needs Python 3.10+.
cd /d "%~dp0"
if not exist .venv (
  python -m venv .venv
  call .venv\Scripts\activate.bat
  pip install -r requirements.txt
) else (
  call .venv\Scripts\activate.bat
)
python -m uvicorn server:app --host 0.0.0.0 --port 8000
pause
