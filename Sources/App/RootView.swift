// SPDX-License-Identifier: GPL-3.0-only
//
//  RootView.swift
//  MUNDO+
//
//  Root shell: ambient Liquid Glass background + floating glass tab bar
//  (Home / Themes / Settings / About).
//

import SwiftUI

enum MundoTab: String, CaseIterable, Identifiable {
    case home
    case themes
    case settings
    case about

    var id: String { rawValue }

    var titleKey: String {
        switch self {
        case .home: return "tab.home"
        case .themes: return "tab.themes"
        case .settings: return "tab.settings"
        case .about: return "tab.about"
        }
    }

    var symbol: String {
        switch self {
        case .home: return "square.grid.2x2.fill"
        case .themes: return "paintpalette.fill"
        case .settings: return "slider.horizontal.3"
        case .about: return "info.circle.fill"
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var lang: LanguageStore
    @EnvironmentObject private var settings: SettingsStore
    @State private var tab: MundoTab = .home

    var body: some View {
        ZStack(alignment: .bottom) {
            AmbientBackground()

            Group {
                switch tab {
                case .home:
                    HomeView()
                case .themes:
                    ThemesView()
                case .settings:
                    SettingsView()
                case .about:
                    AboutView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            MundoTabBar(selection: $tab)
                .padding(.horizontal, 14)
                .padding(.bottom, 4)
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
    }
}

struct MundoTabBar: View {
    @Binding var selection: MundoTab
    @Namespace private var ns
    @EnvironmentObject private var lang: LanguageStore

    var body: some View {
        HStack(spacing: 4) {
            ForEach(MundoTab.allCases) { item in
                let active = item == selection
                Button {
                    guard item != selection else { return }
                    SettingsStore.shared.tapFeedback()
                    withAnimation(.spring(response: 0.36, dampingFraction: 0.78)) {
                        selection = item
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: item.symbol)
                            .font(.system(size: 17, weight: .semibold))
                        Text(T(item.titleKey))
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(active ? MTheme.ink : MTheme.textSecondary)
                    .padding(.vertical, 9)
                    .frame(maxWidth: .infinity)
                    .background(
                        Group {
                            if active {
                                Capsule(style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [MTheme.green, MTheme.green.opacity(0.82)],
                                            startPoint: .topLeading, endPoint: .bottomTrailing
                                        )
                                    )
                                    .overlay(
                                        Capsule(style: .continuous)
                                            .strokeBorder(Color.white.opacity(0.55), lineWidth: 0.8)
                                    )
                                    .shadow(color: MTheme.green.opacity(0.45), radius: 12, x: 0, y: 4)
                                    .matchedGeometryEffect(id: "tab-pill", in: ns)
                            } else {
                                Color.clear
                            }
                        }
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(5)
        .background(
            GlassPanel(corner: 34, strength: 1.15)
                .clipShape(Capsule(style: .continuous))
        )
    }
}
