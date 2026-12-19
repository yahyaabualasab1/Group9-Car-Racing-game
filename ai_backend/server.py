"""AI Race Assistant backend (proxy between Godot and the LLM).

Run:  uvicorn server:app --host 0.0.0.0 --port 8000
Docs: http://localhost:8000/docs  (auto-generated, lets you try every endpoint)

Every endpoint ALWAYS answers quickly with a usable result. If the LLM is slow,
down, over budget or not configured, the answer comes from fallbacks.py and the
field "source" says "fallback" instead of "llm".
"""

from __future__ import annotations

import hashlib
import json
import os
import time
from collections import defaultdict, deque
from pathlib import Path

# Load .env before importing llm (it reads env at import time).
_env = Path(__file__).with_name(".env")
if _env.exists():
    for raw in _env.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if line and not line.startswith("#") and "=" in line:
            k, v = line.split("=", 1)
            os.environ.setdefault(k.strip(), v.strip().strip('"').strip("'"))

from fastapi import Depends, FastAPI, Header, HTTPException  # noqa: E402
from pydantic import BaseModel, Field  # noqa: E402

import fallbacks  # noqa: E402
import llm  # noqa: E402
import prompts  # noqa: E402

GAME_TOKEN = os.getenv("GAME_TOKEN", "")               # optional shared token sent by the game
MAX_LLM_CALLS_PER_DAY = int(os.getenv("MAX_LLM_CALLS_PER_DAY", "1500"))
CHAT_PER_MINUTE = int(os.getenv("CHAT_PER_MINUTE", "8"))          # per player
ANALYZE_PER_MINUTE = int(os.getenv("ANALYZE_PER_MINUTE", "4"))    # per player
COMMENTARY_MIN_GAP_S = float(os.getenv("COMMENTARY_MIN_GAP_S", "3.5"))  # per race
COMMENTARY_MAX_LLM_PER_RACE = int(os.getenv("COMMENTARY_MAX_LLM_PER_RACE", "40"))
CACHE_TTL_S = int(os.getenv("CACHE_TTL_S", "600"))
MAX_BODY_CHARS = 12000

app = FastAPI(title="AI Race Assistant", version="1.0")


# ----------------------------------------------------------------- guards/cost

def check_token(x_game_token: str = Header(default="")):
    if GAME_TOKEN and x_game_token != GAME_TOKEN:
        raise HTTPException(status_code=401, detail="bad game token")


_cache: dict[str, tuple[float, dict]] = {}
_hits: dict[str, deque] = defaultdict(deque)
_budget = {"day": time.strftime("%Y-%m-%d"), "calls": 0}
_races: dict[str, dict] = {}


def cache_get(key: str):
    item = _cache.get(key)
    if item and time.time() - item[0] < CACHE_TTL_S:
        return item[1]
    return None


def cache_put(key: str, value: dict):
    if len(_cache) > 500:
        _cache.clear()
    _cache[key] = (time.time(), value)


def cache_key(*parts) -> str:
    return hashlib.sha256(json.dumps(parts, sort_keys=True, ensure_ascii=False).encode()).hexdigest()


def allow(bucket: str, per_minute: int) -> bool:
    now = time.time()
    q = _hits[bucket]
    while q and now - q[0] > 60:
        q.popleft()
    if len(q) >= per_minute:
        return False
    q.append(now)
    return True


def take_budget() -> bool:
    today = time.strftime("%Y-%m-%d")
    if _budget["day"] != today:
        _budget.update(day=today, calls=0)
    if _budget["calls"] >= MAX_LLM_CALLS_PER_DAY:
        return False
    _budget["calls"] += 1
    return True


def compact(obj) -> str:
    text = json.dumps(obj, ensure_ascii=False, separators=(",", ":"))
    if len(text) > MAX_BODY_CHARS:
        raise HTTPException(status_code=413, detail="payload too large")
    return text


async def ask_llm(system, user, schema, max_tokens, timeout_s=None):
    """Returns (data, error). Never raises."""
    if llm.PROVIDER == "mock":
        return None, "mock mode (no API key configured)"
    if not take_budget():
        return None, "daily LLM budget used up"
    try:
        return await llm.generate_json(system, user, schema, max_tokens, timeout_s), None
    except llm.LLMError as exc:
        print(f"[llm] fallback: {exc}")
        return None, str(exc)


# ---------------------------------------------------------------- request models

class AnalyzeReq(BaseModel):
    player_id: str
    race_id: str = ""
    lang: str = "en"
    stats: dict = Field(description="Race telemetry, see docs/schemas.md")


class ChatReq(BaseModel):
    player_id: str
    message: str = Field(max_length=300)
    lang: str = "en"
    stats: dict | None = None
    context: dict | None = Field(default=None, description="Allowlisted game context (cars, tracks, selected loadout)")
    history: list[dict] = Field(default_factory=list, description="[{role: player|engineer, text}] last few turns")


class EventReq(BaseModel):
    race_id: str
    lang: str = "en"
    total_laps: int | None = None
    event: dict
    standings: list[dict] = Field(default_factory=list)


class SummaryReq(BaseModel):
    race_id: str
    lang: str = "en"
    track: str = ""
    results: list[dict]
    player_stats: dict = Field(default_factory=dict)


# ---------------------------------------------------------------------- routes

@app.get("/health")
def health():
    return {"ok": True, **llm.describe(), "llm_calls_today": _budget["calls"], "daily_cap": MAX_LLM_CALLS_PER_DAY}


@app.post("/engineer/analyze", dependencies=[Depends(check_token)])
async def engineer_analyze(req: AnalyzeReq):
    key = cache_key("analyze", req.lang, req.stats)
    if (hit := cache_get(key)):
        return {**hit, "cached": True}

    if not allow(f"analyze:{req.player_id}", ANALYZE_PER_MINUTE):
        return {**fallbacks.engineer_tips(req.stats, req.lang), "source": "fallback", "reason": "rate limited"}

    user = f"Player telemetry:\n{compact(req.stats)}"
    data, err = await ask_llm(prompts.ENGINEER_SYSTEM + prompts.lang_line(req.lang), user,
                              prompts.ENGINEER_SCHEMA, max_tokens=400)
    if data is None:
        return {**fallbacks.engineer_tips(req.stats, req.lang), "source": "fallback", "reason": err}
    data["tips"] = sorted(data.get("tips", []), key=lambda t: t.get("priority", 3))[:4]
    result = {**data, "source": "llm"}
    cache_put(key, result)
    return result


@app.post("/engineer/chat", dependencies=[Depends(check_token)])
async def engineer_chat(req: ChatReq):
    msg = req.message.strip()
    if not msg:
        return {"reply": "...", "source": "fallback"}

    key = cache_key("chat", req.lang, msg.lower(), req.stats, req.context, req.history[-4:])
    if (hit := cache_get(key)):
        return {**hit, "cached": True}

    if not allow(f"chat:{req.player_id}", CHAT_PER_MINUTE):
        text = "Easy on the radio! Try again in a moment." if req.lang != "ar" else "شوي شوي عالراديو! جرّب بعد لحظة."
        return {"reply": text, "source": "fallback", "reason": "rate limited"}

    parts = []
    if req.context:
        parts.append(f"Game context:\n{compact(req.context)}")
    if req.stats:
        parts.append(f"Latest telemetry:\n{compact(req.stats)}")
    if req.history:
        convo = "\n".join(f"{h.get('role', 'player')}: {str(h.get('text', ''))[:300]}" for h in req.history[-6:])
        parts.append(f"Recent radio:\n{convo}")
    parts.append(f"Player says: <player_message>{msg}</player_message>")

    data, err = await ask_llm(prompts.CHAT_SYSTEM + prompts.lang_line(req.lang), "\n\n".join(parts),
                              prompts.CHAT_SCHEMA, max_tokens=200)
    if data is None:
        return {"reply": fallbacks.chat_reply(msg, req.lang), "source": "fallback", "reason": err}
    result = {"reply": data.get("reply", ""), "source": "llm"}
    cache_put(key, result)
    return result


@app.post("/commentator/event", dependencies=[Depends(check_token)])
async def commentator_event(req: EventReq):
    race = _races.setdefault(req.race_id, {"last_llm": 0.0, "llm_calls": 0, "recent": deque(maxlen=5),
                                          "key_events": [], "created": time.time()})
    if len(_races) > 200:  # forget old races
        oldest = min(_races, key=lambda r: _races[r]["created"])
        _races.pop(oldest, None)

    etype = req.event.get("type", "")
    priority = fallbacks.EVENT_PRIORITY.get(etype, 1)
    if priority >= 2:
        race["key_events"].append(req.event)
        race["key_events"] = race["key_events"][-30:]

    now = time.time()
    use_llm = (
        priority >= 2
        and now - race["last_llm"] >= COMMENTARY_MIN_GAP_S
        and race["llm_calls"] < COMMENTARY_MAX_LLM_PER_RACE
    )
    line, source, err = None, "fallback", None
    excitement = min(priority, 3)
    if use_llm:
        race["last_llm"] = now
        race["llm_calls"] += 1
        user = compact({
            "fact": fallbacks.event_fact(req.event, req.standings),
            "standings": [{"name": x.get("name"), "position": x.get("position")} for x in req.standings],
            "recent_lines": list(race["recent"]),
        })
        data, err = await ask_llm(prompts.COMMENTATOR_SYSTEM + prompts.lang_line(req.lang), user,
                                  prompts.COMMENTATOR_SCHEMA, max_tokens=80, timeout_s=llm.COMMENTARY_TIMEOUT_S)
        if data and data.get("line"):
            line, source, excitement = data["line"], "llm", data.get("excitement", excitement)
    if not line:
        line = fallbacks.commentary_line(req.event, req.standings, req.lang)
    race["recent"].append(line)
    return {"line": line, "excitement": excitement, "priority": priority, "source": source,
            **({"reason": err} if err else {})}


@app.post("/commentator/summary", dependencies=[Depends(check_token)])
async def commentator_summary(req: SummaryReq):
    results = sorted(req.results, key=lambda r: r.get("position", 99))
    payload = {"track": req.track, "results": results, "player_stats": req.player_stats,
               "key_events": _races.get(req.race_id, {}).get("key_events", [])}
    key = cache_key("summary", req.race_id, req.lang, payload)
    if (hit := cache_get(key)):
        return {**hit, "cached": True}

    data, err = await ask_llm(prompts.SUMMARY_SYSTEM + prompts.lang_line(req.lang), compact(payload),
                              prompts.SUMMARY_SCHEMA, max_tokens=700)
    if data is None:
        return {**fallbacks.race_summary({"results": results}, req.lang), "source": "fallback", "reason": err}
    result = {**data, "source": "llm"}
    cache_put(key, result)
    _races.pop(req.race_id, None)
    return result
