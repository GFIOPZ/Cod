// SPDX-License-Identifier: GPL-3.0-only
//
//  AppCatalog.swift
//  MUNDO+
//
//  Friendly (Arabic / English) names for well known apps so the picker looks
//  like a real launcher instead of raw bundle identifiers.
//

import Foundation

enum AppCatalog {

    private typealias Entry = (ar: String, en: String)

    private static let table: [String: Entry] = [
        // Apple system apps
        "com.apple.mobilesafari": ("سفاري", "Safari"),
        "com.apple.mobilephone": ("الهاتف", "Phone"),
        "com.apple.MobileSMS": ("الرسائل", "Messages"),
        "com.apple.mobilemail": ("البريد", "Mail"),
        "com.apple.mobilecal": ("التقويم", "Calendar"),
        "com.apple.mobileslideshow": ("الصور", "Photos"),
        "com.apple.camera": ("الكاميرا", "Camera"),
        "com.apple.mobiletimer": ("الساعة", "Clock"),
        "com.apple.Maps": ("الخرائط", "Maps"),
        "com.apple.weather": ("الطقس", "Weather"),
        "com.apple.mobilenotes": ("الملاحظات", "Notes"),
        "com.apple.reminders": ("التذكيرات", "Reminders"),
        "com.apple.AppStore": ("آب ستور", "App Store"),
        "com.apple.Preferences": ("الإعدادات", "Settings"),
        "com.apple.Health": ("الصحة", "Health"),
        "com.apple.Passbook": ("المحفظة", "Wallet"),
        "com.apple.Music": ("الموسيقى", "Music"),
        "com.apple.podcasts": ("البودكاست", "Podcasts"),
        "com.apple.tv": ("التلفزيون", "TV"),
        "com.apple.DocumentsApp": ("الملفات", "Files"),
        "com.apple.shortcuts": ("الاختصارات", "Shortcuts"),
        "com.apple.calculator": ("الآلة الحاسبة", "Calculator"),
        "com.apple.compass": ("البوصلة", "Compass"),
        "com.apple.measure": ("القياس", "Measure"),
        "com.apple.VoiceMemos": ("المذكّرات الصوتية", "Voice Memos"),
        "com.apple.facetime": ("فيس تايم", "FaceTime"),
        "com.apple.Home": ("البيت", "Home"),
        "com.apple.freeform": ("اللوحة", "Freeform"),
        "com.apple.Translate": ("الترجمة", "Translate"),
        "com.apple.news": ("الأخبار", "News"),
        "com.apple.stocks": ("الأسهم", "Stocks"),
        "com.apple.tips": ("النصائح", "Tips"),
        "com.apple.iBooks": ("الكتب", "Books"),
        "com.apple.findmy": ("تحديد الموقع", "Find My"),
        "com.apple.HealthPrivacy": ("الصحة", "Health"),

        // Social / messaging
        "com.whatsapp": ("واتساب", "WhatsApp"),
        "com.burbn.instagram": ("إنستقرام", "Instagram"),
        "ph.telegra.Telegraph": ("تيليجرام", "Telegram"),
        "com.zhiliaoapp.musically": ("تيك توك", "TikTok"),
        "com.ss.iphone.ugc.Aweme": ("دوين", "Douyin"),
        "com.facebook.Facebook": ("فيسبوك", "Facebook"),
        "com.facebook.Messenger": ("ماسنجر", "Messenger"),
        "com.burbn.barcelona": ("ثريدز", "Threads"),
        "com.atebits.Tweetie2": ("إكس", "X"),
        "com.toyopagroup.picaboo": ("سناب شات", "Snapchat"),
        "com.tencent.xin": ("وي تشات", "WeChat"),
        "com.tencent.mqq": ("كيو كيو", "QQ"),
        "com.sina.weibo": ("ويبو", "Weibo"),
        "com.xingin.discover": ("شياو هونغ شو", "Xiaohongshu"),
        "com.bumble.app": ("بامبل", "Bumble"),
        "com.tinder": ("تيندر", "Tinder"),
        "org.telegram.TelegramLite": ("تيليجرام لايت", "Telegram Lite"),

        // Media / streaming
        "com.google.ios.youtube": ("يوتيوب", "YouTube"),
        "com.google.ios.youtubekids": ("يوتيوب كيدز", "YouTube Kids"),
        "com.spotify.client": ("سبوتيفاي", "Spotify"),
        "com.netflix.Netflix": ("نتفليكس", "Netflix"),
        "com.shahid.Shahid": ("شاهد", "Shahid"),
        "com.tedtalks.TED": ("TED", "TED"),
        "com.soundcloud.TouchApp": ("ساوند كلاود", "SoundCloud"),
        "com.anghami.anghami": ("أنغامي", "Anghami"),
        "com.apple.android.music": ("الموسيقى", "Music"),

        // Google / tools
        "com.google.GoogleMobile": ("جوجل", "Google"),
        "com.google.Maps": ("خرائط جوجل", "Google Maps"),
        "com.google.Gmail": ("جيميل", "Gmail"),
        "com.google.Drive": ("جوجل درايف", "Google Drive"),
        "com.google.Docs": ("مستندات", "Google Docs"),
        "com.google.Photos": ("صور جوجل", "Google Photos"),
        "com.google.chrome.ios": ("كروم", "Chrome"),
        "com.microsoft.Office.Word": ("وورد", "Word"),
        "com.microsoft.Office.Excel": ("إكسل", "Excel"),
        "com.microsoft.Office.Powerpoint": ("باوربوينت", "PowerPoint"),
        "com.microsoft.skydrive": ("ون درايف", "OneDrive"),
        "com.microsoft.teams": ("تيمز", "Teams"),
        "com.tinyspeck.chatlyio": ("سلاك", "Slack"),
        "com.canva.canvaconnect": ("كانفا", "Canva"),
        "com.duolingo.DuolingoMobile": ("دولينغو", "Duolingo"),

        // Regional / commerce
        "com.alipay.iphoneclient": ("علي باي", "Alipay"),
        "com.taobao.taobao4iphone": ("تاوباو", "Taobao"),
        "com.autonavi.amap": ("أماب", "Amap"),
        "com.baidu.BaiduMobile": ("بايدو", "Baidu"),
        "com.ubercab.UberClient": ("أوبر", "Uber"),
        "com.ubercab.UberEats": ("أوبر إيتس", "Uber Eats"),
        "com.careem.ios": ("كريم", "Careem"),
        "com.talabat.ios": ("طلبات", "Talabat"),
        "com.amazon.Amazon": ("أمازون", "Amazon"),
        "com.ebay.iphoneapp": ("إيباي", "eBay"),
        "com.paypal.PPClient": ("باي بال", "PayPal"),
        "com.booking.BookingApp": ("بوكينق", "Booking.com"),
        "com.airbnb.Airbnb": ("إير بي إن بي", "Airbnb"),

        // Games
        "com.tencent.tmgp.pubgmhd": ("ببجي موبايل", "PUBG Mobile"),
        "com.tencent.ig": ("ببجي", "PUBG"),
        "com.dts.freefireth": ("فري فاير", "Free Fire"),
        "com.dts.freefiremax": ("فري فاير ماكس", "Free Fire MAX"),
        "com.mojang.minecraftpe": ("ماين كرافت", "Minecraft"),
        "com.roblox.robloxmobile": ("روبلوكس", "Roblox"),
        "com.supercell.magic": ("كلاش أوف كلانز", "Clash of Clans"),
        "com.activision.callofduty.shooter": ("كول أوف ديوتي موبايل", "Call of Duty Mobile"),
        "com.ea.gp.fifamobile": ("FC موبايل", "FC Mobile"),
        "com.innersloth.amongus": ("أمنج أس", "Among Us"),
        "com.matteljv.uno": ("أونو", "UNO"),
        "com.king.CandyCrushSaga": ("كاندي كراش", "Candy Crush"),
        "com.firsttouchgames.dls7": ("دريم ليغ سوكر", "Dream League"),

        // Utilities / VPN
        "com.liguangming.Shadowrocket": ("شادو روكيت", "Shadowrocket"),
        "com.vk.vkclient": ("في كي", "VK"),
        "com.tencent.Spotlight": ("ملف", "Files")
    ]

    private struct Index {
        var ar: [String: String] = [:]
        var en: [String: String] = [:]
        var lower: [String: String] = [:]
    }

    private static let index: Index = {
        var idx = Index()
        for (bundle, entry) in table {
            idx.ar[bundle] = entry.ar
            idx.en[bundle] = entry.en
            idx.lower[bundle.lowercased()] = bundle
        }
        return idx
    }()

    private static func canonical(_ bundleID: String) -> String {
        if table[bundleID] != nil { return bundleID }
        if let hit = index.lower[bundleID.lowercased()] { return hit }
        // Case-insensitive lookup for common prefixes of dynamic bundle ids
        return bundleID
    }

    static func name(for bundleID: String, lang: String) -> String {
        let key = canonical(bundleID)
        if let entry = table[key] {
            return lang == "ar" ? entry.ar : entry.en
        }
        let last = bundleID.split(separator: ".").last.map(String.init) ?? bundleID
        if last.isEmpty { return bundleID }
        let head = String(last.prefix(1)).uppercased()
        return head + String(last.dropFirst())
    }

    static func matches(_ bundleID: String, query: String) -> Bool {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if q.isEmpty { return true }
        if bundleID.lowercased().contains(q) { return true }
        return name(for: bundleID, lang: "ar").lowercased().contains(q)
            || name(for: bundleID, lang: "en").lowercased().contains(q)
    }
}
