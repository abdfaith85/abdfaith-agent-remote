# تطبيق الهاتف — Mobile App

> **تطبيق الهاتف الحقيقي يعيش في `../app` (Flutter). هذا المجلد `mobile/` هو نقطة
> الدخول الموثّقة للهاتف فقط: اقرأ هنا، ثم ابنِ من `../app`.**

---

## ما هذا التطبيق؟

**Abdfaith Agent Remote** هو جهاز تحكّم عن بُعد لوكلاء البرمجة على جهازك، من هاتفك:

- **الوكلاء** — شاهد حالة كل وكيل (يعمل / خامل / منتهٍ / خطأ) وأوقفه عند الحاجة.
- **التعديلات** — راجع التعديلات المقترحة (Diffs) ووافق عليها أو ارفضها، تعديلاً تعديلاً.
- **السجلات** — تابع سجلات الوكيل لحظة بلحظة.
- **الإشعارات** — إشعار محلي على هاتفك عند انتهاء الوكيل من مهمة.

**قاعدة لا تُكسر:** لا شيء يُطبَّق دون موافقتك الصريحة من الهاتف.

---

## المبادئ

| المبدأ | ماذا يعني عملياً |
|---|---|
| **الشبكة المحلية أولاً (LAN-first)** | يكتشف التطبيقُ الوسيطَ تلقائياً عبر بثّ UDP على نفس شبكة Wi-Fi (المنفذ 41234)، ثم يتحدث معه عبر HTTP على المنفذ 8787. بياناتك لا تغادر بيتك. |
| **لا تتبّع (No telemetry)** | لا تحليلات، لا معرّفات جهاز، لا حساب سحابي، لا إرسال بيانات لأي طرف ثالث. راجع الكود بنفسك. |
| **عربي أولاً (Arabic-first, RTL)** | الواجهة عربية بالكامل وباتجاه RTL، مع دعم الإنجليزية. اسم التطبيق على الهاتف: «التحكّم بالوكلاء». |
| **لا مفاتيح في الكود** | لا مفاتيح API ولا كلمات مرور في التطبيق. رمز الوسيط (إن فعّلته) تدخله أنت في الإعدادات ويُحفظ على جهازك فقط. |

---

## أين الكود؟

```
abdfaith-agent-remote/
├── app/                  # ← تطبيق Flutter (Android + iOS من قاعدة كود واحدة)
│   ├── lib/              #    الشاشات والخدمات (agents / diffs / logs)
│   ├── android/          #    إعدادات بناء Android (Runner)
│   └── ios/              #    إعدادات بناء iOS (Runner)
├── mobile/               # ← أنت هنا: توثيق الهاتف فقط
│   ├── android/README.md #    بناء Android
│   ├── ios/README.md     #    بناء iOS
│   └── NOTES.md          #    ملاحظات الأذونات والفجوات المعروفة
├── relay/                # الوسيط Node.js (يعمل على جهاز التطوير)
└── MOBILE.md             # دليل البناء والتشغيل الكامل (في جذر المشروع)
```

---

## البناء السريع

### Android

```bash
cd ../app
flutter pub get
flutter run                 # على جهاز أو محاكي متصل
flutter build apk --release # ملف APK للتثبيت
```

التفاصيل: [`android/README.md`](android/README.md)

### iOS (يحتاج macOS + Xcode)

```bash
cd ../app
flutter pub get
flutter run                 # على جهاز iPhone أو محاكي
flutter build ios --release # ثم الأرشفة من Xcode
```

التفاصيل: [`ios/README.md`](ios/README.md)

### الوسيط أولاً

التطبيق بلا فائدة دون الوسيط. شغّله على جهاز التطوير قبل فتح التطبيق:

```bash
cd ../relay
cp config.example.json config.json
node server.js
```

ثم افتح التطبيق على نفس شبكة Wi-Fi وسيكتشف الوسيط تلقائياً. التفاصيل في
`../README.md` و `../ARCHITECTURE.md`.

---

# Mobile App (English)

> **The real phone app lives in `../app` (Flutter). This `mobile/` folder is
> only the documented entry point for mobile: read here, then build from
> `../app`.**

**Abdfaith Agent Remote** is a remote control for the coding agents on your
machine, from your phone:

- **Agents** — see every agent's status (running / idle / finished / error) and stop one.
- **Diffs** — review proposed diffs and approve or reject them, one by one.
- **Logs** — follow an agent's logs live.
- **Notifications** — a local notification on your phone when an agent finishes.

**Unbreakable rule:** nothing is applied without your explicit approval from the phone.

## Principles

| Principle | What it means in practice |
|---|---|
| **LAN-first** | The app discovers the relay automatically via UDP broadcast on the same Wi-Fi (port 41234), then talks HTTP on port 8787. Your data never leaves your home. |
| **No telemetry** | No analytics, no device IDs, no cloud account, no data sent to any third party. Read the code yourself. |
| **Arabic-first, RTL** | The UI is fully Arabic, right-to-left, with English support. App name on the phone: «التحكّم بالوكلاء». |
| **No keys in code** | No API keys or passwords in the app. The relay token (if you enable one) is entered by you in Settings and stored on your device only. |

## Quick build

```bash
cd ../app
flutter pub get
flutter run                  # Android device/emulator or iOS simulator
flutter build apk --release  # Android APK
flutter build ios --release  # iOS (macOS + Xcode only)
```

See [`android/README.md`](android/README.md), [`ios/README.md`](ios/README.md),
and the full guide in `../MOBILE.md`.
