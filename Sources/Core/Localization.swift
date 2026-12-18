// SPDX-License-Identifier: GPL-3.0-only
//
//  Localization.swift
//  MUNDO+
//
//  Tiny two-language store (Arabic + English) with live switching.
//

import SwiftUI
import Combine

final class LanguageStore: ObservableObject {
    static let shared = LanguageStore()

    private static let storageKey = "mundo.lang.v1"

    @Published var code: String {
        didSet { UserDefaults.standard.set(code, forKey: Self.storageKey) }
    }

    private init() {
        let saved = UserDefaults.standard.string(forKey: Self.storageKey)
        if saved == "ar" || saved == "en" {
            code = saved!
        } else {
            code = "ar"
        }
    }

    var isRTL: Bool { code == "ar" }
    var direction: LayoutDirection { isRTL ? .rightToLeft : .leftToRight }
}

func T(_ key: String) -> String {
    let table = LanguageStore.shared.code == "ar" ? ArabicStrings.table : EnglishStrings.table
    if let value = table[key] { return value }
    if let value = EnglishStrings.table[key] { return value }
    return key
}

func L(_ key: String) -> String { T(key) }

struct LangOption: Identifiable, Equatable {
    let code: String
    let label: String
    var id: String { code }
}

enum ArabicStrings {
    static let table: [String: String] = [
        // Tabs
        "tab.home": "الرئيسية",
        "tab.settings": "الإعدادات",
        "tab.about": "حول",

        // Themes
        "tab.themes": "الثيمات",
        "themes.sub": "اختر ثيم احترافي وطبّقه على كل تطبيقاتك بضغطة — سينما، قتالي، أسود ذهبي، نيون وغيرها.",
        "themes.pro": "ثيمات احترافية",
        "themes.custom": "ثيماتي",
        "themes.new": "أنشئ ثيم خاص",
        "themes.selected": "مختار: %ld",
        "themes.search": "بحث عن تطبيق…",
        "themes.selectAll": "تحديد الكل",
        "themes.clearAll": "إلغاء الكل",
        "themes.noApps": "ما في تطبيق بهذا الاسم.",
        "themes.apply": "اختار تطبيقات أول",
        "themes.apply.n": "طبّق الثيم على %ld تطبيق",
        "themes.applying": "جارٍ تطبيق الثيم…",
        "themes.progress": "%ld من %ld",
        "themes.done.title": "تمّ",
        "themes.done.msg": "تم تغيير أيقونات %ld تطبيق. سوي تحديث للشاشة حتى تظهر.",
        "themes.done.partial": "نجح %ld تطبيق وفشل %ld. جرّب مرة ثانية على الفاشل.",
        "themes.note": "قبل أول تعديل تنحفظ نسخة احتياطية من تخطيط الشاشة تلقائياً — وأي وقت ترجع كل شي من تبويب الرئيسية.",
        "themes.preview": "معاينة الأيقونات",
        "themes.apps": "التطبيقات",
        "themes.delete": "حذف الثيم",
        "builder.title": "ثيم خاص",
        "builder.name": "اسم الثيم",
        "builder.name.ph": "مثلاً: ثيمي",
        "builder.palette": "الألوان",
        "builder.symbol": "الرمز",
        "builder.pattern": "النقشة",
        "builder.save": "حفظ",
        "builder.preview": "معاينة مباشرة",
        "builder.unnamed": "ثيمي",
        "pattern.clean": "نظيف",
        "pattern.film": "فيلم",
        "pattern.stripes": "خطوط",
        "pattern.dots": "نقاط",
        "pattern.grid": "شبكة",

        // Brand
        "app.name": "MUNDO+",
        "brand.tagline": "غيّر أيقونات آيفونك بلمسة، وبأمان",
        "brand.desc": "أداة بسيطة لتغيير صور تطبيقات آيفونك",

        // Home
        "home.hero.badge": "بدون جيلبريك · بنسخة احتياطية آمنة",
        "home.hero.title": "خلّي شاشتك على ذوقك",
        "home.hero.sub": "اختر أي تطبيق، اختر صورة من معرضك، وباقي علينا. نتكفّل بالأمان وبنسخة احتياطية ترجّع كل شي بضغطة.",
        "home.change": "تغيير أيقونة تطبيق",
        "home.search": "ابحث عن تطبيق…",
        "home.apps": "تطبيقات الشاشة الرئيسية",
        "home.apps.empty": "ما قدرنا نقرأ تطبيقات الشاشة الرئيسية حالياً.",
        "home.retry": "إعادة المحاولة",
        "home.themed": "أيقوناتك المخصّصة",
        "home.themed.empty": "لسّه ما غيّرت أي أيقونة.",
        "home.restoreAll": "استعادة الكل",
        "home.restore": "استعادة",
        "home.backup.ok": "النسخة الاحتياطية محفوظة",
        "home.backup.none": "ما فيه نسخة احتياطية بعد",
        "home.backup.desc": "قبل أول تعديل نأخذ نسخة تلقائية من ترتيب شاشتك.",
        "home.backup.manual": "نسخة الآن",
        "home.backup.date": "آخر نسخة",
        "home.restoreAll.confirm.title": "استعادة كل الأيقونات الأصلية؟",
        "home.restoreAll.confirm.msg": "بنرجّع ترتيب شاشتك الأصلي ونحذف الأيقونات المخصّصة. ما ينمسح شي من بياناتك.",
        "home.restored": "تمت الاستعادة",
        "home.busy.restore": "جاري الاستعادة…",
        "home.busy.backup": "جاري أخذ النسخة…",

        // Self-heal notice (an original icon came back)
        "home.repair.title": "رجعت أيقونة أصلية — صلّحناها",
        "home.repair.desc": "لما يتحدّث التطبيق من آب ستور، iOS يرجّع أيقونته الأصلية لآخر صفحة. رجّعنا صورتك بمكانها، بس لازم تحدّث الشاشة حتى يثبت التغيير.",
        "home.repair.respring": "تحديث الشاشة",

        // Editor
        "editor.title": "أيقونة جديدة",
        "editor.image": "الصورة",
        "editor.chooseImage": "اختر صورة من المعرض",
        "editor.changeImage": "تغيير الصورة",
        "editor.cropHint": "اسحب لتحريك الصورة، وقرّبها بإصبعين.",
        "editor.defaultImageHint": "استخدمنا الصورة الافتراضية من الإعدادات — تقدر تبدّلها.",
        "editor.reset": "إعادة ضبط",
        "editor.name": "الاسم اللي يطلع تحت الأيقونة",
        "editor.name.placeholder": "اكتب الاسم",
        "editor.hideOriginal": "إخفاء الأيقونة الأصلية",
        "editor.hideOriginal.footer": "الأصلية تنروح لمكتبة التطبيقات وتطلع صورتك بمكانها بالضبط.",
        "editor.apply": "تطبيق التغيير",
        "editor.cancel": "إلغاء",
        "editor.applying": "جاري التطبيق…",
        "editor.restore": "استعادة الأيقونة الأصلية",
        "editor.already": "هذا التطبيق مخصّص حالياً",
        "editor.success.title": "تم التطبيق",
        "editor.success.msg": "حدّث الشاشة الرئيسية وبتشوف أيقونتك الجديدة.",
        "editor.success.respring": "تحديث الشاشة الآن",
        "editor.success.later": "لاحقاً",
        "editor.restore.success.title": "تمت الاستعادة",
        "editor.restore.success.msg": "رجّعنا أيقونة التطبيق الأصلية. حدّث الشاشة لتشوفها.",

        // Settings
        "settings.defaultImage": "الصورة الافتراضية",
        "settings.pick": "اختر صورة",
        "settings.clear": "إزالة",
        "settings.defaultImage.footer": "تنستخدم تلقائياً كصورة لأي تطبيق تغيّره.",
        "settings.defaultName": "الاسم الافتراضي",
        "settings.defaultName.placeholder": "مثال: MUNDO",
        "settings.defaultName.footer": "الاسم اللي يطلع تحت الأيقونة إذا ما كتبت اسم ثاني.",
        "settings.save": "حفظ",
        "settings.saved": "تم الحفظ",
        "settings.lang": "لغة التطبيق",
        "settings.lang.footer": "التبديل فوري ويشمل اتجاه الواجهة.",
        "settings.feedback": "اللمس",
        "settings.haptics": "اهتزاز وأصوات",
        "settings.haptics.footer": "اهتزاز خفيف ومؤثرات صوتية عند الاختيار والتطبيق.",
        "settings.preview": "معاينة",

        // About
        "about.developer": "تصميم",
        "about.developer.name": "hassany",
        "about.version": "الإصدار",
        "about.info.title": "معلومات",
        "about.info.backup": "نسخة احتياطية تلقائية قبل أول تعديل.",
        "about.info.restore": "استعادة أي أيقونة أو الرجوع للكامل بضغطة.",
        "about.info.support": "يدعم iOS 16 والإصدارات الأحدث — بدون جيلبريك.",
        "about.credits": "مكوّنات مفتوحة المصدر",
        "about.credits.body": "hotd0g © Simon Münch · NeoSpring · Facet — رخصة GPL-3.0",
        "about.rights": "جميع الحقوق محفوظة",

        // Common
        "common.ok": "حسناً",
        "common.done": "تم",
        "common.cancel": "إلغاء",
        "error.title": "تعذّر",

        // Errors
        "err.invalidBundle": "معرّف التطبيق غير صالح.",
        "err.emptyName": "اكتب اسماً للأيقونة.",
        "err.icondata": "تعذّر تجهيز الصورة.",
        "err.noIconState": "ما قدرنا نقرأ ترتيب الشاشة الرئيسية.",
        "err.restoreUnavailable": "ما لقينا النسخة الاحتياطية.",
        "err.backupFailed": "تعذّر إنشاء النسخة الاحتياطية، فما عدّلنا شي.",
        "err.writeVerify": "ما تحققنا من الحفظ — رجّعنا النسخة الأصلية.",
        "err.busy": "هناك عملية جارية، انتظر لحظة.",

        // Helper / respring keys (English source strings used by the shim layer)
        "Respring did not finish.": "ما خلص تحديث الشاشة.",
        "Refreshing SpringBoard…": "جاري تحديث الشاشة الرئيسية…",
        "This OS build may not support the technique. You can close this screen and try a manual restart later.": "يمكن إصدار iOS هذا ما يدعم الطريقة. سكّر الشاشة وافتحها أو أعد تشغيل الجهاز.",
        "Your device may briefly return to the Lock Screen.": "ممكن الشاشة ترجع لشاشة القفل للحظة.",
        "Close": "إغلاق",
        "Cancel": "إلغاء",

        "Signing / Bundle ID mismatch: the system helper rejected the XPC connection. Set the app's Bundle ID to match your certificate's App ID when signing, or install via SideStore / AltStore / LiveContainer / a wildcard certificate.": "توقيع التطبيق لا يطابق معرّف الحزمة، فرفض النظام الاتصال. وقّع التطبيق بمعرّف مطابق للشهادة أو ثمّ تثبيته عبر SideStore / AltStore.",
        "Could not reach the helper service: ": "تعذّر الوصول لخدمة النظام: ",
        "Could not obtain access: ": "تعذّر الحصول على صلاحية الوصول: ",
        "Read/write failed: ": "فشلت القراءة أو الكتابة: ",
        "Could not issue token.": "تعذّر إصدار الصلاحية.",
        "Issued token could not be consumed.": "تعذّر استخدام الصلاحية الصادرة."
    ]
}

enum EnglishStrings {
    static let table: [String: String] = [
        // Tabs
        "tab.home": "Home",
        "tab.settings": "Settings",
        "tab.about": "About",

        // Themes
        "tab.themes": "Themes",
        "themes.sub": "Pick a pro theme and apply it to all your apps in one tap — cinema, combat, black gold, neon and more.",
        "themes.pro": "Pro themes",
        "themes.custom": "My themes",
        "themes.new": "Create a custom theme",
        "themes.selected": "%ld selected",
        "themes.search": "Search apps…",
        "themes.selectAll": "Select all",
        "themes.clearAll": "Clear all",
        "themes.noApps": "No app matches that name.",
        "themes.apply": "Pick apps first",
        "themes.apply.n": "Apply theme to %ld apps",
        "themes.applying": "Applying theme…",
        "themes.progress": "%ld of %ld",
        "themes.done.title": "Done",
        "themes.done.msg": "Changed %ld app icons. Respring to see them on the home screen.",
        "themes.done.partial": "%ld succeeded, %ld failed. Try the failed ones again.",
        "themes.note": "A layout backup is taken automatically before the first change — you can restore everything from the Home tab at any time.",
        "themes.preview": "Icon preview",
        "themes.apps": "Apps",
        "themes.delete": "Delete theme",
        "builder.title": "Custom theme",
        "builder.name": "Theme name",
        "builder.name.ph": "e.g. My theme",
        "builder.palette": "Colours",
        "builder.symbol": "Symbol",
        "builder.pattern": "Pattern",
        "builder.save": "Save",
        "builder.preview": "Live preview",
        "builder.unnamed": "My theme",
        "pattern.clean": "Clean",
        "pattern.film": "Film",
        "pattern.stripes": "Stripes",
        "pattern.dots": "Dots",
        "pattern.grid": "Grid",

        // Brand
        "app.name": "MUNDO+",
        "brand.tagline": "Change your iPhone icons in a tap — safely",
        "brand.desc": "A simple tool to change your iPhone app icons",

        // Home
        "home.hero.badge": "No jailbreak · Safe automatic backup",
        "home.hero.title": "Make your Home Screen yours",
        "home.hero.sub": "Pick any app, choose a photo from your library, and we handle the rest — with a backup you can restore in one tap.",
        "home.change": "Change an app icon",
        "home.search": "Search apps…",
        "home.apps": "Home Screen apps",
        "home.apps.empty": "Couldn't read your Home Screen apps right now.",
        "home.retry": "Try again",
        "home.themed": "Your custom icons",
        "home.themed.empty": "You haven't changed any icon yet.",
        "home.restoreAll": "Restore all",
        "home.restore": "Restore",
        "home.backup.ok": "Backup saved",
        "home.backup.none": "No backup yet",
        "home.backup.desc": "Before the first change we save your layout automatically.",
        "home.backup.manual": "Back up now",
        "home.backup.date": "Last backup",
        "home.restoreAll.confirm.title": "Restore all original icons?",
        "home.restoreAll.confirm.msg": "This puts your original layout back and removes the custom icons. None of your data is touched.",
        "home.restored": "Restored",
        "home.busy.restore": "Restoring…",
        "home.busy.backup": "Taking a backup…",

        // Self-heal notice (an original icon came back)
        "home.repair.title": "An original icon came back — fixed",
        "home.repair.desc": "When an app updates from the App Store, iOS puts its original icon back on the last page. We moved your custom icon back into place — refresh the Home Screen to lock it in.",
        "home.repair.respring": "Refresh now",

        // Editor
        "editor.title": "New icon",
        "editor.image": "Image",
        "editor.chooseImage": "Choose a photo",
        "editor.changeImage": "Change photo",
        "editor.cropHint": "Drag to move, pinch to zoom.",
        "editor.defaultImageHint": "Using your default image — you can change it.",
        "editor.reset": "Reset",
        "editor.name": "Name shown under the icon",
        "editor.name.placeholder": "Icon name",
        "editor.hideOriginal": "Hide the original icon",
        "editor.hideOriginal.footer": "The original moves to the App Library and your icon takes its exact spot.",
        "editor.apply": "Apply",
        "editor.cancel": "Cancel",
        "editor.applying": "Applying…",
        "editor.restore": "Restore original icon",
        "editor.already": "This app already has a custom icon",
        "editor.success.title": "Applied",
        "editor.success.msg": "Refresh the Home Screen to see your new icon.",
        "editor.success.respring": "Refresh now",
        "editor.success.later": "Later",
        "editor.restore.success.title": "Restored",
        "editor.restore.success.msg": "The app's original icon is back. Refresh the Home Screen to see it.",

        // Settings
        "settings.defaultImage": "Default image",
        "settings.pick": "Choose image",
        "settings.clear": "Remove",
        "settings.defaultImage.footer": "Used automatically for any app you change.",
        "settings.defaultName": "Default name",
        "settings.defaultName.placeholder": "e.g. MUNDO",
        "settings.defaultName.footer": "Shown under the icon unless you type another name.",
        "settings.save": "Save",
        "settings.saved": "Saved",
        "settings.lang": "App language",
        "settings.lang.footer": "Switches instantly, including text direction.",
        "settings.feedback": "Feedback",
        "settings.haptics": "Haptics & sounds",
        "settings.haptics.footer": "Light haptics and UI sounds when picking and applying.",
        "settings.preview": "Preview",

        // About
        "about.developer": "Developed by",
        "about.developer.name": "hassany",
        "about.version": "Version",
        "about.info.title": "Info",
        "about.info.backup": "Automatic backup before the first change.",
        "about.info.restore": "Restore one icon or everything in one tap.",
        "about.info.support": "Supports iOS 16 and later — no jailbreak.",
        "about.credits": "Open-source components",
        "about.credits.body": "hotd0g © Simon Münch · NeoSpring · Facet — GPL-3.0",
        "about.rights": "All rights reserved",

        // Common
        "common.ok": "OK",
        "common.done": "Done",
        "common.cancel": "Cancel",
        "error.title": "Something went wrong",

        // Errors
        "err.invalidBundle": "Invalid app identifier.",
        "err.emptyName": "Enter a name for the icon.",
        "err.icondata": "Could not prepare the image.",
        "err.noIconState": "Could not read the Home Screen layout.",
        "err.restoreUnavailable": "Backup not found.",
        "err.backupFailed": "Could not create the backup, so nothing was changed.",
        "err.writeVerify": "Write verification failed — the backup was restored.",
        "err.busy": "Another operation is running, please wait.",

        // Helper / respring keys
        "Respring did not finish.": "Respring did not finish.",
        "Refreshing SpringBoard…": "Refreshing SpringBoard…",
        "This OS build may not support the technique. You can close this screen and try a manual restart later.": "This OS build may not support it. Lock and unlock, or restart your device.",
        "Your device may briefly return to the Lock Screen.": "Your device may briefly return to the Lock Screen.",
        "Close": "Close",
        "Cancel": "Cancel",

        "Signing / Bundle ID mismatch: the system helper rejected the XPC connection. Set the app's Bundle ID to match your certificate's App ID when signing, or install via SideStore / AltStore / LiveContainer / a wildcard certificate.": "Bundle ID does not match the signature, so the system helper rejected the connection. Re-sign with a matching App ID or install via SideStore / AltStore.",
        "Could not reach the helper service: ": "Could not reach the helper service: ",
        "Could not obtain access: ": "Could not obtain access: ",
        "Read/write failed: ": "Read/write failed: ",
        "Could not issue token.": "Could not issue token.",
        "Issued token could not be consumed.": "Issued token could not be consumed."
    ]
}
