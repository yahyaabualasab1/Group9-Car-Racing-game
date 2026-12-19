# Role 4: AI Race Engineer + AI Race Commentator

دليل سريع بالعربي لتشغيل ميزات الذكاء الاصطناعي بـ RACE FUSION. (English summary at the end.)

## شو اللي انضاف

| الميزة | وين بتبيّن باللعبة | الملفات |
|---|---|---|
| **FUSION AI** (الشات بوت النصي المطلوب) صار يحكي مع LLM حقيقي | Main Menu → FUSION AI | `scripts/assistant/backend_coach.gd` |
| **المعلّق الذكي**: تعليق مباشر على السباق (تغيير الصدارة، تجاوز، معركة قريبة، ضربة، أسرع لفة، اللفة الأخيرة) | شريط تحت أعلى الشاشة أثناء السباق | `scripts/ai/ai_race_bridge.gd`, `scripts/ai/commentary_ticker.gd` |
| **مهندس السباق**: تحليل إحصائيات السباق ونصائح (المنعطفات، توقيت النيترو، التسارع، الضربات) | زر **AI DEBRIEF** بشاشة النتائج | `scripts/ai/race_ai_debrief.gd` |
| **ملخص المعلّق** بعد السباق | نفس نافذة AI DEBRIEF | |
| **صوت المعلّق** (Bonus TTS): التعليق بينقرأ بصوت عالي | أثناء السباق، وعنوان الملخص بعد السباق | `scripts/ai/commentary_voice.gd` |
| الـ Backend اللي بيخبّي المفتاح | `ai_backend/` | `server.py`, `llm.py`, `prompts.py`, `fallbacks.py` |
| الاتصال من Godot (HTTPRequest، async، timeout، fallback) | Autoload اسمه `AIClient` | `scripts/ai/ai_client.gd` |
| جمع الإحصائيات واكتشاف الأحداث | | `scripts/ai/race_telemetry.gd` |

التعديلات على ملفات باقي الفريق صغيرة ومعلّمة بتعليق `Role 4`:
- `project.godot`: إضافة autoload `AIClient`.
- `race_preview.gd`: سطر واحد بيضيف `AIRaceBridge`.
- `race_results.gd`: سطرين بيضيفوا زر AI DEBRIEF.
- `assistant_screen.gd`: صار يستعمل `backend_coach.gd` بدل `mock_coach.gd`، ونصوص الحالة صارت "AI READY" بدل "DEMO READY".
- `ui.csv`: ترجمات عربية للنصوص الجديدة.

## التشغيل

### 1) الـ Backend
```bash
cd ai_backend
python -m venv .venv
# Windows: .venv\Scripts\activate    Mac/Linux: source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env               # Windows: copy .env.example .env
uvicorn server:app --host 0.0.0.0 --port 8000
```
- بدون مفتاح بيشتغل بوضع **mock**، يعني ردود جاهزة. افتحوا `http://localhost:8000/health` وبتشوفوا `"provider": "mock"`.
- لتفعيل LLM حقيقي عدّلوا `.env` (مثلاً `ANTHROPIC_API_KEY=...`، أو أي API متوافق مع OpenAI مثل Gemini أو Groq أو Ollama). كل الخيارات مشروحة جوّا `.env.example`.
- **الملف `.env` ما بينرفع على GitHub** لأنه موجود بـ `.gitignore`. المفتاح ما بيوصل للعبة أبداً.

### 2) اللعبة
افتحوا المشروع بـ Godot 4.7 وشغّلوه عادي. `AIClient` بيحكي مع `http://127.0.0.1:8000`.
- إذا الـ backend على جهاز تاني: Project Settings → Editor → Main Run Args، وزيدوا `--ai-backend=http://IP:8000` بعد `--`.
- إذا حطيتوا `GAME_TOKEN` بالـ `.env`: زيدوا `--ai-token=...`.
- الصوت بيستعمل أصوات النظام (Windows SAPI)، فهو ببلاش وبيشتغل بدون إنترنت. لإطفائه: `--ai-voice=off`. إذا اللغة عربي وما في صوت عربي منزّل على الجهاز، التعليق بيضل مكتوب بس. فيكم تنزّلوا صوت عربي من Windows Settings → Time & language → Speech.

### إذا الـ backend طافي؟
اللعبة ما بتعلق. FUSION AI بيرجع للأجوبة المحلية القديمة (mock_coach)، والمعلّق بيستعمل جمل جاهزة، والـ AI DEBRIEF بيعرض نصائح عامة. كل رد فيه `source` (`llm` أو `fallback` أو `offline`)، وهاد مفيد بالعرض قدام الدكتور.

## كيف بيشتغل

```
race_preview.gd ──▶ AIRaceBridge ──▶ RaceTelemetry ──(events)──▶ AIClient ──HTTP──▶ ai_backend ──▶ LLM
   (السيارات)        (عيّنات كل فريم)   (لفات، قطاعات، نيترو، ضربات)                  (كاش، حد طلبات، ميزانية، fallback)
```
- المسار مقسوم لـ **8 قطاعات**، وكل قطاع معروف إذا هو منعطف أو مستقيم حسب انحناء الطريق. هيك المهندس بيقدر يحكي "بتخسر 0.6 ثانية بالقطاع 3 (منعطف)" وبيعرف إذا النيترو انستعمل بمنعطف.
- التكلفة تحت السيطرة: بس الأحداث المهمة بتروح للـ LLM، وبحد أقصى سطر كل 3.5 ثانية و40 سطر بالسباق. وفي كاش وحد طلبات لكل لاعب وحد يومي (`MAX_LLM_CALLS_PER_DAY`).
- **Multiplayer (RaceNet):** الـ host هو اللي بيشغّل الفيزياء، فهو بس اللي بيجمع الإحصائيات وبيحكي مع الـ backend، للاعبين التنين. التعليق والملخص بيوصلوا للكل عن طريق `@rpc` على `AIClient`. وكل لاعب بيوصله نصائح المهندس **الخاصة فيه** على شاشة النتائج. يعني بس جهاز الـ host لازم يوصل للـ backend.

## اختبار
- `python ai_backend/test_backend.py`: بيجرّب كل الـ endpoints.
- `bash tools/test_lan.sh` و `--drop-host` تبعين زيد لسا بينجحوا، سواء الـ backend شغّال أو طافي.
- `scenes/qa/phase8_qa.tscn` لسا بينجح. ولأنه بيتوقع أجوبة الـ catalog المحلية، شغّلوه والـ backend طافي.

---

**English summary.** `AIClient` (autoload) calls the Python backend in `ai_backend/`, which holds the only LLM key and adds caching, rate limits, a daily budget and template fallbacks. FUSION AI now uses `backend_coach.gd`, which follows the same provider contract as `mock_coach.gd` and falls back to it when offline. `AIRaceBridge` samples the race into `RaceTelemetry` (8 sectors labelled turn/straight, laps, nitro, collisions, standings), sends key events to the commentator, shows lines on the HUD, and at the finish requests the commentator summary and race engineer tips. In RaceNet LAN races only the host samples and calls the backend; lines, the summary and each player's own tips reach the guest through AIClient RPCs. The Results screen shows these behind an **AI DEBRIEF** button. API reference: `ai_backend/` → `http://localhost:8000/docs`.
