#!/usr/bin/env bash
# RACE FUSION AI backend (Mac/Linux). Needs Python 3.10+.
cd "$(dirname "$0")"
if [ ! -d .venv ]; then
  python3 -m venv .venv && . .venv/bin/activate && pip install -r requirements.txt
else
  . .venv/bin/activate
fi
python -m uvicorn server:app --host 0.0.0.0 --port 8000
