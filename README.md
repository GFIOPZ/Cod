# MUNDO+ · by hassany

تطبيق iPhone لتغيير أيقونات التطبيقات على الشاشة الرئيسية بأي صورة تختارها من المعرض، أو بثيم احترافي كامل يغطي كل تطبيقاتك بضغطة. نسخ احتياطي تلقائي للتصميم قبل أول تغيير.

الشعار: **بدّل أيقونات جهازك بطريقتك الخاصة**

## المزايا

- **الرئيسية**: تعرض تطبيقات الشاشة الرئيسية → اختر التطبيق → اختر صورة من المعرض → قص مربع بالتكبير والسحب → تتغير الأيقونة.
- **الثيمات (جديد 1.1.0)**: 11 ثيم احترافي جاهز (زجاج سائل · سينما · قتالي · أسود ذهبي · نيون · زمردي · جليدي · ذهبي صحراوي · سباق · ملكي · وردي) — تختار الثيم، تحدد أي عدد من التطبيقات (خمسة أو أكثر) وتطبّقها كلها بضغطة واحدة. كل أيقونة تُرسم لحظياً (1024×1024) بخلفية الثيم + رمز التطبيق + اسمه بنفس الهوية.
- **ثيم خاص**: تبني ثيم بلونك ورمزك ونقشتك وتحفظه عندك.
- **تصميم Liquid Glass (جديد 1.1.0)**: واجهة زجاجية بأسلوب iOS 26/27 — ألواح شفافة مع انعكاسات ضوئية وخلفية ألوان متحركة وشريط تبويبات عائم.
- **نسخة احتياطية آمنة**: قبل أول تعديل يتم حفظ نسخة من `IconState.plist` و`DesiredIconState.plist`، مع زر استرجاع لكل أيقونة أو استرجاع الكل.
- **الإعدادات**: الصورة الافتراضية + الاسم الافتراضي للأيقونة، واختيار اللغة (العربية / English)، والاهتزاز.
- **حول**: اسم المطور `hassany` ووصف التطبيق والإصدار.

## البناء (GitHub Actions → IPA غير موقّع)

المستودع يحتوي على `.github/workflows/build.yml` يبني تلقائياً عند كل Push على `main` (أو من تبويب Actions → Run workflow):

1. ارفع المشروع إلى GitHub (المستودع لازم يكون **عام / Public** حتى تشتغل دقائق macOS مجاناً).
2. بعد ما يخلص البناء، الـ workflow ينشر الإصدار بنفسه في صفحة **Releases** باسم `latest` مع رابط تنزيل مباشر للملفات (ملفات `.ipa` حقيقية، مو zip):

   - `https://github.com/<USER>/<REPO>/releases/download/latest/MUNDOPlus-unsigned.ipa`
   - `https://github.com/<USER>/<REPO>/releases/download/latest/MUNDOPlus.tipa`

3. نفس الروابط تظهر بملخّص آخر خطوة بالـ Action (Summary).

الـ IPA غير موقّع (فقط توقيع ad-hoc حتى يبقى الملف صالح) — نزّله ووقّعه بشهادتك في **ESign / Feather / Sideloadly** ثم ثبّته.

> ملاحظة: قسم Artifacts في GitHub يحوّل أي مخرَج إلى zip دائماً — فاستخدم رابط **Releases** أعلاه لتنزيل `.ipa` مباشرة.

## التثبيت

- **Tipa**: ثبّته بـ TrollStore (يحفظ صلاحيات `no-sandbox` فيتيح الكتابة المباشرة على ملفات SpringBoard).
- **IPA العادي**: يحتاج هوية توقيع (AltStore / Sideloadly) مع صلاحية تتيح وصول hotd0g helper لكتابة ملفات SpringBoard. على أجهزة غير المدعومة لا يستطيع التطبيق التعديل، لكن المعاينة والقائمة تعمل.

## البنية

```
Sources/
  App/        نقطة الدخول والواجهة الرئيسية (Tabs)
  Core/       Hotd0g.swift (طبقة الـ sandbox escape)، IconStore.swift (WebClip + IconState + Backup)
              ThemeEngine.swift (الثيمات + رسم الأيقونات)، ImageTools.swift، SettingsStore.swift،
              AppCatalog.swift، Localization.swift
  UI/         GlassKit.swift (طبقة الزجاج والتفاعل)، ThemesView.swift (معرض الثيمات + التطبيق الجماعي + الثيم الخاص)،
              HomeView، IconEditorView (PhotosPicker + قص مربع)، SettingsView، AboutView، NeoSpringView
  Access/     Hotd0gShim.h/.m (Objective-C) + Bridging Header
project.yml   مشروع XcodeGen (iOS 16+، Swift 5)
```

## الترخيص

GPL-3.0 — المشروع يبني على أعمال Facet و hotd0g (Simon Münch) و NeoSpring، مع الإشارة لكل منها.
