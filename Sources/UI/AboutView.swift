// SPDX-License-Identifier: GPL-3.0-only
//
//  AboutView.swift
//  MUNDO+
//
//  Section 3: about the app and the developer.
//

import SwiftUI

struct AboutView: View {
    @EnvironmentObject private var lang: LanguageStore

    private var version: String {
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let b = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(v) (\(b))"
    }

    var body: some View {
        ZStack {
            Color.clear
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    brandCard
                    developerCard
                    infoCard
                    creditsCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 120)
            }
        }
    }

    // MARK: Brand

    private var brandCard: some View {
        VStack(spacing: 14) {
            Image("Logo")
                .resizable()
                .scaledToFill()
                .frame(width: 108, height: 108)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(MTheme.stroke, lineWidth: 1)
                )
                .shadow(color: MTheme.green.opacity(0.22), radius: 22, y: 10)

            Text(T("app.name"))
                .font(.system(size: 30, weight: .heavy, design: .rounded))
                .foregroundStyle(MTheme.textPrimary)

            Text(T("brand.tagline"))
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(MTheme.textSecondary)
                .multilineTextAlignment(.center)

            Text(T("brand.desc"))
                .font(.system(size: 13, weight: .regular, design: .rounded))
                .foregroundStyle(MTheme.textSecondary.opacity(0.85))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)

            HStack(spacing: 6) {
                Image(systemName: "tag.fill")
                    .font(.system(size: 11))
                Text(T("about.version") + " " + version)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(MTheme.green)
            .padding(.horizontal, 12).padding(.vertical, 7)
            .background(Capsule().fill(MTheme.green.opacity(0.14)))
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [MTheme.surfaceHi, MTheme.surface],
                        startPoint: .top, endPoint: .bottom
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(MTheme.stroke, lineWidth: 1)
                )
        )
    }

    // MARK: Developer

    private var developerCard: some View {
        MCard(padding: 16) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [MTheme.green, MTheme.greenDeep],
                                startPoint: .topLeading, endPoint: .bottomTrailing
                            )
                        )
                    Text("H")
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundStyle(MTheme.ink)
                }
                .frame(width: 46, height: 46)

                VStack(alignment: .leading, spacing: 3) {
                    Text(T("about.developer"))
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(MTheme.textTertiary)
                        .tracking(0.8)
                    Text("hassany")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(MTheme.textPrimary)
                }
                Spacer(minLength: 0)
                Image(systemName: "checkmark.seal.fill")
                    .foregroundStyle(MTheme.green)
                    .font(.system(size: 20))
            }
        }
    }

    // MARK: Info

    private var infoCard: some View {
        MCard(padding: 16) {
            VStack(alignment: .leading, spacing: 14) {
                Text(T("about.info.title"))
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(MTheme.textPrimary)

                InfoRow(symbol: "clock.arrow.circlepath", text: T("about.info.backup"))
                InfoRow(symbol: "arrow.uturn.backward.circle", text: T("about.info.restore"))
                InfoRow(symbol: "iphone.gen3", text: T("about.info.support"))
            }
        }
    }

    // MARK: Credits

    private var creditsCard: some View {
        MCard(padding: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text(T("about.credits"))
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(MTheme.textPrimary)
                Text(T("about.credits.body"))
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(MTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(T("about.rights") + " · MUNDO+ 1.0")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(MTheme.textTertiary)
            }
        }
    }
}

private struct InfoRow: View {
    let symbol: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(MTheme.green)
                .frame(width: 22)
            Text(text)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(MTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }
}
