# ملاحظات الهاتف — Mobile Notes

> ملاحظات الأذونات والشبكة والفجوات المعروفة الخاصة بهدفي Android و iOS.
> هذا الملف **إضافة فقط** — لم يُعدَّل أي ملف موجود من أجل هذه الملاحظات.

## 1. الأذونات — ماذا طُلب وأين؟

### Android (`app/android/app/src/main/AndroidManifest.xml`)

| الإذن | لماذا؟ |
|---|---|
| `INTERNET` | التحدث مع الوسيط عبر HTTP على الشبكة المحلية. بدونه لا يعمل التطبيق إطلاقاً. |
| `ACCESS_NETWORK_STATE` | معرفة حالة الاتصال (Wi-Fi متصل أم لا) قبل محاولة الاكتشاف. |
| `ACCESS_WIFI_STATE` | قراءة شبكة Wi-Fi الحالية أثناء الاكتشاف. |
| `CHANGE_WIFI_MULTICAST_STATE` | استقبال ردّ الوسيط على بثّ UDP أثناء اكتشاف LAN (المنفذ 41234). |
| `POST_NOTIFICATIONS` | إشعار «انتهى الوكيل» المحلي (Android 13+ — يُطلب وقت التشغيل عبر `flutter_local_notifications`). |

### iOS (`app/ios/Runner/Info.plist`)

| المفتاح | لماذا؟ |
|---|---|
| `NSLocalNetworkUsageDescription` | **إلزامي منذ iOS 14.** بدونه يحجب النظامُ حركة الشبكة المحلية بصمت ولا يكتشف التطبيقُ الوسيطَ أبداً. النص المعروض للمستخدم عربي. |
| `NSAppTransportSecurity` (`NSAllowsLocalNetworking` + `NSAllowsArbitraryLoads`) | الوسيط HTTP عادي على LAN بتصميم المشروع (لا سحابة). `NSAllowsArbitraryLoads` ضروري لحالة الإدخال اليدوي لأي IP محلي. عند إضافة TLS محلي للوسيط لاحقاً (خارطة الطريق في `ARCHITECTURE.md`)، يُحذف `NSAllowsArbitraryLoads` ويبقى الاستثناء المحلي فقط. |

## 2. HTTP غير مشفّر على LAN — قرار مقصود (مؤقت)

الوسيط HTTP عادي، والتطبيق يتصل به عبر `http://<ip>:8787`:

- **Android:** `android:usesCleartextTraffic="true"` في `AndroidManifest.xml`.
- **iOS:** استثناء ATS أعلاه.

هذا مقصود في v0.1 لأن الوسيط مصمَّم للشبكة المحلية فقط ولا يتعرض للإنترنت
أبداً (انظر `ARCHITECTURE.md` — نموذج التهديد). لا تستخدم التطبيق عبر
الإنترنت المفتوح؛ للوصول البعيد استخدم نفقاً تملكه (Tailscale أو SSH tunnel)
وأدخل عنوانه في التطبيق.

## 3. فجوات معروفة — تحتاج تعديل كود Dart (لم تُصلح هنا عمداً)

هذا المشروع يمنع تعديل الملفات الموجودة في هذه المهمة، لذا تُوثَّق الفجوات
هنا لتُصلح في خطوة لاحقة:

### 3.1 إشعارات iOS غير مفعّلة بعد

`app/lib/services/notifications.dart` يهيّئ `flutter_local_notifications`
لـ Android فقط (`AndroidInitializationSettings`) ويطلب إذن الإشعارات على
Android فقط (`requestNotificationsPermission`). على iOS:

- لا يوجد `DarwinInitializationSettings`، ولا طلب إذن iOS
  (`requestPermissions(alert:badge:sound:)`).
- النتيجة: `agentFinished()` لن يعرض شيئاً على iPhone حتى يُضاف ذلك.
- الإصلاح (Dart فقط، بلا أي تغيير أصلي): إضافة إعدادات داروين وطلب الإذن
  في `LocalNotifier.init()`، و `DarwinNotificationDetails` في `agentFinished()`.

### 3.2 الحد الأدنى لـ Android

`app/android/app/build.gradle` يستخدم `flutter.minSdkVersion` من Flutter SDK
(الافتراضي 19 في Flutter 3.19). حزم الإشعارات والاكتشاف تعمل بأمان من
API 21 فأعلى. إن فشل البناء برسالة عن `minSdkVersion`، ثبّت
`minSdkVersion 21` صراحة في `defaultConfig`.

### 3.3 الأيقونات مؤقتة

أيقونات Android (`mipmap-*/ic_launcher.png`) و iOS (`AppIcon.appiconset`)
أُنشئت كعناصر نائبة أصلية بسيطة (مربّع تركوازي `#0F766E` بعلامة صحّ) حتى
تبني المشاريع دون ملفات ناقصة. استبدلها بأيقونة نهائية عبر
`flutter_launcher_icons` أو من Android Studio / Xcode متى أردت.

## 4. تطابق الهوية بين المنصتين

| العنصر | Android | iOS |
|---|---|---|
| المعرّف | `applicationId com.abdfaith.agentremote` | `PRODUCT_BUNDLE_IDENTIFIER com.abdfaith.agentremote` |
| اسم العرض | `android:label="التحكّم بالوكلاء"` | `CFBundleDisplayName="التحكّم بالوكلاء"` |
| الإصدار | `version 0.1.0+1` من `pubspec.yaml` | `$(FLUTTER_BUILD_NAME)` / `$(FLUTTER_BUILD_NUMBER)` من `pubspec.yaml` |
| لغة التطوير | — | `CFBundleDevelopmentRegion = ar` |

غيّر المعرّف في المنصتين معاً إن غيّرته في إحداهما، وإلا انكسرت أي
مشاركة مستقبلية (روابط، إشعارات، متجر).

## 5. ما لم يُتحقَّق بعد (انظر أيضاً `MOBILE.md`)

- لم يُبنَ التطبيق هنا: لا Flutter SDK ولا Xcode على هذا الجهاز.
- اكتشاف LAN (بثّ UDP 41234) لم يُختبَر طرفاً بطرف مع الوسيط من هاتف حقيقي.
- إشعار «انتهى الوكيل» على iOS معطّل حتى إصلاح 3.1 أعلاه.
