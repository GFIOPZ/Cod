# STATUS — MUNDO+ (v1.3.0 · build 5)

## الوضع الحالي
- المشروع كامل (SwiftUI، iOS 16+، XcodeGen) + GitHub Actions يبني IPA و TIPA تلقائياً.
- لا يوجد Xcode في بيئة العمل → البناء يتم عبر GitHub Actions.

## v1.3.0 (هذا الإصدار) — الأيقونة تفتح التطبيق نفسه مو رابط/إشارة مرجعية
- المشكلة: المستخدم يشوف الأيقونة كأنها «إشارة مرجعية» (bookmark) — الضغط عليها يفتح Safari/رابط مو التطبيق.
- السبب: `IconStore.apply` كان يكتب مفتاح `"URL": "https://mundo.local"` في `Info.plist` مال الـ WebClip.
  وجود `URL` يخلّي iOS يعامل الـ WebClip كإشارة مرجعية ويستعمل الرابط بدل `ApplicationBundleIdentifier`.
- الحل:
  - `apply` صار يكتب الـ WebClip بنفس طريقة Cowabunga Lite / Samae:
    `ApplicationBundleIdentifier` + `IsAppClip=false` + `FullScreen=true` +
    `ContentMode=UIWebClipContentModeRecommended` + `Title` + `IconIsPrecomposed=true` + `RemovalDisallowed=false`
    **وبدون أي مفتاح `URL`**.
  - `IconStore.migrateWebClipPlists`: يصلّح الـ WebClips القديمة (من نسخ ≤ 1.2.0) — يقرأ Info.plist
    ويشيل منه `URL`/`ClassicMode`/`IconIsScreenShotBased` ويكتب المفاتيح الصحيحة فوقها بنفس المكان.
    يشتغل تلقائياً من `IconStoreModel.runRepairIfNeeded` (مع فتح التطبيق / الرجوع للواجهة).
  - `IconEditorView`: بعد «استعادة الأيقونة الأصلية» صار يطلع زر «تحديث الشاشة الآن» (pendingRespring).
  - خيار الاستعادة موجود أصلاً: زر «استعادة» لكل أيقونة في الرئيسية + «استعادة الكل» + زر في المحرر.
- الإصدار: MARKETING_VERSION 1.3.0 / CURRENT_PROJECT_VERSION 5.

## v1.1.0 — ترقية التصميم + الثيمات
- طبقة تصميم جديدة `Sources/UI/GlassKit.swift`: خلفية ألوان متحركة (AmbientBackground)، ألواح زجاج شفاف مع
  حدود لامعة (GlassPanel)، أزرار كبسولية لامعة، شريط تبويبات زجاجي عائم، شاشة انتظار زجاجية.
- إعادة تصميم `Theme.swift` (نفس أسماء الـ API حتى ما تنكسر بقية الشاشات): MCard صار زجاجي، الأزرار والقوائم.
- `Sources/Core/ThemeEngine.swift`:
  - تعريف `MundoTheme` (اسم عربي/إنجليزي، رمز، 4 ألوان hex، نقشة) + 11 ثيم جاهز.
  - `ThemeLibrary` لحفظ الثيمات الخاصّة (Documents/mundo.themes.json).
  - `ThemeIconRenderer` يرسم أيقونة 1024×1024: خلفية متدرجة + توهج + نقشة (فيلم/خطوط/نقاط/شبكة) +
    رمز مطموس + بلاطة زجاج + رمز التطبيق (SF Symbol حسب bundle id/الاسم) + اسم التطبيق.
- `Sources/UI/ThemesView.swift`:
  - معرض الثيمات (بطاقات معاينة 3 أيقونات لكل ثيم).
  - شاشة تطبيق الثيم: بحث + تحديد متعدد (أي عدد تطبيقات) + تحديد الكل + معاينة مباشرة للأيقونات +
    زر تطبيق جماعي مع شريط تقدّم + رسالة نتيجة + عرض NeoSpring بعد النجاح.
  - شاشة إنشاء ثيم خاص (اسم، 8 لوحات ألوان، 14 رمز، 5 نقشات، معاينة مباشرة).
- `RootView`: 4 تبويبات (الرئيسية · الثيمات · الإعدادات · حول) + خلفية AmbientBackground.
- ترجمة عربية/إنجليزية لكل النصوص الجديدة.
- الإصدار: MARKETING_VERSION 1.1.0 / CURRENT_PROJECT_VERSION 2.

## v1.1.1 (هذا الإصدار) — إصلاح مخرَج البناء
- سبب «بيانات غير صحيحة»: الـ workflow كان يرفع الـ IPA كـ Artifact (GitHub يلزمه zip) + الـ zip كان
  يُبنى بـ `zip` على macOS فيضيف مجلد `__MACOSX` وخصائص ملفات، والـ binary كان بلا أي توقيع.
- الحل:
  - الـ zip صار `zip -qry -X` (بدون `__MACOSX`/خصائص) + فحص `unzip -t` وفحص وجود `Payload/MUNDOPlus.app/Info.plist`
    ووجود التنفيذي وأنه Mach-O arm64 قبل النشر.
  - توقيع ad-hoc عبر `ldid -S` للـ IPA العادي (يبقى «غير موقّع» بشهادة — بس الملف صالح لـ ESign/Feather).
  - الـ workflow ينشئ/يحدّث Release باسم `latest` وينشر أصول بأسماء ثابتة:
    `MUNDOPlus-unsigned.ipa` و `MUNDOPlus.tipa` → رابط تنزيل مباشر (مو zip) + يطبع الروابط في Summary.
  - أُضيف `CFBundleIconName = AppIcon` في Info.plist حتى تظهر أيقونة التطبيق.
  - الإصدار: MARKETING_VERSION 1.1.1 / CURRENT_PROJECT_VERSION 3.


## v1.2.0 (هذا الإصدار) — الأيقونة الأصلية ترجع بعد ما يتحدّث التطبيق
- المشكلة: بعد تثبيت ثيم على Safari / الكاميرا (أيقوناتهن أصلاً مو موجودة على الشاشة الرئيسية)،
  رجعت صورتهن الأصلية على آخر صفحة (وأيقونة Safari الأصلية بالـ dock) — النظام نفسه رجّعها.
- السبب: `apply` يبدّل الـ bundle id بمعرّف الـ WebClip مرّة واحدة بس. لما التطبيق يتحدّث من
  آب ستور (أو SpringBoard يعيد بناء التخطيط)، النظام يشوف «التطبيق ما إله أيقونة على الشاشة»
  فيضيف الأيقونة الأصلية من جديد لآخر صفحة.
- الحل:
  - `IconStore.repairIfNeeded`: يقرأ السجلات اللي عليها `hideOriginal`، وإذا لقى أيقونة التطبيق
    الأصلي رجعت → يشيلها إذا الأيقونة المخصّصة موجودة، أو يستبدلها بمعرّف الـ WebClip إذا مو موجودة،
    ويحذف أي تكرار (dedupe). الأيقونة اللي المستخدم شالها بنفسه من الشاشة ما يرجّعها (ما نلمسها).
  - `IconStoreModel.runRepairIfNeeded` + `repairedBundleIDs`: يُستدعى تلقائياً من `refreshApps`
    ومن `scenePhase == .active` (كل ما يرجع التطبيق للواجهة) — يعني يصلّح نفسه بدون تدخّل.
  - `HomeView.repairCard`: بطاقة تظهر لمّا يصير إصلاح («رجعت أيقونة أصلية — صلّحناها» + أسماء
    التطبيقات) مع زر «تحديث الشاشة» يفتح `NeoSpring`.
  - `swapInIconState` / `replaceValue` / `removeValue` / `dedupeIdentifier` / `containsIdentifier`
    صارتوا عامّين على أي شجرة plist (dict أو array أو string) بدل ما يعتمدوا على `iconLists` بس —
    حتى يشتغلوا مع أي تخطيط جديد في iOS 26.
  - `scanHomeScreenApps` يجمع الـ bundle ids من أي مكان بالشجرة (مو بس `iconLists`).
- الإصدار: MARKETING_VERSION 1.2.0 / CURRENT_PROJECT_VERSION 4.

## ملاحظات
- ما نزلنا نسخة على الجهاز (ما عندنا iPhone/Xcode) — الاختبار على جهاز المستخدم.
- البناء من GitHub Actions (macos-15) عبر موقع ghpush (https://ghpush-7q2x.web.zaka.live).

## ما تم استبعاده / ملاحظات
- لم يتم بناء IPA محلياً (لا Xcode) — يُبنى من GitHub Actions (macos-15 / Xcode 16).
- لا نستخدم واجهة `.glassEffect` الأصلية (تحتاج Xcode 26+) — الزجاج مرسوم بـ SwiftUI materials فيشتغل على iOS 16+.
- الشاشة الزجاجية تعمل على كل الإصدارات؛ الشكل الأقرب لـ iOS 27 يكون على iOS 26/27 نفسه.
