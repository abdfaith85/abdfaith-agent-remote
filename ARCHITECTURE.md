# ARCHITECTURE — Abdfaith Agent Remote

> تصميم قصير: كيف يعمل النظام، وما الذي لا يفعله، وما هي حدود الأمان.

## 1. الفكرة في سطرين

الهاتف لا يتحدث مع الوكيل مباشرة. الهاتف يتحدث مع **وسيط (Relay)** صغير يعمل على
جهاز التطوير، والوسيط هو الوحيد الذي يتحدث مع الوكيل وسجلاته وملفاته. بهذا يبقى
الوكيل محلياً بالكامل، ويبقى الهاتف مجرد واجهة مراجعة وموافقة.

```
┌──────────────┐      LAN / Wi-Fi       ┌──────────────┐      local only      ┌──────────────┐
│  Phone app   │  ── HTTP + SSE ─────▶  │    Relay     │  ── files / logs ─▶  │  Coding agent │
│  (Flutter)   │  ◀── UDP discovery ──  │  (Node.js)   │                     │  OpenCode /   │
│  Arabic RTL  │                        │  :8787 / :41234│                   │  Codex / …    │
└──────────────┘                        └──────────────┘                     └──────────────┘
        ▲                                        │
        │  local notification                    │  watches watchedPaths
        │  on agent_finished                     │  (config.json)
        └────────────────────────────────────────┘
```

## 2. المكوّنات

### 2.1 تطبيق الهاتف — `app/` (Flutter)

- **نقطة الدخول:** `lib/main.dart` — يضبط `Directionality` عربي (RTL)، ويعرض
  `MaterialApp` مع `BottomNavigationBar` لثلاث شاشات.
- **الشاشات** (`lib/screens/`):
  - `agents_screen.dart` — قائمة الوكلاء وحالتهم (يعمل / خامل / منتهٍ / خطأ)،
    زر إيقاف، وإضافة وسيط يدوياً بالـ IP.
  - `diffs_screen.dart` — التعديلات المعلّقة أولاً، مع عدد الملفات والإضافات/
    الحذف، وزرّا **موافقة** / **رفض** مع تأكيد قبل التنفيذ.
  - `logs_screen.dart` — سجل حيّ (تحديث دوري + SSE لاحقاً)، مع فلتر حسب الوكيل.
- **الخدمات** (`lib/services/`):
  - `api.dart` — عميل HTTP واحد (`RelayApi`) لكل نقاط النهاية، مع مهلة 8 ثوانٍ
    وخطأ موحّد (`RelayException`). لا يخزّن أي بيانات خارج الجهاز.
  - `discovery.dart` — اكتشاف LAN: يرسل بثّ UDP `ABDF-AGENT-DISCOVER` إلى
    `255.255.255.255:41234` وينتظر ردّ `ABDF-AGENT-RELAY` مع اسم الوسيط
    ومنفذ HTTP. مهلة 3 ثوانٍ، ويعيد المحاولة عند السحب للتحديث.
  - `notifications.dart` — إشعارات محلية فقط (عند `agent_finished`).
    لا خادم دفع، لا معرّفات، لا تتبّع.
- **النماذج** (`lib/models/agent.dart`) — `Agent`, `AgentStatus`, `Diff`,
  `DiffStatus`, `LogLine` — كلها `fromJson` / `toJson` صريحة، بلا توليد كود.

### 2.2 الوسيط — `relay/` (Node.js، بلا اعتماديات)

- **ملف واحد:** `server.js` يستخدم فقط وحدات Node المدمجة (`http`, `dgram`,
  `fs`, `path`, `crypto`). لا `npm install` مطلوب، فلا سلسلة توريد إضافية.
- **HTTP API** على المنفذ `8787` (قابل للتغيير في `config.json`):
  `GET /api/health`, `GET /api/agents`, `GET /api/diffs[/:id]`,
  `POST /api/diffs/:id/approve|reject`, `GET /api/logs`,
  `POST /api/agents/:id/stop`.
- **بثّ الأحداث (SSE)** على `GET /api/events`: يرسل `diff_proposed`،
  `log_line`، `agent_finished`. التطبيق يشترك فيه لاحقاً؛ النسخة الحالية
  تستخدم الاستطلاع الدوري (polling) كبديل بسيط.
- **اكتشاف UDP** على المنفذ `41234`: يردّ على `ABDF-AGENT-DISCOVER` برسالة
  JSON فيها `name`, `version`, `httpPort`, `host`. لا يرسل أي بيانات أخرى.
- **الحالة:** في الذاكرة فقط في v0.1 (وكلاء وتعديلات وسجلات تجريبية في
  `server.js` تحت `// ── Demo data ──`). الربط الحقيقي مع OpenCode/Codex
  يأتي في الخطوة التالية (انظر §4)، عبر قراءة ملفات الجلسة والسجلات فقط —
  لا تنفيذ أوامر من الوسيط نيابة عن الهاتف إلا تطبيق تعديل وافق عليه المستخدم.
- **المصادقة:** إن وُضع `auth.token` في `config.json`، يجب إرساله في ترويسة
  `Authorization: Bearer <token>` لكل طلبات `POST`. طلبات `GET` للقراءة
  مسموحة دون رمز على LAN (قابلة للتشديد في `config.json` عبر
  `auth.requireTokenForReads`).

## 3. تدفّق الموافقة على تعديل (المسار الحرج)

```
1. الوكيل يقترح تعديلاً        → الوسيط يسجّله بحالة pending
2. الهاتف يسأل GET /api/diffs  → يعرض الملفات والأسطر
3. المستخدم يضغط "موافقة"      → POST /api/diffs/:id/approve (+ Bearer token)
4. الوسيط يتحقق من الرمز       → يغيّر الحالة إلى approved
5. الوسيط يطبّق التعديل        → (في v0.1: يحدّث الحالة فقط؛
                                  في الربط الحقيقي: يكتب الملفات
                                  أو يرسل إشارة الموافقة للوكيل)
6. الوسيط يبثّ agent_finished / diff_applied عبر SSE
7. الهاتف يعرض تأكيداً + إشعاراً محلياً
```

**قاعدة لا تُكسر:** لا يوجد أي مسار يطبّق تعديلاً دون `POST /approve` صريح
من المستخدم. لا موافقة تلقائية، لا مهلة تنتهي بالموافقة.

## 4. الربط الحقيقي مع الوكلاء (الخطوة التالية)

| الوكيل | كيف يقرأه الوسيط (مقترح) |
|---|---|
| OpenCode | قراءة ملفات الجلسة في `~/.local/share/opencode/` + `git diff` للمجلد المراقَب |
| Codex | قراءة سجلات الجلسة وملفات الحالة الخاصة به + `git diff` |
| أي وكيل CLI | `git diff` + `git status` على `watchedPaths`، والسجلات من ملف يحدّده المستخدم في `config.json` |

كل هذه القراءات **قراءة فقط** ما عدا تطبيق تعديل موافَق عليه. الوسيط لا يرسل
أوامر نصية للوكيل في v0.1.

## 5. نموذج التهديد (Threat model)

| التهديد | التخفيف |
|---|---|
| شخص على نفس Wi-Fi يطبّق تعديلات | رمز Bearer مطلوب لكل `POST`؛ غيّره في `config.json` ولا تشاركه |
| تعريض الوسيط للإنترنت | لا تفعل ذلك. الوسيط مصمّم لـ LAN فقط؛ للوصول البعيد استخدم Tailscale أو SSH tunnel تملكه |
| تعديل خبيث يمرّ دون مراجعة | الواجهة تعرض الملفات والإحصاءات قبل الموافقة؛ لا موافقة تلقائية افتراضياً |
| سرقة رمز من الهاتف | الرمز يُخزَّن في التخزين الآمن للهاتف فقط؛ لا يُرسَل لأي خادم ثالث |
| تتبّع / تسريب بيانات | لا يوجد كود تحليلات أو تتبّع في التطبيق أو الوسيط إطلاقاً |

## 6. ما الذي لا يفعله هذا المشروع؟

- ليس وكيل برمجة ولا ينفّذ أوامر برمجية.
- لا يرسل كودك أو سجلاتك إلى أي سحابة.
- لا يجمع أي بيانات استخدام أو معرّفات جهاز.
- لا يوفّر نفقاً أو خادماً وسيطاً سحابياً.

## 7. الاختبار اليدوي السريع

```bash
# الوسيط
cd relay && node server.js
curl localhost:8787/api/health
curl localhost:8787/api/diffs
curl -X POST localhost:8787/api/diffs/diff-001/approve \
  -H "Authorization: Bearer change-me-in-config-json"

# التطبيق
cd app && flutter test        # اختبارات الوحدة
flutter run                   # ثم جرّب الاكتشاف والموافقة من الهاتف
```

---

# ARCHITECTURE (English summary)

The phone never talks to the agent directly. It talks to a small **Relay** on the
dev machine; only the relay reads the agent's files and logs. The phone is a
review-and-approve UI. The relay is dependency-free Node.js (`http` + `dgram`
only), serves a JSON API on `:8787`, an SSE stream on `/api/events`, and answers
UDP discovery on `:41234`. Nothing is applied without an explicit
`POST /api/diffs/:id/approve` from the user, protected by a Bearer token when
configured. There is no telemetry anywhere, and no cloud server of ours exists.
See the Arabic sections above for the full design, approval flow, threat model,
and the planned real integrations with OpenCode and Codex.
