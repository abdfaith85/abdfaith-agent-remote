# Abdfaith Agent Remote — التحكّم بوكلاء البرمجة من هاتفك

> **لوحة تحكّم هاتفية بسيطة ومجانية لوكلاء البرمجة — بلا تتبّع، بلا اشتراك، والشبكة المحلية أولاً.**
>
> وافق على التعديلات أو ارفضها، تابع السجلات لحظة بلحظة، وتلقَّ إشعاراً عند انتهاء الوكيل — من هاتفك، وأنت بعيد عن جهازك.

---

## ما هذا المشروع؟

**Abdfaith Agent Remote** هو تطبيق هاتف (Flutter) + خادم وسيط صغير (Node.js) يحوّل هاتفك إلى جهاز تحكّم عن بُعد لوكلاء البرمجة الذين يعملون على جهازك — مثل OpenCode و Codex وأي وكيل يعمل عبر سطر الأوامر.

الفكرة بسيطة:

1. تشغّل **الوسيط (Relay)** على جهاز التطوير الخاص بك.
2. يتصل الوسيط بالوكيل محلياً ويقرأ حالته وتعديلاته وسجلاته.
3. تفتح **تطبيق الهاتف**، فيكتشف الوسيط تلقائياً على شبكتك المحلية (LAN).
4. تراجع التعديلات المقترحة (Diffs)، توافق عليها أو ترفضها، وتتابع السجلات، ويصلك إشعار عند انتهاء الوكيل من مهمة.

**هذا المشروع ليس وكيل برمجة.** لا يكتب كوداً ولا ينفّذ أوامر بنفسه. هو فقط جهاز التحكّم عن بُعد — الطبقة الآمنة بينك وبين الوكيل.

---

## لماذا هو أفضل؟

| | Abdfaith Agent Remote | الحلول الثقيلة المشابهة |
|---|---|---|
| **السعر** | مجاني 100%، مفتوح المصدر (MIT) | اشتراكات مدفوعة لمعظم الميزات |
| **الخصوصية** | لا تتبّع إطلاقاً، لا تحليلات، لا حساب سحابي | تتبّع وتحليلات مفعّلة افتراضياً |
| **الشبكة** | الشبكة المحلية (LAN) أولاً — بياناتك لا تغادر بيتك | سحابة أولاً |
| **الحجم** | تطبيق Flutter خفيف + وسيط Node.js بلا اعتماديات | تطبيقات Electron ثقيلة (مئات الميغابايت) |
| **اللغة** | واجهة عربية أولاً (RTL كامل)، ثم إنجليزية | إنجليزية فقط غالباً |
| **الوكيل** | يعمل مع أي وكيل عبر SSH / نفق / محلي | مقيّد بوكيل أو نظام واحد |
| **التحكّم** | موافقة/رفض صريح على كل تعديل قبل تطبيقه | موافقة ضمنية أو تلقائية |

### مبادئ التصميم

- **لا شيء يُطبَّق دون موافقتك.** كل تعديل يبقى مقترحاً حتى توافق عليه صراحة من الهاتف.
- **LAN أولاً.** الاكتشاف والاتصال يتمّان على شبكتك المحلية. النفق (tunnel) خيار إضافي، وليس الافتراضي.
- **لا تتبّع.** لا كود تحليلات، لا معرّفات جهاز، لا إرسال بيانات لطرف ثالث. راجع الكود بنفسك.
- **بسيط وقابل للقراءة.** الكود كلّه أصلي ومكتوب ليُقرأ، لا ليُبهر.

---

## الميزات

### موجود الآن (v0.1 — هيكل قابل للتشغيل)

- [x] تطبيق Flutter بواجهة عربية RTL كاملة + إنجليزية
- [x] ثلاث شاشات: **الوكلاء**، **التعديلات**، **السجلات**
- [x] اكتشاف الوسيط على الشبكة المحلية عبر UDP broadcast
- [x] وسيط Node.js بلا اعتماديات خارجية
- [x] نقاط نهاية (API): قائمة الوكلاء، قائمة التعديلات، الموافقة/الرفض، السجلات، بثّ الأحداث (SSE)
- [x] إشعارات محلية عند انتهاء الوكيل من مهمة
- [x] وضع داكن / فاتح
- [x] لا تتبّع، لا أسرار في الكود

### قيد التطوير (خارطة الطريق)

- [ ] ربط فعلي مع OpenCode عبر ملفات الجلسة (sessions) وقراءة الـ diff الحقيقي
- [ ] ربط فعلي مع Codex عبر سجلاته وملفات الحالة
- [ ] دعم SSH مباشر من التطبيق (بدون وسيط) للشبكات البعيدة
- [ ] إشعارات فورية (push) عبر الوسيط عند اكتمال مهمة
- [ ] عرض الـ diff سطراً بسطر مع تمييز الإضافات والحذف بالألوان
- [ ] وضع "الموافقة التلقائية على الملفات الآمنة" (اختياري، معطّل افتراضياً)
- [ ] مصادقة برمز (token) بين الهاتف والوسيط + تشفير TLS محلي
- [ ] نسخة iOS بعد استقرار نسخة Android
- [ ] ترجمة كاملة للإنجليزية وملفات لغة قابلة للتوسّع

---

## البدء السريع

### المتطلبات

- **للهاتف:** Flutter 3.19+ و Dart 3.3+، وجهاز Android أو محاكي.
- **للوسيط:** Node.js 18+ فقط — لا حاجة لأي حزمة إضافية.

### 1. شغّل الوسيط على جهاز التطوير

```bash
cd relay
cp config.example.json config.json
# عدّل config.json: غيّر المنفذ والمجلدات المراقبة والرمز إن أردت
node server.js
```

سترى:

```
[relay] listening on http://0.0.0.0:8787
[relay] discovery broadcast on UDP 41234
[relay] watching: /home/user/projects/my-app
```

### 2. شغّل تطبيق الهاتف

```bash
cd app
flutter pub get
flutter run
```

سيكتشف التطبيق الوسيط تلقائياً على نفس شبكة Wi-Fi. إن لم يظهر، أدخل عنوان IP يدوياً من شاشة **الوكلاء ← إضافة وسيط يدوياً**.

### 3. جرّب دورة كاملة

1. اطلب من وكيلك (OpenCode / Codex) تنفيذ مهمة صغيرة.
2. افتح شاشة **التعديلات** في الهاتف — ستظهر التعديلات المقترحة.
3. راجع الملفات المتغيّرة، ثم اضغط **موافقة** أو **رفض**.
4. تابع التقدّم في شاشة **السجلات**، وسيصلك إشعار عند الانتهاء.

### الاتصال عن بُعد (اختياري)

إن كنت خارج البيت، شغّل نفقاً آمناً بنفسك (مثل Tailscale أو SSH tunnel) وأدخل عنوانه في التطبيق. لا نوفّر نفقاً مدمجاً، ولا نوجّه بياناتك عبر أي خادم وسيط تابع لنا — لأنه لا يوجد خادم تابع لنا أصلاً.

---

## نقاط نهاية الوسيط (API)

الوسيط يخدم HTTP + JSON على المنفذ `8787` افتراضياً، وبثّ أحداث SSE على `/api/events`.

| الطريقة | المسار | الوصف |
|---|---|---|
| `GET` | `/api/health` | حالة الوسيط |
| `GET` | `/api/agents` | قائمة الوكلاء المعروفين وحالتهم |
| `GET` | `/api/diffs` | التعديلات المقترحة (المعلّقة أولاً) |
| `GET` | `/api/diffs/:id` | تفاصيل تعديل واحد |
| `POST` | `/api/diffs/:id/approve` | الموافقة على تعديل وتطبيقه |
| `POST` | `/api/diffs/:id/reject` | رفض تعديل (مع سبب اختياري) |
| `GET` | `/api/logs?agent=<id>&limit=200` | آخر سطور السجل |
| `GET` | `/api/events` | بثّ SSE: `agent_finished`، `diff_proposed`، `log_line` |
| `POST` | `/api/agents/:id/stop` | إيقاف وكيل يعمل |

مثال:

```bash
curl http://192.168.1.10:8787/api/agents
curl -X POST http://192.168.1.10:8787/api/diffs/diff-001/approve
```

راجع `ARCHITECTURE.md` و `relay/config.example.json` للتفاصيل.

---

## الأمان

- الوسيط يستمع على الشبكة المحلية فقط افتراضياً (`0.0.0.0` داخل LAN). لا تعرّضه للإنترنت مباشرة.
- الموافقة على التعديلات تتطلّب رمزاً (`token`) إن فعّلت `auth.token` في `config.json` — مفعّل افتراضياً في المثال.
- لا تُخزَّن كلمات مرور أو مفاتيح API في هذا المشروع. الوكيل نفسه يحتفظ بمفاتيحه على جهازك.
- راجع `ARCHITECTURE.md` — قسم "نموذج التهديد" — قبل أي استخدام خارج شبكتك.

---

## هيكل المشروع

```
abdfaith-agent-remote/
├── README.md                 # هذا الملف
├── ARCHITECTURE.md           # التصميم، بروتوكول الاكتشاف، نموذج التهديد
├── LICENSE                   # MIT
├── .gitignore
├── app/                      # تطبيق Flutter (الهاتف)
│   ├── pubspec.yaml
│   ├── lib/
│   │   ├── main.dart         # نقطة الدخول، RTL، التنقّل
│   │   ├── models/agent.dart # نماذج: الوكيل، التعديل، سطر السجل
│   │   ├── screens/
│   │   │   ├── agents_screen.dart
│   │   │   ├── diffs_screen.dart
│   │   │   └── logs_screen.dart
│   │   ├── services/
│   │   │   ├── api.dart      # عميل HTTP للوسيط
│   │   │   ├── discovery.dart# اكتشاف LAN عبر UDP
│   │   │   └── notifications.dart
│   │   └── widgets/
│   │       └── status_chip.dart
│   └── test/                 # اختبارات وحدة بسيطة
└── relay/                    # الوسيط Node.js (بلا اعتماديات)
    ├── server.js             # HTTP API + SSE + اكتشاف UDP
    ├── package.json
    └── config.example.json
```

---

## المساهمة

المشروع في مرحلة مبكرة والمساهمات مرحّب بها:

1. افتح Issue يصف المشكلة أو الميزة.
2. Fork ثم فرع باسم واضح (`feature/...` أو `fix/...`).
3. اكتب اختباراً إن أمكن، وحافظ على عدم وجود أي تتبّع.
4. أرسل Pull Request مع شرح عربي أو إنجليزي.

---

## الترخيص

MIT — انظر ملف [LICENSE](LICENSE).

---

# Abdfaith Agent Remote — Control coding agents from your phone

> **A simple, free phone control plane for coding agents — no telemetry, no subscription, LAN-first.**
>
> Approve or reject diffs, watch logs live, and get notified when an agent finishes — from your phone, away from your desk.

## What is this?

**Abdfaith Agent Remote** is a phone app (Flutter) + a tiny relay server (Node.js) that turns your phone into a remote control for the coding agents running on your machine — such as OpenCode and Codex, or any CLI agent.

How it works:

1. Run the **Relay** on your dev machine.
2. The relay talks to the agent locally and reads its state, diffs and logs.
3. Open the **phone app** — it discovers the relay automatically on your local network (LAN).
4. Review proposed diffs, approve or reject them, follow the logs, and get notified when the agent finishes a task.

**This project is not a coding agent.** It writes no code and runs no commands itself. It is only the remote control — the safe layer between you and the agent.

## Why it's better

| | Abdfaith Agent Remote | Heavy alternatives |
|---|---|---|
| **Price** | Free, open source (MIT) | Paid subscriptions for most features |
| **Privacy** | Zero telemetry, no analytics, no cloud account | Telemetry on by default |
| **Network** | LAN-first — your data never leaves your home | Cloud-first |
| **Size** | Light Flutter app + dependency-free Node.js relay | Heavy Electron apps (hundreds of MB) |
| **Language** | Arabic-first UI (full RTL), then English | English only, usually |
| **Agents** | Works with any agent over SSH / tunnel / local | Locked to one agent or system |
| **Control** | Explicit approve/reject for every diff | Implicit or automatic approval |

### Design principles

- **Nothing is applied without your approval.** Every diff stays a proposal until you explicitly approve it from the phone.
- **LAN-first.** Discovery and connection happen on your local network. A tunnel is an optional extra, never the default.
- **No telemetry.** No analytics code, no device IDs, no data sent to any third party. Read the code yourself.
- **Simple and readable.** All code is original and written to be read, not to impress.

## Features

### Now (v0.1 — runnable skeleton)

- Flutter app with full Arabic RTL UI + English
- Three screens: **Agents**, **Diffs**, **Logs**
- Automatic relay discovery on LAN via UDP broadcast
- Dependency-free Node.js relay
- API: list agents, list diffs, approve/reject, logs, event stream (SSE)
- Local notifications when an agent finishes a task
- Dark / light mode
- No telemetry, no secrets in code

### Roadmap

- Real OpenCode integration via session files and real diff reading
- Real Codex integration via its logs and state files
- Direct SSH from the app (no relay) for remote networks
- Push notifications via the relay on task completion
- Line-by-line diff view with coloured additions/deletions
- Optional "auto-approve safe files" mode (off by default)
- Token auth between phone and relay + local TLS
- iOS build after Android stabilises
- Full English translation and expandable language files

## Quick start

### Requirements

- **Phone:** Flutter 3.19+, Dart 3.3+, an Android device or emulator.
- **Relay:** Node.js 18+ only — no packages to install.

### 1. Run the relay on your dev machine

```bash
cd relay
cp config.example.json config.json
# Edit config.json: port, watched folders, token
node server.js
```

You will see:

```
[relay] listening on http://0.0.0.0:8787
[relay] discovery broadcast on UDP 41234
[relay] watching: /home/user/projects/my-app
```

### 2. Run the phone app

```bash
cd app
flutter pub get
flutter run
```

The app discovers the relay automatically on the same Wi-Fi network. If it does not appear, add its IP manually from **Agents → Add relay manually**.

### 3. Try a full cycle

1. Ask your agent (OpenCode / Codex) to do a small task.
2. Open **Diffs** on the phone — the proposed changes appear.
3. Review the changed files, then tap **Approve** or **Reject**.
4. Follow progress in **Logs**; you get a notification when it finishes.

### Remote access (optional)

Outside the house, run your own secure tunnel (e.g. Tailscale or an SSH tunnel) and enter its address in the app. We ship no built-in tunnel and route your data through no server of ours — because there is no server of ours.

## Relay API

The relay serves HTTP + JSON on port `8787` by default, and an SSE event stream on `/api/events`.

| Method | Path | Description |
|---|---|---|
| `GET` | `/api/health` | Relay health |
| `GET` | `/api/agents` | Known agents and their status |
| `GET` | `/api/diffs` | Proposed diffs (pending first) |
| `GET` | `/api/diffs/:id` | One diff in detail |
| `POST` | `/api/diffs/:id/approve` | Approve and apply a diff |
| `POST` | `/api/diffs/:id/reject` | Reject a diff (optional reason) |
| `GET` | `/api/logs?agent=<id>&limit=200` | Latest log lines |
| `GET` | `/api/events` | SSE stream: `agent_finished`, `diff_proposed`, `log_line` |
| `POST` | `/api/agents/:id/stop` | Stop a running agent |

Example:

```bash
curl http://192.168.1.10:8787/api/agents
curl -X POST http://192.168.1.10:8787/api/diffs/diff-001/approve
```

See `ARCHITECTURE.md` and `relay/config.example.json` for details.

## Security

- The relay listens on the local network only by default. Do not expose it directly to the internet.
- Approving diffs requires a token if you enable `auth.token` in `config.json` — enabled in the example.
- No passwords or API keys are stored in this project. The agent keeps its own keys on your machine.
- Read `ARCHITECTURE.md` — "Threat model" — before any use outside your network.

## Project structure

```
abdfaith-agent-remote/
├── README.md
├── ARCHITECTURE.md
├── LICENSE
├── .gitignore
├── app/                      # Flutter phone app
│   ├── pubspec.yaml
│   ├── lib/
│   │   ├── main.dart
│   │   ├── models/agent.dart
│   │   ├── screens/          # agents, diffs, logs
│   │   ├── services/         # api, discovery, notifications
│   │   └── widgets/
│   └── test/
└── relay/                    # Dependency-free Node.js relay
    ├── server.js
    ├── package.json
    └── config.example.json
```

## Contributing

Early-stage project — contributions welcome:

1. Open an issue describing the problem or feature.
2. Fork, then a clearly named branch (`feature/...` or `fix/...`).
3. Add a test if you can, and keep zero telemetry.
4. Send a pull request with an Arabic or English description.

## License

MIT — see [LICENSE](LICENSE).
