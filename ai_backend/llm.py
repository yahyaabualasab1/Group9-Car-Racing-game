"""LLM provider layer.

The game never talks to an LLM directly. Only this file holds the API key
(read from the environment / .env), so the key never ships inside the Godot build.

Providers (set LLM_PROVIDER in .env):
  anthropic      Claude through the official Anthropic SDK (default when ANTHROPIC_API_KEY is set)
  openai_compat  Any OpenAI-compatible endpoint (Gemini, Groq, OpenRouter, local Ollama...)
  mock           No key needed. Returns template text so the team can develop offline.
"""

from __future__ import annotations

import json
import os
import time

import httpx2 as httpx


class LLMError(Exception):
    pass


PROVIDER = os.getenv("LLM_PROVIDER", "").strip().lower()
if not PROVIDER:
    if os.getenv("ANTHROPIC_API_KEY"):
        PROVIDER = "anthropic"
    elif os.getenv("OPENAI_COMPAT_API_KEY") or os.getenv("OPENAI_COMPAT_BASE_URL"):
        PROVIDER = "openai_compat"
    else:
        PROVIDER = "mock"

# Chat, race analysis and the summary may take a while (thinking models), but live
# commentary is useless if it arrives late. Past these limits the server answers
# with a template instead.
LLM_TIMEOUT_S = float(os.getenv("LLM_TIMEOUT_S", "20"))
COMMENTARY_TIMEOUT_S = float(os.getenv("COMMENTARY_TIMEOUT_S", "8"))

ANTHROPIC_MODEL = os.getenv("ANTHROPIC_MODEL", "claude-opus-5-5")
# Claude Opus 5.5 always thinks; "low" effort keeps replies fast and cheap.
ANTHROPIC_EFFORT = os.getenv("ANTHROPIC_EFFORT", "low")

OPENAI_COMPAT_BASE_URL = os.getenv("OPENAI_COMPAT_BASE_URL", "").rstrip("/")
OPENAI_COMPAT_MODEL = os.getenv("OPENAI_COMPAT_MODEL", "")
# Less thinking = much faster replies. Gemini 3 Flash: minimal | low | medium | high.
OPENAI_COMPAT_REASONING_EFFORT = os.getenv("OPENAI_COMPAT_REASONING_EFFORT", "").strip()

_anthropic_client = None
if PROVIDER == "anthropic":
    import anthropic

    _anthropic_client = anthropic.AsyncAnthropic(timeout=LLM_TIMEOUT_S, max_retries=0)


def describe() -> dict:
    model = {
        "anthropic": ANTHROPIC_MODEL,
        "openai_compat": OPENAI_COMPAT_MODEL,
        "mock": "templates",
    }.get(PROVIDER, "?")
    return {"provider": PROVIDER, "model": model}


async def generate_json(system: str, user: str, schema: dict, max_tokens: int, timeout_s: float | None = None) -> dict:
    """Ask the LLM for a JSON object that matches `schema`. Raises LLMError on any failure."""
    started = time.monotonic()
    timeout_s = timeout_s or LLM_TIMEOUT_S
    try:
        if PROVIDER == "anthropic":
            data = await _anthropic_json(system, user, schema, max_tokens, timeout_s)
        elif PROVIDER == "openai_compat":
            data = await _openai_compat_json(system, user, schema, max_tokens, timeout_s)
        else:
            raise LLMError("mock provider: use fallback templates")
    except LLMError:
        raise
    except httpx.TimeoutException as exc:
        raise LLMError(f"LLM took longer than {timeout_s:g}s (raise LLM_TIMEOUT_S in .env)") from exc
    except Exception as exc:  # network errors, bad JSON...
        raise LLMError(f"{type(exc).__name__}: {exc}") from exc
    finally:
        print(f"[llm] {PROVIDER} call took {time.monotonic() - started:.2f}s")
    if not isinstance(data, dict):
        raise LLMError("LLM did not return a JSON object")
    return data


async def _anthropic_json(system: str, user: str, schema: dict, max_tokens: int, timeout_s: float) -> dict:
    import anthropic

    try:
        response = await _anthropic_client.with_options(timeout=timeout_s).messages.create(
            model=ANTHROPIC_MODEL,
            # Thinking tokens count toward max_tokens, so leave room above the visible answer.
            max_tokens=max_tokens + 2000,
            system=system,
            messages=[{"role": "user", "content": user}],
            output_config={
                "effort": ANTHROPIC_EFFORT,
                "format": {"type": "json_schema", "schema": schema},
            },
        )
    except anthropic.AuthenticationError as exc:
        raise LLMError("Invalid ANTHROPIC_API_KEY") from exc
    except anthropic.RateLimitError as exc:
        raise LLMError("Anthropic rate limit") from exc
    except anthropic.APIStatusError as exc:
        raise LLMError(f"Anthropic API error {exc.status_code}: {exc.message}") from exc
    except anthropic.APITimeoutError as exc:
        raise LLMError(f"LLM took longer than {timeout_s:g}s (raise LLM_TIMEOUT_S in .env)") from exc
    except anthropic.APIConnectionError as exc:
        raise LLMError("Cannot reach Anthropic API (network/timeout)") from exc

    if response.stop_reason in ("refusal", "max_tokens"):
        raise LLMError(f"stop_reason={response.stop_reason}")
    text = next((b.text for b in response.content if b.type == "text"), "")
    return json.loads(text)


async def _openai_compat_json(system: str, user: str, schema: dict, max_tokens: int, timeout_s: float) -> dict:
    key = os.getenv("OPENAI_COMPAT_API_KEY", "")
    if not OPENAI_COMPAT_BASE_URL or not OPENAI_COMPAT_MODEL:
        raise LLMError("Set OPENAI_COMPAT_BASE_URL and OPENAI_COMPAT_MODEL")
    if not key and "localhost" not in OPENAI_COMPAT_BASE_URL and "127.0.0.1" not in OPENAI_COMPAT_BASE_URL:
        raise LLMError("OPENAI_COMPAT_API_KEY is empty: paste your key into ai_backend/.env")
    body = {
        "model": OPENAI_COMPAT_MODEL,
        # Thinking models (Gemini Flash, gpt-oss) spend part of max_tokens on reasoning.
        "max_tokens": max_tokens + 1500,
        "messages": [
            {
                "role": "system",
                "content": system
                + "\n\nReply with ONLY a JSON object matching this JSON schema:\n"
                + json.dumps(schema),
            },
            {"role": "user", "content": user},
        ],
        "response_format": {"type": "json_object"},
    }
    if OPENAI_COMPAT_REASONING_EFFORT:
        body["reasoning_effort"] = OPENAI_COMPAT_REASONING_EFFORT
    headers = {"Authorization": f"Bearer {key}"} if key else {}
    async with httpx.AsyncClient(timeout=timeout_s) as client:
        r = await client.post(f"{OPENAI_COMPAT_BASE_URL}/chat/completions", json=body, headers=headers)
        for optional in ("reasoning_effort", "response_format"):
            if r.status_code == 400 and optional in r.text and optional in body:
                # Some models reject these; the prompt already asks for JSON only.
                body.pop(optional)
                r = await client.post(f"{OPENAI_COMPAT_BASE_URL}/chat/completions", json=body, headers=headers)
    if r.status_code != 200:
        raise LLMError(f"HTTP {r.status_code}: {r.text[:200]}")
    text = r.json()["choices"][0]["message"]["content"] or ""
    # Some models wrap JSON in ```json fences.
    text = text.strip().removeprefix("```json").removeprefix("```").removesuffix("```").strip()
    return json.loads(text)
