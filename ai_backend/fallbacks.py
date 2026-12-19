"""Instant, no-LLM answers.

Used when: the provider is `mock`, the LLM is slow or down, a rate limit/budget
is hit, or the event is too small to spend an LLM call on. The game should feel
alive even with no internet.
"""

from __future__ import annotations

import random

# ------------------------------------------------------------- Commentary lines

COMMENTARY = {
    "en": {
        "race_start": ["And they're off!", "Lights out and away we go!", "The race is on!"],
        "lead_change": ["{a} has taken the lead!", "New leader: {a} moves to the front!", "{a} snatches P1 from {b}!"],
        "overtake": ["{a} gets past {b}!", "Brilliant move by {a} on {b}!", "{a} slips by {b}!"],
        "close_battle": ["{a} is catching up!", "{a} and {b} are wheel to wheel!", "Only {gap}s between {a} and {b}!"],
        "nitro": ["{a} hits the nitro!", "Boost from {a}!"],
        "crash": ["Big hit for {a}!", "{a} is in the wall!", "Trouble for {a}!"],
        "collision": ["Contact between {a} and {b}!", "{a} and {b} trade paint!"],
        "fastest_lap": ["Fastest lap for {a}: {time}s!", "{a} sets the pace with a {time}s lap!"],
        "lap_complete": ["{a} completes lap {lap}."],
        "final_lap": ["Final lap! {a} leads!", "Last lap, everything to play for!"],
        "finish": ["{a} crosses the line in P{pos}!", "{a} takes the chequered flag!"],
        "photo_finish": ["What a close finish!", "Photo finish between {a} and {b}!"],
        "_default": ["What a race this is!", "The action keeps coming!"],
    },
    "ar": {
        "race_start": ["انطلق السباق!", "انطفت الأضواء ويلا!"],
        "lead_change": ["{a} صار بالصدارة!", "{a} سحب المركز الأول من {b}!"],
        "overtake": ["{a} تجاوز {b}!", "حركة رهيبة من {a} على {b}!"],
        "close_battle": ["{a} عم يقرّب!", "{a} و{b} جنب بعض!", "بس {gap} ثانية بين {a} و{b}!"],
        "nitro": ["{a} شغّل النيترو!"],
        "crash": ["{a} ضرب بالحيط!", "مشكلة كبيرة لـ{a}!"],
        "collision": ["احتكاك بين {a} و{b}!"],
        "fastest_lap": ["أسرع لفة لـ{a}: {time} ثانية!"],
        "lap_complete": ["{a} خلّص اللفة {lap}."],
        "final_lap": ["اللفة الأخيرة! {a} بالمقدمة!"],
        "finish": ["{a} قطع خط النهاية بالمركز {pos}!"],
        "photo_finish": ["يا لها من نهاية متقاربة!", "نهاية بالصورة بين {a} و{b}!"],
        "_default": ["سباق نار!", "الإثارة مستمرة!"],
    },
}

# How much an event is worth. Only >= 2 may trigger an LLM call.
EVENT_PRIORITY = {
    "race_start": 3, "lead_change": 3, "final_lap": 3, "finish": 3, "photo_finish": 3, "crash": 3,
    "overtake": 2, "close_battle": 2, "fastest_lap": 2, "collision": 2,
    "nitro": 1, "lap_complete": 1,
}


def _name(standings: list, pid: str) -> str:
    for s in standings or []:
        if str(s.get("player_id")) == str(pid):
            return s.get("name") or str(pid)
    return str(pid)


def commentary_line(event: dict, standings: list, lang: str = "en") -> str:
    table = COMMENTARY.get(lang, COMMENTARY["en"])
    etype = event.get("type", "")
    players = [str(p) for p in event.get("players", [])]
    data = event.get("data", {}) or {}
    a = _name(standings, players[0]) if players else (standings[0].get("name", "") if standings else "")
    b = _name(standings, players[1]) if len(players) > 1 else "the field"
    template = random.choice(table.get(etype) or table["_default"])
    try:
        return template.format(
            a=a, b=b,
            gap=data.get("gap_s", "?"), time=data.get("lap_time_s", "?"),
            lap=event.get("lap", "?"), pos=data.get("position", "?"),
        )
    except (KeyError, IndexError):
        return random.choice(table["_default"])


FACTS = {
    "race_start": "The race has started.",
    "lead_change": "{a} has just taken the lead from {b}.",
    "overtake": "{a} has just overtaken {b}.",
    "close_battle": "{a} is right behind {b}, only {gap} seconds apart.",
    "nitro": "{a} used nitro.",
    "crash": "{a} hit the wall.",
    "collision": "{a} and {b} bumped into each other.",
    "fastest_lap": "{a} set the fastest lap so far: {time} seconds.",
    "lap_complete": "{a} completed lap {lap}.",
    "final_lap": "The leader {a} has started the final lap.",
    "finish": "{a} crossed the finish line in position {pos}.",
    "photo_finish": "{a} beat {b} to the line by only {gap} seconds.",
}


def event_fact(event: dict, standings: list) -> str:
    """One plain English sentence that states exactly what happened, for the LLM to rephrase."""
    players = [str(p) for p in event.get("players", [])]
    data = event.get("data", {}) or {}
    a = _name(standings, players[0]) if players else ""
    b = _name(standings, players[1]) if len(players) > 1 else "the rest"
    template = FACTS.get(event.get("type", ""), "Something happened in the race.")
    return template.format(a=a, b=b, gap=data.get("gap_s", "?"), time=data.get("lap_time_s", "?"),
                           lap=event.get("lap", "?"), pos=data.get("position", "?"))


# ----------------------------------------------------------- Engineer heuristics

def engineer_tips(stats: dict, lang: str = "en") -> dict:
    """Rule-based tips from telemetry. Good enough to demo with no LLM."""
    p = stats.get("player", {}) or {}
    opps = stats.get("opponents", []) or []
    tips = []
    ar = lang == "ar"

    corners = sorted(p.get("corners", []) or [], key=lambda c: -(c.get("time_lost_vs_best_opponent_s") or 0))
    if corners and (corners[0].get("time_lost_vs_best_opponent_s") or 0) > 0.15:
        c = corners[0]
        name = c.get("name") or c.get("id", "?")
        lost = round(c["time_lost_vs_best_opponent_s"], 2)
        tips.append({"category": "corners", "priority": 1, "text":
            f"بتخسر {lost} ثانية بمنعطف {name}، فرمل أبكر واطلع أسرع." if ar else
            f"You lose {lost}s at {name}: brake earlier and get on the throttle sooner."})

    n = p.get("nitro", {}) or {}
    if (n.get("used_in_corner") or 0) > (n.get("used_on_straight") or 0):
        tips.append({"category": "nitro", "priority": 1, "text":
            "استعمل النيترو على الخطوط المستقيمة مش بالمنعطفات." if ar else
            "Save nitro for the straights; using it in corners wastes most of the boost."})
    elif (n.get("wasted_full_tank_s") or 0) > 5:
        tips.append({"category": "nitro", "priority": 2, "text":
            "خزان النيترو بضل مليان كتير، استعمله أكتر." if ar else
            f"Your nitro sat full for {round(n['wasted_full_tank_s'])}s. Use it more often."})

    my_acc = p.get("accel_0_100_s")
    best_acc = min((o.get("accel_0_100_s") for o in opps if o.get("accel_0_100_s")), default=None)
    if my_acc and best_acc and my_acc - best_acc > 0.3:
        tips.append({"category": "acceleration", "priority": 2, "text":
            "خصمك أسرع منك بالتسارع، اطلع من المنعطفات بخط أعرض." if ar else
            f"Opponents accelerate {round(my_acc - best_acc, 1)}s faster to 100 km/h. Exit corners straighter."})

    hits = (p.get("collisions") or 0) + (p.get("wall_hits") or 0)
    if hits >= 3:
        tips.append({"category": "collisions", "priority": 2, "text":
            f"ضربت {hits} مرات، كل ضربة بتكلفك وقت." if ar else
            f"{hits} hits this race. Each one costs you speed; give rivals more room."})

    if not tips:
        tips.append({"category": "strategy", "priority": 3, "text":
            "أداء ثابت، حاول تحسّن أفضل لفة." if ar else "Solid race. Push for a faster best lap next time."})

    pos = p.get("position")
    summary = (f"خلصت بالمركز {pos}." if ar else f"You finished P{pos}.") if pos else ("تحليل السباق جاهز." if ar else "Race analysis ready.")
    return {"summary": summary, "tips": tips[:4]}


def chat_reply(message: str, lang: str = "en") -> str:
    if lang == "ar":
        return "الراديو مقطوع شوي، بس نصيحتي: فرمل قبل المنعطف وشغّل النيترو على المستقيم."
    return "Radio is patchy right now. Quick tip: brake before the corner, nitro on the straights."


def race_summary(payload: dict, lang: str = "en") -> dict:
    results = payload.get("results", []) or []
    ar = lang == "ar"
    players = []
    for r in results:
        name = r.get("name") or r.get("player_id")
        pos = r.get("position", "?")
        players.append({"player_id": str(r.get("player_id")), "summary":
            f"{name} خلّص بالمركز {pos}." if ar else f"{name} finished P{pos}. Good effort out there."})
    winner = results[0].get("name") if results else "?"
    return {
        "headline": f"{winner} ربح السباق!" if ar else f"{winner} wins the race!",
        "key_moment": "",
        "players": players,
    }
