// SPDX-License-Identifier: GPL-3.0-only
//
//  Theme.swift
//  MUNDO+
//
//  Design system v2 — Liquid Glass: deep ambient space, translucent surfaces,
//  specular rims and the MUNDO+ mint accent.
//

import SwiftUI

enum MTheme {
    // Brand palette (matching the MUNDO+ logo: warm beige, ink black, fresh green)
    static let green = Color(red: 0.184, green: 0.831, blue: 0.478)      // #2FD47A
    static let greenDeep = Color(red: 0.075, green: 0.541, blue: 0.310)  // #138A4F
    static let beige = Color(red: 0.925, green: 0.914, blue: 0.863)      // #ECE9DC
    static let ink = Color(red: 0.035, green: 0.055, blue: 0.045)        // #0A0E0B

    // Surfaces (translucent over the ambient background)
    static let bg = Color(red: 0.016, green: 0.024, blue: 0.039)         // #04060A
    static let surface = Color.white.opacity(0.07)
    static let surfaceHi = Color.white.opacity(0.12)
    static let stroke = Color.white.opacity(0.16)
    static let textPrimary = Color.white
    static let textSecondary = Color.white.opacity(0.68)
    static let textTertiary = Color.white.opacity(0.42)

    static let corner: CGFloat = 24
    static let cornerSmall: CGFloat = 18
    static let pad: CGFloat = 18
}

/// Reusable Liquid Glass card container.
struct MCard<Content: View>: View {
    var padding: CGFloat = MTheme.pad
    var corner: CGFloat = MTheme.corner
    var tint: Color = .clear
    var content: () -> Content

    init(padding: CGFloat = MTheme.pad, corner: CGFloat = MTheme.corner, tint: Color = .clear,
         @ViewBuilder content: @escaping () -> Content) {
        self.padding = padding
        self.corner = corner
        self.tint = tint
        self.content = content
    }

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(GlassPanel(corner: corner, tint: tint))
    }
}

/// Primary mint action button used across the app.
struct MPrimaryButtonStyle: ButtonStyle {
    var enabled: Bool = true
    var tint: Color = MTheme.green

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold, design: .rounded))
            .foregroundStyle(MTheme.ink)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: MTheme.cornerSmall, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: enabled ? [tint, tint.opacity(0.78)] : [tint.opacity(0.32), tint.opacity(0.22)],
                                startPoint: .topLeading, endPoint: .bottomTrailing
                            )
                        )
                    RoundedRectangle(cornerRadius: MTheme.cornerSmall, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [Color.white.opacity(0.8), Color.white.opacity(0.12)],
                                startPoint: .topLeading, endPoint: .bottom
                            ),
                            lineWidth: 1
                        )
                    RoundedRectangle(cornerRadius: MTheme.cornerSmall, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.4), Color.clear],
                                startPoint: .top, endPoint: .center
                            )
                        )
                        .blendMode(.plusLighter)
                        .allowsHitTesting(false)
                }
                .shadow(color: enabled ? tint.opacity(0.35) : .clear, radius: 16, x: 0, y: 8)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// Quiet secondary glass button style.
struct MSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold, design: .rounded))
            .foregroundStyle(MTheme.textPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(GlassPanel(corner: MTheme.cornerSmall, strength: 1.3))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// Small section header above cards.
struct MSectionTitle: View {
    let text: String
    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 12, weight: .bold, design: .rounded))
            .tracking(1.1)
            .foregroundStyle(MTheme.textTertiary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)
    }
}

/// Screen title used on every top-level section.
struct MScreenTitle: View {
    let text: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(text)
                .font(.system(size: 30, weight: .heavy, design: .rounded))
                .foregroundStyle(MTheme.textPrimary)
            if let subtitle {
                Text(subtitle)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(MTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 4)
    }
}
