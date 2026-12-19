# RaceFusion · Role 3 · Zaid
## تشغيل سباق لحظي للاعبين

**اختبار سريع على نفس الجهاز** أغلق أي لعبة شغالة، واترك عدد النسخ في Debug → Customize Run Instances على 1. افتح TwoInstances.tscn واضغط F6 مرة واحدة. بعد إغلاق نافذة التشغيل المؤقتة تفتح نافذتا Host وGuest وتتصلان تلقائيًا عبر 127.0.0.1. اضغط Ready Up في كل نافذة ثم Start Race عند المضيف. استخدم Alt+Tab لتغيير النافذة النشطة. أغلق النافذتين يدويًا بعد الاختبار لأنهما تعملان خارج المحرر.

**للتجربة اليدوية**
افتح project.godot في Godot 4.7.2. شغّل نسختين من Debug → Customize Run Instances أو شغّل أمر godot في نافذتين من مجلد المشروع.

1. اختر السيارة واللون من Garage قبل الدخول. في النسخة الأولى اختر Multiplayer ثم Create Room.
2. في النسخة الثانية اختر Multiplayer واكتب 127.0.0.1 واضغط Join Room. على جهازين استخدم عنوان IPv4 للمضيف على نفس الشبكة واسمح بالاتصال عبر UDP 7777. إذا تعددت بطاقات الشبكة تأكد من عنوان الشبكة المحلية الصحيح.
3. يختار المضيف الحلبة من Configure Race. أي تغيير يعيد ضبط الجاهزية. اضغط Ready Up على الجهازين ثم Start Race عند المضيف.
4. الأسهم للقيادة وSpace للنيترو. عند تجربة نافذتين بلوحة واحدة تستقبل النافذة النشطة الإدخال. للعب المتزامن استخدم جهازين.
5. ارجع إلى اللوبي بعد النتيجة وأعد الجاهزية لسباق آخر. مغادرة السباق تعيد الطرفين للغرفة. خروج المضيف ينهي الاتصال وخروج الضيف يحرر مكانه.

## Implementation and review

- The existing menu, Garage, race configuration, Circuit tracks, car controller, gates, HUD and results are used by both processes. Default networking is real-time 1v1 over ENet. The host runs the server. A separate asynchronous backend, account service and internet relay are outside this mode.
- scripts/lobby/race_net.gd owns the peer, ENet IDs, lobby and race lifecycle. Reliable RPCs carry room snapshots, settings, readiness, launch, cancellation and results. Snapshot dictionaries use var_to_bytes and bytes_to_var with object decoding disabled.
- A shared session seed selects grid sides and identifies the race. The server waits for the guest scene to load. Only the registered guest may submit the five driving bits for the current session. Inputs expire after 350 ms without updates.
- MultiplayerSpawner creates a driver state per ID. MultiplayerSynchronizer replicates pose, nitro, speed, rank, lap and clock at up to 30 Hz. Each peer maps these records to the existing vehicle nodes. The guest sends input only. Host physics, ordered gates, timers and hazards decide the outcome.
- The old mock lobby remains available for UI fixtures via --mock-lobby --developer-mode. Normal launches use RaceNet.

## Reproduce the two-process tests
Run from the project root on Linux with Godot and GNU timeout.

```bash
godot --headless --import
bash tools/test_lan.sh
bash tools/test_lan.sh --drop-host
```

The first test opens Multiplayer from the real menu, connects two processes on loopback, checks matching grids and drives the guest using input. After motion, the host test script places the car at real Area2D gates, starting with an out-of-order checkpoint. This speeds up results testing. It does not measure a manually driven lap. The script compares winner and time and verifies the host returns to one player. The second test changes to Neon Chaos, checks readiness reset, drives and drops the host. See role3/ for sample logs. Physical LAN devices and internet play have not been tested.
