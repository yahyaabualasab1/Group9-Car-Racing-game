"""Smoke test: python test_backend.py  (server must be running on :8000)."""
import json
import sys
import urllib.request
from pathlib import Path

BASE = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:8000"
EX = Path(__file__).with_name("examples")


def post(path, body):
    req = urllib.request.Request(BASE + path, data=json.dumps(body).encode(),
                                 headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=20) as r:
        return json.loads(r.read())


print("health:", json.loads(urllib.request.urlopen(BASE + "/health").read()))
analyze = json.loads((EX / "analyze.json").read_text())
print("\nanalyze:", json.dumps(post("/engineer/analyze", analyze), indent=1, ensure_ascii=False))
print("\nchat:", post("/engineer/chat", {"player_id": "p2", "message": "Why am I slower than Lina?",
                                       "stats": analyze["stats"]}))
print("\nevent:", post("/commentator/event", json.loads((EX / "event.json").read_text())))
print("\nsummary:", json.dumps(post("/commentator/summary", json.loads((EX / "summary.json").read_text())),
                               indent=1, ensure_ascii=False))
