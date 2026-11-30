# بناء iOS — iOS Build

> إعدادات البناء الحقيقية في [`../app/ios`](../app/ios) (ملفات Runner
> القياسية من Flutter). هذا الملف يشرح كيف تبني فقط.
>
> The real build config lives in [`../app/ios`](../app/ios) (standard
> Flutter Runner files). This file only explains how to build.

## المتطلبات

- **macOS + Xcode 15+** — بناء iOS مستحيل على Windows أو Linux.
- Flutter 3.19+ و Dart 3.3+ (انظر `../app/pubspec.yaml`)
- CocoaPods (`sudo gem install cocoapods` أو عبر Homebrew)
- حساب Apple Developer **للتثبيت على جهاز حقيقي** (مجاني يكفي للتطوير على جهازك؛ النشر على App Store يحتاج العضوية المدفوعة)
- iPhone أو محاكي iOS 12.0+، على نفس شبكة Wi-Fi التي يعمل عليها الوسيط

## البناء والتشغيل

```bash
cd ../app
flutter pub get
flutter run                    # تشغيل على محاكي أو iPhone متصل (وضع التطوير)
flutter build ios --release    # ثم افتح ios/Runner.xcworkspace في Xcode
                               # واختر Product ← Archive للنشر
```

أول بناء يشغّل `pod install` تلقائياً لتثبيت حزم `flutter_local_notifications`
و `shared_preferences` و `http` (لا كود تتبّع فيها — كلها محلية).

## ما الذي تم إعداده؟

| الملف | ماذا يفعل |
|---|---|
| `ios/Runner.xcodeproj/project.pbxproj` | مشروع Xcode: هدفا `Runner` (التطبيق) و `Flutter` (تجميع محرك Flutter)، إعدادات Debug / Release / Profile. |
| `ios/Runner/AppDelegate.swift` | نقطة دخول Flutter (`FlutterAppDelegate`). |
| `ios/Runner/Info.plist` | اسم العرض «التحكّم بالوكلاء»، `NSLocalNetworkUsageDescription` (إذن الشبكة المحلية — بدونه لا يعمل الاكتشاف)، واستثناء App Transport Security للـ HTTP المحلي (انظر `NOTES.md`). |
| `ios/Runner/Runner-Bridging-Header.h` | جسر Swift/Obj-C القياسي. |
| `ios/Podfile` | منصة iOS 12.0، تثبيت كل حزم Flutter. |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/` | أيقونة التطبيق بكل المقاسات (مربّع تركوازي بعلامة صحّ — مؤقتة، استبدلها بأيقونة نهائية إن أردت). |
| `ios/Runner/Base.lproj/Main.storyboard` + `LaunchScreen.storyboard` | شاشة الإطلاق (خلفية تركوازية) ونقطة دخول واجهة Flutter. |

## التوقيع (Signing)

1. افتح `ios/Runner.xcworkspace` في Xcode (وليس `Runner.xcodeproj`).
2. اختر هدف **Runner ← Signing & Capabilities**.
3. فعّل **Automatically manage signing** واختر فريقك (Team) — حساب Apple الخاص بك.
4. `PRODUCT_BUNDLE_IDENTIFIER` هو `com.abdfaith.agentremote` — إن كان محجوزاً، غيّره في Xcode وفي `Info.plist` معاً.

## أذونات iOS عند أول تشغيل

- **الشبكة المحلية:** يظهر تنبيه نظام «يسمح "التحكّم بالوكلاء" بالبحث عن الأجهزة على شبكتك المحلية؟» — وافق، وإلا لن يكتشف التطبيقُ الوسيطَ أبداً. إن رفضت بالخطأ: الإعدادات ← التطبيق ← الشبكة المحلية ← فعّلها.
- **الإشعارات:** انظر `NOTES.md` — إذن الإشعارات على iOS غير مفعّل بعد في الكود (فجوة معروفة في `lib/services/notifications.dart`)، لذا لن يظهر تنبيه الإشعارات حتى يُصلح ذلك.

## ملاحظات

- لا يوجد أي مفتاح API أو سرّ في إعدادات iOS. رمز الوسيط يُدخل في التطبيق فقط.
- إن لم يظهر الوسيط تلقائياً: تأكد أن الـ iPhone وجهاز التطوير على نفس Wi-Fi، وأن إذن الشبكة المحلية مفعّل، أو أدخل عنوان IP يدوياً من شاشة **الوكلاء ← إعدادات الوسيط**.
- البناء لم يُجرَّب على macOS بعد في هذا المستودع — أول من يبنيه على جهاز Mac حقيقي يُبلِغ عن النتيجة (انظر `MOBILE.md` — قسم «ما لم يُتحقَّق بعد»).
