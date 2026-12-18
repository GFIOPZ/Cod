// SPDX-License-Identifier: GPL-3.0-only
//
//  ThemeEngine.swift
//  MUNDO+
//
//  Pro theme engine: a curated set of icon themes (cinema, combat, black gold,
//  neon, ice, desert, racing, royal, emerald, candy, liquid glass) plus a
//  procedural renderer that paints a 1024x1024 icon for any app in any theme.
//  Everything is vector-drawn at runtime, so themes work offline and stay crisp
//  at every size.
//

import UIKit
import SwiftUI

// MARK: - Hex helpers

extension UIColor {
    convenience init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        var value: UInt64 = 0
        Scanner(string: s).scanHexInt64(&value)
        let r: CGFloat
        let g: CGFloat
        let b: CGFloat
        let a: CGFloat
        switch s.count {
        case 8:
            r = CGFloat((value >> 24) & 0xFF) / 255.0
            g = CGFloat((value >> 16) & 0xFF) / 255.0
            b = CGFloat((value >> 8) & 0xFF) / 255.0
            a = CGFloat(value & 0xFF) / 255.0
        default:
            r = CGFloat((value >> 16) & 0xFF) / 255.0
            g = CGFloat((value >> 8) & 0xFF) / 255.0
            b = CGFloat(value & 0xFF) / 255.0
            a = 1.0
        }
        self.init(red: r, green: g, blue: b, alpha: a)
    }
}

extension Color {
    init(hex: String) {
        self.init(uiColor: UIColor(hex: hex))
    }
}

// MARK: - Theme model

struct MundoTheme: Identifiable, Codable, Hashable {
    let id: String
    let nameAR: String
    let nameEN: String
    /// Motif symbol shown faintly in the background and on the theme card.
    let symbol: String
    let topHex: String
    let bottomHex: String
    let glowHex: String
    let accentHex: String
    /// clean | film | stripes | dots | grid
    let pattern: String
    var isCustom: Bool = false

    func name(for code: String) -> String { code == "ar" ? nameAR : nameEN }

    var topUIColor: UIColor { UIColor(hex: topHex) }
    var bottomUIColor: UIColor { UIColor(hex: bottomHex) }
    var glowUIColor: UIColor { UIColor(hex: glowHex) }
    var accentUIColor: UIColor { UIColor(hex: accentHex) }

    var topColor: Color { Color(uiColor: topUIColor) }
    var bottomColor: Color { Color(uiColor: bottomUIColor) }
    var glowColor: Color { Color(uiColor: glowUIColor) }
    var accentColor: Color { Color(uiColor: accentUIColor) }
}

extension MundoTheme {
    static let builtIn: [MundoTheme] = [
        MundoTheme(id: "glass", nameAR: "زجاج سائل", nameEN: "Liquid Glass", symbol: "sparkles",
                   topHex: "#16303F", bottomHex: "#050B12", glowHex: "#7FE6FF", accentHex: "#EAFBFF",
                   pattern: "clean"),
        MundoTheme(id: "cinema", nameAR: "سينما", nameEN: "Cinema", symbol: "film.fill",
                   topHex: "#2A1230", bottomHex: "#0B0610", glowHex: "#F0B257", accentHex: "#F8E2A8",
                   pattern: "film"),
        MundoTheme(id: "combat", nameAR: "قتالي", nameEN: "Combat", symbol: "flame.fill",
                   topHex: "#2E0A0A", bottomHex: "#0A0303", glowHex: "#FF3B30", accentHex: "#FF7A66",
                   pattern: "stripes"),
        MundoTheme(id: "noir", nameAR: "أسود ذهبي", nameEN: "Black Gold", symbol: "crown.fill",
                   topHex: "#161616", bottomHex: "#000000", glowHex: "#D4AF37", accentHex: "#F2D98F",
                   pattern: "grid"),
        MundoTheme(id: "neon", nameAR: "نيون", nameEN: "Neon", symbol: "bolt.fill",
                   topHex: "#1D0B4A", bottomHex: "#04101C", glowHex: "#B14BFF", accentHex: "#66F3FF",
                   pattern: "grid"),
        MundoTheme(id: "emerald", nameAR: "زمردي", nameEN: "Emerald", symbol: "leaf.fill",
                   topHex: "#063322", bottomHex: "#02120B", glowHex: "#2FD47A", accentHex: "#A8FBCF",
                   pattern: "dots"),
        MundoTheme(id: "ice", nameAR: "جليدي", nameEN: "Frost", symbol: "snowflake",
                   topHex: "#E6F2FB", bottomHex: "#7FA8C6", glowHex: "#FFFFFF", accentHex: "#0A2438",
                   pattern: "clean"),
        MundoTheme(id: "desert", nameAR: "ذهبي صحراوي", nameEN: "Desert Gold", symbol: "sun.max.fill",
                   topHex: "#543016", bottomHex: "#1A0D05", glowHex: "#F0A63C", accentHex: "#FFD897",
                   pattern: "dots"),
        MundoTheme(id: "racing", nameAR: "سباق", nameEN: "Racing", symbol: "flag.checkered",
                   topHex: "#2A1908", bottomHex: "#070404", glowHex: "#FF8A1E", accentHex: "#FFBE73",
                   pattern: "stripes"),
        MundoTheme(id: "royal", nameAR: "ملكي", nameEN: "Royal", symbol: "diamond.fill",
                   topHex: "#17163C", bottomHex: "#04040F", glowHex: "#7C6BFF", accentHex: "#D1C8FF",
                   pattern: "grid"),
        MundoTheme(id: "candy", nameAR: "وردي", nameEN: "Candy", symbol: "heart.fill",
                   topHex: "#43102F", bottomHex: "#140614", glowHex: "#FF5FA8", accentHex: "#FFC6E6",
                   pattern: "dots"),
    ]
}

// MARK: - Library (built-in + user themes persisted on device)

final class ThemeLibrary: ObservableObject {
    static let shared = ThemeLibrary()

    @Published var custom: [MundoTheme] = []

    private var fileURL: URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("mundo.themes.json")
    }

    private init() {
        load()
    }

    var all: [MundoTheme] { MundoTheme.builtIn + custom }

    func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        if let list = try? JSONDecoder().decode([MundoTheme].self, from: data) {
            custom = list
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(custom) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }

    func add(_ theme: MundoTheme) {
        custom.insert(theme, at: 0)
        save()
    }

    func remove(_ theme: MundoTheme) {
        custom.removeAll { $0.id == theme.id }
        save()
    }
}

// MARK: - Procedural icon renderer

enum ThemeIconRenderer {

    /// Where the icon's inner glass tile lives (fraction of the canvas).
    private static let tileRectRatio: CGFloat = 0.68
    private static let tileOriginRatio: CGFloat = 0.125
    private static let tileInsetRatio: CGFloat = 0.16

    static func render(theme: MundoTheme, appName: String, bundleID: String, side: CGFloat) -> UIImage? {
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format)
        return renderer.image { ctx in
            let cg = ctx.cgContext
            drawBackground(cg, theme: theme, side: side)
            drawPattern(cg, theme: theme, side: side)
            drawGhostMotif(cg, theme: theme, side: side)
            drawGlassTile(cg, theme: theme, side: side)
            drawAppSymbol(cg, theme: theme, bundleID: bundleID, appName: appName, side: side)
            drawAppName(cg, theme: theme, appName: appName, side: side)
        }
    }

    // MARK: Background

    private static func drawBackground(_ cg: CGContext, theme: MundoTheme, side: CGFloat) {
        let space = CGColorSpaceCreateDeviceRGB()
        let bgColors = [theme.topUIColor.cgColor, theme.bottomUIColor.cgColor] as CFArray
        if let gradient = CGGradient(colorsSpace: space, colors: bgColors, locations: [0, 1]) {
            cg.drawLinearGradient(gradient, start: CGPoint(x: 0, y: 0),
                                  end: CGPoint(x: 0, y: side), options: [])
        }
        let glowColors = [
            theme.glowUIColor.withAlphaComponent(0.85).cgColor,
            theme.glowUIColor.withAlphaComponent(0.0).cgColor,
        ] as CFArray
        if let glow = CGGradient(colorsSpace: space, colors: glowColors, locations: [0, 1]) {
            let center = CGPoint(x: side * 0.5, y: side * 0.30)
            cg.drawRadialGradient(glow, startCenter: center, startRadius: 0,
                                  endCenter: center, endRadius: side * 0.95, options: [])
        }
        // Bottom deepening keeps the name line readable on light themes too.
        let shadeColors = [
            UIColor.black.withAlphaComponent(0.0).cgColor,
            UIColor.black.withAlphaComponent(0.22).cgColor,
        ] as CFArray
        if let shade = CGGradient(colorsSpace: space, colors: shadeColors, locations: [0, 1]) {
            cg.drawLinearGradient(shade, start: CGPoint(x: 0, y: side * 0.55),
                                  end: CGPoint(x: 0, y: side), options: [])
        }
    }

    // MARK: Pattern

    private static func drawPattern(_ cg: CGContext, theme: MundoTheme, side: CGFloat) {
        switch theme.pattern {
        case "film":
            let barW = side * 0.030
            let holeH = side * 0.050
            let spacing = side * 0.078
            UIColor.white.withAlphaComponent(0.12).setFill()
            var y = side * 0.045
            while y < side * 0.95 {
                let left = CGRect(x: side * 0.030, y: y, width: barW, height: holeH)
                let right = CGRect(x: side - side * 0.030 - barW, y: y, width: barW, height: holeH)
                UIBezierPath(roundedRect: left, cornerRadius: barW * 0.28).fill()
                UIBezierPath(roundedRect: right, cornerRadius: barW * 0.28).fill()
                y += spacing
            }
            UIColor.white.withAlphaComponent(0.06).setFill()
            UIBezierPath(rect: CGRect(x: side * 0.085, y: 0, width: side * 0.006, height: side)).fill()
            UIBezierPath(rect: CGRect(x: side * 0.909, y: 0, width: side * 0.006, height: side)).fill()

        case "stripes":
            cg.saveGState()
            cg.translateBy(x: side / 2, y: side / 2)
            cg.rotate(by: -.pi / 4)
            let band = side * 0.085
            var x = -side * 1.3
            while x < side * 1.3 {
                UIColor.white.withAlphaComponent(0.065).setFill()
                UIBezierPath(rect: CGRect(x: x, y: -side, width: band, height: side * 2)).fill()
                x += band * 2.3
            }
            cg.restoreGState()

        case "dots":
            let step = side * 0.105
            let radius = side * 0.0085
            UIColor.white.withAlphaComponent(0.11).setFill()
            var y = step * 0.5
            while y < side {
                var x = step * 0.5
                while x < side {
                    UIBezierPath(ovalIn: CGRect(x: x - radius, y: y - radius,
                                                width: radius * 2, height: radius * 2)).fill()
                    x += step
                }
                y += step
            }

        case "grid":
            UIColor.white.withAlphaComponent(0.07).setStroke()
            let step = side / 9.0
            var p = step
            while p < side {
                let vertical = UIBezierPath()
                vertical.move(to: CGPoint(x: p, y: 0))
                vertical.addLine(to: CGPoint(x: p, y: side))
                vertical.lineWidth = side * 0.004
                vertical.stroke()
                let horizontal = UIBezierPath()
                horizontal.move(to: CGPoint(x: 0, y: p))
                horizontal.addLine(to: CGPoint(x: side, y: p))
                horizontal.lineWidth = side * 0.004
                horizontal.stroke()
                p += step
            }

        default:
            break
        }
    }

    // MARK: Ghost motif

    private static func drawGhostMotif(_ cg: CGContext, theme: MundoTheme, side: CGFloat) {
        let config = UIImage.SymbolConfiguration(pointSize: side * 0.55, weight: .bold)
        guard let img = UIImage(systemName: theme.symbol, withConfiguration: config)?
            .withTintColor(UIColor.white.withAlphaComponent(0.055), renderingMode: .alwaysOriginal) else { return }
        let maxW = side * 0.95
        let maxH = side * 0.95
        let scale = min(maxW / max(img.size.width, 1), maxH / max(img.size.height, 1))
        let w = img.size.width * scale
        let h = img.size.height * scale
        img.draw(in: CGRect(x: side - w - side * 0.02, y: side - h + side * 0.10, width: w, height: h))
    }

    // MARK: Glass tile

    private static func drawGlassTile(_ cg: CGContext, theme: MundoTheme, side: CGFloat) {
        let tileSize = side * tileRectRatio
        let tile = CGRect(x: side * tileInsetRatio, y: side * tileOriginRatio,
                          width: tileSize, height: tileSize)
        let path = UIBezierPath(roundedRect: tile, cornerRadius: side * 0.185)

        // Frosted fill
        UIColor.white.withAlphaComponent(0.10).setFill()
        path.fill()

        // Inner sheen: light from the top-left, shadow at the bottom.
        cg.saveGState()
        path.addClip()
        let space = CGColorSpaceCreateDeviceRGB()
        let sheenColors = [
            UIColor.white.withAlphaComponent(0.34).cgColor,
            UIColor.white.withAlphaComponent(0.04).cgColor,
            UIColor.black.withAlphaComponent(0.24).cgColor,
        ] as CFArray
        if let sheen = CGGradient(colorsSpace: space, colors: sheenColors, locations: [0, 0.52, 1]) {
            cg.drawLinearGradient(sheen, start: CGPoint(x: tile.minX, y: tile.minY),
                                  end: CGPoint(x: tile.maxX, y: tile.maxY), options: [])
        }
        // Tinted glow that belongs to the theme
        if let glow = CGGradient(
            colorsSpace: space,
            colors: [
                theme.glowUIColor.withAlphaComponent(0.34).cgColor,
                theme.glowUIColor.withAlphaComponent(0.0).cgColor,
            ] as CFArray,
            locations: [0, 1]
        ) {
            let center = CGPoint(x: tile.midX, y: tile.midY)
            cg.drawRadialGradient(glow, startCenter: center, startRadius: 0,
                                  endCenter: center, endRadius: tileSize * 0.62, options: [])
        }
        cg.restoreGState()

        // Specular rim
        UIColor.white.withAlphaComponent(0.38).setStroke()
        path.lineWidth = side * 0.010
        path.stroke()

        // Bright top-left arc, done as a thin inset stroke.
        let inner = UIBezierPath(roundedRect: tile.insetBy(dx: side * 0.008, dy: side * 0.008),
                                 cornerRadius: side * 0.178)
        UIColor.white.withAlphaComponent(0.30).setStroke()
        inner.lineWidth = side * 0.004
        inner.stroke()
    }

    // MARK: App symbol

    private static func drawAppSymbol(_ cg: CGContext, theme: MundoTheme, bundleID: String,
                                      appName: String, side: CGFloat) {
        let symbolName = symbolName(for: bundleID, appName: appName)
        let config = UIImage.SymbolConfiguration(pointSize: side * 0.30, weight: .semibold)
        guard let base = UIImage(systemName: symbolName, withConfiguration: config) else { return }
        let img = base.withTintColor(theme.accentUIColor, renderingMode: .alwaysOriginal)

        let tileSize = side * tileRectRatio
        let tile = CGRect(x: side * tileInsetRatio, y: side * tileOriginRatio,
                          width: tileSize, height: tileSize)
        let maxW = tileSize * 0.52
        let maxH = tileSize * 0.52
        let scale = min(maxW / max(img.size.width, 1), maxH / max(img.size.height, 1))
        let w = img.size.width * scale
        let h = img.size.height * scale
        let rect = CGRect(x: tile.midX - w / 2, y: tile.midY - h / 2, width: w, height: h)

        cg.saveGState()
        cg.setShadow(offset: .zero, blur: side * 0.045,
                     color: theme.glowUIColor.withAlphaComponent(0.80).cgColor)
        img.draw(in: rect)
        cg.restoreGState()
    }

    // MARK: App name

    private static func drawAppName(_ cg: CGContext, theme: MundoTheme, appName: String, side: CGFloat) {
        let clean = appName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        let fontSize = side * 0.082
        let base = UIFont.systemFont(ofSize: fontSize, weight: .heavy)
        let font: UIFont
        if let descriptor = base.fontDescriptor.withDesign(.rounded) {
            font = UIFont(descriptor: descriptor, size: fontSize)
        } else {
            font = base
        }
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        style.lineBreakMode = .byTruncatingTail
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: theme.accentUIColor,
            .paragraphStyle: style,
        ]
        let textRect = CGRect(x: side * 0.07, y: side * 0.805, width: side * 0.86, height: side * 0.14)
        (clean as NSString).draw(in: textRect, withAttributes: attributes)
    }

    // MARK: Per-app symbol matching

    private static let symbolRules: [(key: String, symbol: String)] = [
        ("whatsapp", "phone.bubble.fill"),
        ("instagram", "camera.fill"),
        ("snapchat", "ghost.fill"),
        ("tiktok", "music.note"),
        ("musically", "music.note"),
        ("facebook", "person.2.fill"),
        ("messenger", "message.fill"),
        ("telegram", "paperplane.fill"),
        ("youtube", "play.rectangle.fill"),
        ("twitter", "bubble.left.fill"),
        ("netflix", "play.tv.fill"),
        ("spotify", "music.note.list"),
        ("pubg", "scope"),
        ("freefire", "flame.fill"),
        ("dynamite", "flame.fill"),
        ("callofduty", "scope"),
        ("roblox", "rhombus.fill"),
        ("minecraft", "cube.fill"),
        ("clashroyale", "crown.fill"),
        ("clashofclans", "shield.fill"),
        ("clash", "crown.fill"),
        ("soccer", "soccerball"),
        ("fifa", "soccerball"),
        ("ea.", "soccerball"),
        ("mobileslideshow", "photo.fill"),
        ("mobilephone", "phone.fill"),
        ("mobilemail", "envelope.fill"),
        ("mobiletimer", "clock.fill"),
        ("mobilenotes", "note.text"),
        ("mobilesafari", "safari.fill"),
        ("mobilecal", "calendar"),
        ("mobilesms", "message.fill"),
        ("camera", "camera.fill"),
        ("photos", "photo.fill"),
        ("phone", "phone.fill"),
        ("settings", "gearshape.fill"),
        ("safari", "safari.fill"),
        ("maps", "map.fill"),
        ("calendar", "calendar"),
        ("notes", "note.text"),
        ("clock", "clock.fill"),
        ("calculator", "plus.forwardslash.minus"),
        ("mail", "envelope.fill"),
        ("music", "music.note"),
        ("appstore", "bag.fill"),
        ("wallet", "creditcard.fill"),
        ("health", "heart.fill"),
        ("weather", "cloud.sun.fill"),
        ("files", "folder.fill"),
        ("translate", "character.bubble.fill"),
        ("discord", "bubble.left.and.bubble.right.fill"),
        ("twitch", "gamecontroller.fill"),
    ]

    static func symbolName(for bundleID: String, appName: String) -> String {
        let haystack = (bundleID + " " + appName).lowercased()
        for rule in symbolRules where haystack.contains(rule.key) {
            if UIImage(systemName: rule.symbol) != nil {
                return rule.symbol
            }
        }
        for fallback in ["gamecontroller.fill", "app.fill", "square.fill"] {
            if UIImage(systemName: fallback) != nil { return fallback }
        }
        return "app.fill"
    }
}
