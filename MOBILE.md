# MOBILE — دليل الهاتف (Android + iOS)

> **Abdfaith Agent Remote على الهاتف: Android و iOS من قاعدة كود Flutter واحدة.**
>
> التطبيق الحقيقي في [`app/`](app/) — هذا الملف دليل البناء والتشغيل فقط.
> نقطة دخول الهاتف الموثّقة: [`mobile/README.md`](mobile/README.md).

---

## ما يفعله التطبيق

جهاز تحكّم عن بُعد لوكلاء البرمجة (OpenCode / Codex / أي وكيل CLI) على جهازك:

1. **الوكلاء** — حالة كل وكيل (يعمل / خامل / منتهٍ / خطأ) وإيقافه.
2. **التعديلات** — مراجعة التعديلات المقترحة والموافقة عليها أو رفضها، تعديلاً تعديلاً.
3. **السجلات** — متابعة سجلات الوكيل لحظة بلحظة.
4. **الإشعارات** — إشعار محلي عند انتهاء الوكيل من مهمة.

**قاعدة لا تُكسر:** لا شيء يُطبَّق دون موافقتك الصريحة من الهاتف. لا موافقة
تلقائية، لا مهلة تنتهي بالموافقة.

---

## المتطلبات

| | Android | iOS |
|---|---|---|
| نظام البناء | Linux / macOS / Windows | **macOS فقط** |
| Flutter | 3.19+ ، Dart 3.3+ | 3.19+ ، Dart 3.3+ |
| أدوات إضافية | Android SDK (أو Android Studio) | Xcode 15+ ، CocoaPods |
| الجهاز | Android 5.0+ (API 21 مستهدف) أو محاكي | iPhone / iPad iOS 12.0+ أو محاكي |
| الوسيط | Node.js 18+ على جهاز التطوير (`relay/`) | نفسه |
| الشبكة | نفس شبكة Wi-Fi التي يعمل عليها الوسيط | نفس شبكة Wi-Fi التي يعمل عليها الوسيط |

لا حاجة لحساب سحابي، ولا اشتراك، ولا مفاتيح API في التطبيق.

---

## البناء والتشغيل

### أولاً: شغّل الوسيط (على جهاز التطوير)

```bash
cd relay
cp config.example.json config.json
# عدّل config.json: المنفذ (8787 افتراضياً)، المجلدات المراقبة، الرمز
node server.js
```

### Android

```bash
cd app
flutter pub get
flutter run                    # جهاز أو محاكي متصل
flutter build apk --release    # build/app/outputs/flutter-apk/app-release.apk
flutter build appbundle        # AAB للنشر على Google Play
```

أو من **Android Studio**: افتح `app/android/`، ثم Run.

### iOS (macOS + Xcode فقط)

```bash
cd app
flutter pub get
flutter run                    # محاكي أو iPhone متصل
flutter build ios --release    # ثم Product ← Archive من Xcode للنشر
```

أو من **Xcode**: افتح `app/ios/Runner.xcworkspace` (وليس `.xcodeproj`)،
فعّل **Automatically manage signing** واختر فريقك، ثم Run.

تفاصيل كل منصة: [`mobile/android/README.md`](mobile/android/README.md)
و [`mobile/ios/README.md`](mobile/ios/README.md).

---

## تكافؤ الميزات (Feature parity)

قاعدة الكود واحدة (`app/lib/`)، لذا الميزات متطابقة — والفروق الوحيدة في
المنصة نفسها:

| الميزة | Android | iOS | ملاحظة |
|---|---|---|---|
| شاشات الوكلاء / التعديلات / السجلات | ✅ | ✅ | نفس الكود |
| اكتشاف الوسيط على LAN (UDP 41234) | ✅ | ✅ | iOS يطلب إذن «الشبكة المحلية» عند أول تشغيل |
| الموافقة / الرفض على التعديلات | ✅ | ✅ | عبر API الوسيط + رمز Bearer |
| الوضع الداكن / الفاتح | ✅ | ✅ | |
| الإشعار المحلي عند انتهاء الوكيل | ✅ | ⚠️ | **iOS معطّل حالياً** — `lib/services/notifications.dart` يهيّئ Android فقط؛ يحتاج `DarwinInitializationSettings` وطلب إذن iOS (انظر `mobile/NOTES.md` §3.1) |
| إدخال الوسيط يدوياً بالـ IP | ✅ | ✅ | من شاشة الوكلاء ← إعدادات الوسيط |
| واجهة عربية RTL | ✅ | ✅ | `Locale('ar')` + `TextDirection.rtl` في `lib/main.dart` |

---

## العربية أولاً (RTL)

- الواجهة عربية بالكامل وباتجاه RTL (`locale: ar`، و `Directionality.rtl`).
- اسم التطبيق على الهاتف في المنصتين: **«التحكّم بالوكلاء»**
  (Android: `android:label` في `AndroidManifest.xml`؛ iOS: `CFBundleDisplayName`
  في `Info.plist`).
- لغة التطوير في مشروع Xcode هي `ar` (`CFBundleDevelopmentRegion`).
- العناوين والأرقام التقنية (عناوين IP، المنافذ) تُعرض باتجاه LTR داخل الواجهة.

---

## الشبكة المحلية أولاً، ولا تتبّع

- **LAN-first:** الاكتشاف ببثّ UDP على المنفذ 41234، والاتصال HTTP على المنفذ
  8787 — كلاهما على شبكتك المحلية. بياناتك لا تغادر بيتك.
- **لا تتبّع:** لا كود تحليلات، لا معرّفات جهاز، لا حساب سحابي، لا إرسال
  بيانات لأي طرف ثالث — في التطبيق وفي الوسيط.
- **لا مفاتيح في الكود:** رمز الوسيط (إن فعّلته في `relay/config.json`)
  تدخله أنت في إعدادات التطبيق ويُحفظ على جهازك فقط.
- **HTTP محلي مقصود:** الوسيط HTTP عادي لأن الوسيط مصمَّم لـ LAN فقط ولا
  يتعرض للإنترنت. لذلك فُعّل `usesCleartextTraffic` على Android واستثناء
  ATS على iOS (انظر `mobile/NOTES.md` §2). للوصول من خارج البيت استخدم
  نفقاً تملكه (Tailscale أو SSH tunnel) — لا نوفّر نفقاً مدمجاً.

---

## هيكل ملفات الهاتف

```
app/
├── lib/                        # كود Flutter المشترك (المنصتان)
├── android/                    # إعدادات بناء Android (Runner)
│   ├── app/build.gradle        #   applicationId com.abdfaith.agentremote
│   ├── app/src/main/AndroidManifest.xml   # الأذونات (INTERNET…)
│   ├── app/src/main/kotlin/.../MainActivity.kt
│   └── app/src/main/res/       #   الأيقونة + شاشة الإطلاق
├── ios/                        # إعدادات بناء iOS (Runner)
│   ├── Runner.xcodeproj/       #   مشروع Xcode (Runner + Flutter)
│   ├── Runner/AppDelegate.swift
│   ├── Runner/Info.plist      #   إذن الشبكة المحلية + ATS
│   ├── Runner/Assets.xcassets/ #   الأيقونة
│   └── Podfile
mobile/                         # توثيق الهاتف (نقطة الدخول)
├── README.md                   #   نظرة عامة (عربي + English)
├── android/README.md           #   بناء Android والتوقيع
├── ios/README.md               #   بناء iOS والتوقيع والأذونات
└── NOTES.md                    #   الأذونات والفجوات المعروفة
```

---

## ما لم يُتحقَّق بعد

- **لم يُبنَ التطبيق هنا:** لا Flutter SDK ولا Xcode على هذا الجهاز — كل
  الملفات أُنشئت يدوياً على قالب Flutter 3.19 القياسي وفُحصت نحوياً فقط
  (plists و XML و JSON صالحة، وكل معرّفات `project.pbxproj` محلولة).
- **اكتشاف LAN لم يُختبَر طرفاً بطرف** من هاتف حقيقي مع الوسيط.
- **إشعارات iOS معطّلة** حتى إصلاح `notifications.dart` (انظر أعلاه).
- **توقيع الإصدار:** إعداد Android يستخدم مفتاح التصحيح كعنصر نائب؛ أنشئ
  مفتاح إصدار خاصاً بك قبل أي نشر (الخطوات في `mobile/android/README.md`).
  على iOS فعّل التوقيع التلقائي بفريق Apple الخاص بك.

---

# MOBILE (English)

**Abdfaith Agent Remote on the phone: Android and iOS from one Flutter codebase.**
The real app is in [`app/`](app/) — this file is only the build/run guide.
Documented mobile entry point: [`mobile/README.md`](mobile/README.md).

## What the app does

A remote control for the coding agents (OpenCode / Codex / any CLI agent) on your machine:

1. **Agents** — each agent's status (running / idle / finished / error) and stop it.
2. **Diffs** — review proposed diffs and approve or reject them, one by one.
3. **Logs** — follow an agent's logs live.
4. **Notifications** — a local notification when an agent finishes a task.

**Unbreakable rule:** nothing is applied without your explicit approval from the phone. No auto-approval, no timeout that defaults to approval.

## Requirements

| | Android | iOS |
|---|---|---|
| Build host | Linux / macOS / Windows | **macOS only** |
| Flutter | 3.19+, Dart 3.3+ | 3.19+, Dart 3.3+ |
| Extra tools | Android SDK (or Android Studio) | Xcode 15+, CocoaPods |
| Device | Android 5.0+ (API 21 targeted) or emulator | iPhone / iPad iOS 12.0+ or simulator |
| Relay | Node.js 18+ on the dev machine (`relay/`) | same |
| Network | Same Wi-Fi as the relay | Same Wi-Fi as the relay |

No cloud account, no subscription, no API keys in the app.

## Build & run

Start the relay first (on the dev machine): `cd relay && node server.js`.

```bash
cd app
flutter pub get
flutter run                    # Android device/emulator or iOS simulator
flutter build apk --release    # Android APK
flutter build appbundle        # Android AAB for Google Play
flutter build ios --release    # iOS (macOS + Xcode), then Archive from Xcode
```

Per-platform details: [`mobile/android/README.md`](mobile/android/README.md),
[`mobile/ios/README.md`](mobile/ios/README.md).

## Feature parity

One shared codebase (`app/lib/`), so features are identical — the only
differences are platform-level (see the table above): LAN discovery works on
both (iOS asks for Local Network permission on first launch); local
"agent finished" notifications work on Android, and are **currently disabled
on iOS** — `lib/services/notifications.dart` initialises Android only and
needs `DarwinInitializationSettings` plus an iOS permission request
(see `mobile/NOTES.md` §3.1).

## Arabic-first (RTL)

The UI is fully Arabic, right-to-left (`locale: ar`, `Directionality.rtl` in
`lib/main.dart`). App name on both platforms: **«التحكّم بالوكلاء»**.
Technical strings (IPs, ports) render LTR inside the UI.

## LAN-first, no telemetry

Discovery is a UDP broadcast on port 41234 and the connection is HTTP on
port 8787 — both on your local network; your data never leaves your home.
No analytics, no device IDs, no cloud account, no data sent to any third
party — in the app or the relay. No keys in code: the relay token (if you
enable one in `relay/config.json`) is entered by you in the app's Settings
and stored on your device only. Plain HTTP on the LAN is intentional in
v0.1 (the relay is LAN-only by design); for remote access use your own
tunnel (Tailscale or an SSH tunnel).

## Not yet verified

- **Not compiled here:** no Flutter SDK or Xcode on this machine — files were
  created by hand from the standard Flutter 3.19 template and only syntax-checked
  (plists, XML and JSON valid; every `project.pbxproj` ID resolves).
- **LAN discovery not tested end-to-end** from a real phone against the relay.
- **iOS notifications disabled** until `notifications.dart` is fixed (see above).
- **Release signing:** Android uses the debug key as a placeholder — create your
  own release key before publishing (steps in `mobile/android/README.md`).
  On iOS enable automatic signing with your own Apple team.
