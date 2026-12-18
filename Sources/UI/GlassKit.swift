// SPDX-License-Identifier: GPL-3.0-only
//
//  GlassKit.swift
//  MUNDO+
//
//  Liquid Glass design layer (iOS 27 look): translucent glass cards with
//  specular rims, drifting ambient colour orbs and glass pill controls.
//  Works on iOS 16 and above without private APIs.
//

import SwiftUI

// MARK: - Ambient background

/// Slow drifting colour field that sits behind every screen, so the glass
/// surfaces have something to refract.
struct AmbientBackground: View {
    var intensity: Double = 1.0
    @State private var drift = false

    var body: some View {
        ZStack {
            Color(red: 0.016, green: 0.024, blue: 0.039).ignoresSafeArea()

            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                ZStack {
                    orb(Color(red: 0.12, green: 0.80, blue: 0.52), size: w * 1.05, opacity: 0.40,
                        x: (drift ? -0.34 : -0.16) * w, y: (drift ? 0.05 : -0.10) * h)
                    orb(Color(red: 0.20, green: 0.50, blue: 1.00), size: w * 0.95, opacity: 0.36,
                        x: (drift ? 0.46 : 0.24) * w, y: (drift ? 0.36 : 0.20) * h)
                    orb(Color(red: 0.60, green: 0.30, blue: 1.00), size: w * 0.80, opacity: 0.26,
                        x: (drift ? 0.30 : 0.48) * w, y: (drift ? 0.86 : 0.70) * h)
                }
                .blur(radius: 110)
                .opacity(intensity)
                .onAppear {
                    guard !drift else { return }
                    withAnimation(.easeInOut(duration: 18).repeatForever(autoreverses: true)) {
                        drift = true
                    }
                }
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)

            // Top-to-bottom vignette keeps text legible over the brightest orb.
            LinearGradient(
                colors: [Color.black.opacity(0.35), Color.black.opacity(0.0), Color.black.opacity(0.55)],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
    }

    private func orb(_ color: Color, size: CGFloat, opacity: Double, x: CGFloat, y: CGFloat) -> some View {
        Circle()
            .fill(color.opacity(opacity))
            .frame(width: size, height: size)
            .offset(x: x, y: y)
    }
}

// MARK: - Glass surfaces

/// The glass plate itself: blurred material + inner light + specular rim.
struct GlassPanel: View {
    var corner: CGFloat = MTheme.corner
    var tint: Color = .clear
    var strength: Double = 1.0

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(.ultraThinMaterial)

            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.20 * strength),
                            Color.white.opacity(0.05 * strength),
                            Color.white.opacity(0.10 * strength),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            if tint != .clear {
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [tint.opacity(0.30), tint.opacity(0.06)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .blendMode(.plusLighter)
            }

            // Bottom bounce light (as if light passes through the glass edge).
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.clear, Color.white.opacity(0.10 * strength)],
                        startPoint: .center,
                        endPoint: .bottom
                    )
                )
                .blendMode(.plusLighter)

            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.72),
                            Color.white.opacity(0.10),
                            Color.white.opacity(0.34),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        }
        .compositingGroup()
        .shadow(color: Color.black.opacity(0.35), radius: 26, x: 0, y: 14)
    }
}

/// Convenience wrapper so panels can be used as a `.background {}`.
struct GlassBackground: View {
    var corner: CGFloat = MTheme.corner
    var tint: Color = .clear
    var body: some View { GlassPanel(corner: corner, tint: tint) }
}

extension View {
    /// Applies the Liquid Glass plate behind this view, clipped to a rounded rect.
    func glassPlate(corner: CGFloat = MTheme.corner, tint: Color = .clear) -> some View {
        self.background(GlassPanel(corner: corner, tint: tint))
    }
}

// MARK: - Buttons

/// Glowing capsule button (primary action).
struct MGlassPrimaryButtonStyle: ButtonStyle {
    var enabled: Bool = true
    var tint: Color = MTheme.green

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold, design: .rounded))
            .foregroundStyle(MTheme.ink)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                ZStack {
                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: enabled
                                    ? [tint.opacity(1.0), tint.opacity(0.78)]
                                    : [tint.opacity(0.35), tint.opacity(0.25)],
                                startPoint: .topLeading, endPoint: .bottomTrailing
                            )
                        )
                    Capsule(style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [Color.white.opacity(0.85), Color.white.opacity(0.15)],
                                startPoint: .topLeading, endPoint: .bottom
                            ),
                            lineWidth: 1
                        )
                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.45), Color.clear],
                                startPoint: .top, endPoint: .center
                            )
                        )
                        .blendMode(.plusLighter)
                        .allowsHitTesting(false)
                }
                .shadow(color: enabled ? tint.opacity(0.45) : .clear, radius: 18, x: 0, y: 8)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// Translucent secondary button.
struct MGlassButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold, design: .rounded))
            .foregroundStyle(MTheme.textPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                GlassPanel(corner: 20, strength: 1.2)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// Small glass chip used for tags, counters and inline actions.
struct GlassChip: View {
    let text: String
    var symbol: String? = nil
    var tint: Color = MTheme.green

    var body: some View {
        HStack(spacing: 5) {
            if let symbol {
                Image(systemName: symbol).font(.system(size: 11, weight: .bold))
            }
            Text(text).font(.system(size: 12, weight: .bold, design: .rounded))
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 11)
        .padding(.vertical, 6)
        .background(Capsule(style: .continuous).fill(tint.opacity(0.14)))
        .overlay(Capsule(style: .continuous).strokeBorder(tint.opacity(0.28), lineWidth: 1))
    }
}

/// Frosted glass overlay used while a long operation runs.
struct GlassBusyOverlay: View {
    let title: String
    var detail: String? = nil

    var body: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
            VStack(spacing: 14) {
                ProgressView()
                    .progressViewStyle(.circular)
                    .tint(MTheme.green)
                    .scaleEffect(1.1)
                Text(title)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(MTheme.textPrimary)
                    .multilineTextAlignment(.center)
                if let detail {
                    Text(detail)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(MTheme.textSecondary)
                }
            }
            .padding(.horizontal, 30)
            .padding(.vertical, 24)
            .frame(minWidth: 190)
            .glassPlate(corner: 26)
        }
        .transition(.opacity)
    }
}
