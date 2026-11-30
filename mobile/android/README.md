# بناء Android — Android Build

> إعدادات البناء الحقيقية في [`../app/android`](../app/android) (ملفات Runner
> القياسية من Flutter). هذا الملف يشرح كيف تبني فقط.
>
> The real build config lives in [`../app/android`](../app/android)
> (standard Flutter Runner files). This file only explains how to build.

## المتطلبات

- Flutter 3.19+ و Dart 3.3+ (انظر `../app/pubspec.yaml`)
- Android SDK + أدوات سطر الأوامر (أو Android Studio)
- جهاز Android (Android 5.0+ / API 21 كحد أدنى مستهدف) أو محاكي، على نفس شبكة Wi-Fi التي يعمل عليها الوسيط

## البناء والتشغيل

```bash
cd ../app
flutter pub get
flutter run                    # تشغيل على جهاز متصل (وضع التطوير)
flutter build apk --release    # APK: build/app/outputs/flutter-apk/app-release.apk
flutter build appbundle        # AAB للنشر على Google Play
```

## ما الذي تم إعداده؟

| الملف | ماذا يفعل |
|---|---|
| `android/app/src/main/AndroidManifest.xml` | الأذونات: `INTERNET`، `ACCESS_NETWORK_STATE`، `ACCESS_WIFI_STATE`، `CHANGE_WIFI_MULTICAST_STATE` (لاستقبال بثّ UDP أثناء الاكتشاف)، `POST_NOTIFICATIONS` (إشعار انتهاء الوكيل، Android 13+). `usesCleartextTraffic` مفعّل لأن الوسيط HTTP محلي — انظر `NOTES.md`. |
| `android/app/src/main/kotlin/.../MainActivity.kt` | نقطة دخول Flutter (`FlutterActivity`)، الحزمة `com.abdfaith.agentremote`. |
| `android/app/build.gradle` | `applicationId com.abdfaith.agentremote`، إصدار `0.1.0+1` من `pubspec.yaml`. |
| `android/settings.gradle` + `build.gradle` + `gradle.properties` + `gradle/wrapper/` | إعداد Gradle القياسي (AGP 8.2.1، Kotlin 1.9.22، Gradle 8.3). |
| `android/app/src/main/res/mipmap-*/ic_launcher.png` | أيقونة التطبيق (مربّع تركوازي بعلامة صحّ — مؤقتة، استبدلها بأيقونة نهائية إن أردت). |
| `android/app/src/main/res/values/styles.xml` + `drawable/launch_background.xml` | شاشة الإطلاق (خلفية تركوازية). |

## التوقيع للإصدار (Release signing)

إعداد الإصدار الحالي يستخدم مفتاح التصحيح (`signingConfigs.debug`) كعنصر
نائب فقط حتى يعمل `flutter build apk --release`. **قبل أي نشر:**

1. أنشئ مفتاحاً خاصاً بك: `keytool -genkey -v -keystore ~/agent-remote.jks -keyalg RSA -keysize 2048 -validity 10000 -alias agentremote`
2. أنشئ `android/key.properties` (لا يُرسَل إلى git أبداً — انظر `.gitignore`):

   ```properties
   storePassword=<كلمة مرور المتجر>
   keyPassword=<كلمة مرور المفتاح>
   keyAlias=agentremote
   storeFile=<المسار الكامل إلى agent-remote.jks>
   ```
3. عدّل `android/app/build.gradle` ليقرأ `key.properties` ويستخدم
   `signingConfigs.release` بدل `debug`.

## ملاحظات

- أول تشغيل على جهاز حقيقي يطلب إذن الإشعارات (Android 13+) — وافق ليصلك إشعار انتهاء الوكيل.
- إن لم يظهر الوسيط تلقائياً: تأكد أن الهاتف وجهاز التطوير على نفس Wi-Fi، وأن الوسيط يعمل (`node server.js`)، أو أدخل عنوان IP يدوياً من شاشة **الوكلاء ← إعدادات الوسيط**.
- لا يوجد أي مفتاح API أو سرّ في إعدادات Android. رمز الوسيط يُدخل في التطبيق فقط.
