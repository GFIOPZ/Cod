// SPDX-License-Identifier: GPL-3.0-only
//
//  ThemesView.swift
//  MUNDO+
//
//  Section 2: pro icon themes. Pick a theme, pick as many apps as you like and
//  apply the whole look in one go (cinema, combat, black gold, neon, ...).
//

import SwiftUI
import UIKit

// MARK: - Gallery

struct ThemesView: View {
    @EnvironmentObject private var lang: LanguageStore
    @EnvironmentObject private var settings: SettingsStore
    @ObservedObject private var library = ThemeLibrary.shared
    @StateObject private var store = IconStoreModel()
    @State private var activeTheme: MundoTheme?
    @State private var showBuilder = false

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14),
    ]

    var body: some View {
        ZStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    MScreenTitle(text: T("tab.themes"), subtitle: T("themes.sub"))

                    Button {
                        settings.tapFeedback()
                        showBuilder = true
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "wand.and.stars")
                            Text(T("themes.new"))
                        }
                    }
                    .buttonStyle(MPrimaryButtonStyle())

                    if !library.custom.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            MSectionTitle(text: T("themes.custom"))
                            LazyVGrid(columns: columns, spacing: 14) {
                                ForEach(library.custom) { theme in
                                    Button {
                                        settings.tapFeedback()
                                        activeTheme = theme
                                    } label: {
                                        ThemeCard(theme: theme)
                                    }
                                    .buttonStyle(.plain)
                                    .contextMenu {
                                        Button(role: .destructive) {
                                            library.remove(theme)
                                        } label: {
                                            Label(T("themes.delete"), systemImage: "trash")
                                        }
                                    }
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        MSectionTitle(text: T("themes.pro"))
                        LazyVGrid(columns: columns, spacing: 14) {
                            ForEach(MundoTheme.builtIn) { theme in
                                Button {
                                    settings.tapFeedback()
                                    activeTheme = theme
                                } label: {
                                    ThemeCard(theme: theme)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Text(T("themes.note"))
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(MTheme.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 4)
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 120)
            }
        }
        .task { await store.refreshApps() }
        .sheet(item: $activeTheme) { theme in
            ThemeApplyView(theme: theme, store: store)
                .environmentObject(lang)
                .environmentObject(settings)
        }
        .sheet(isPresented: $showBuilder) {
            ThemeBuilderView()
                .environmentObject(lang)
                .environmentObject(settings)
        }
    }
}

// MARK: - Theme card

struct ThemeCard: View {
    let theme: MundoTheme
    @EnvironmentObject private var lang: LanguageStore
    @State private var previews: [UIImage] = []

    private let samples: [(bundle: String, name: String)] = [
        ("net.whatsapp.WhatsApp", "WhatsApp"),
        ("com.burbn.instagram", "Instagram"),
        ("com.apple.game", "Game"),
    ]

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: -8) {
                ForEach(Array(previews.enumerated()), id: \.offset) { _, img in
                    Image(uiImage: img)
                        .resizable()
                        .frame(width: 42, height: 42)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.28), lineWidth: 0.8)
                        )
                        .shadow(color: .black.opacity(0.35), radius: 4, x: 0, y: 2)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 46)

            Text(theme.name(for: lang.code))
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(MTheme.textPrimary)
                .lineLimit(1)

            Text(T("pattern." + theme.pattern))
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(MTheme.textSecondary)
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity)
        .background(GlassPanel(corner: 26, tint: theme.glowColor.opacity(0.55)))
        .task(id: theme.id) { renderPreviews() }
    }

    private func renderPreviews() {
        guard previews.isEmpty else { return }
        let current = theme
        let list = samples
        DispatchQueue.global(qos: .userInitiated).async {
            let images: [UIImage] = list.compactMap { item in
                ThemeIconRenderer.render(theme: current, appName: item.name,
                                         bundleID: item.bundle, side: 126)
            }
            DispatchQueue.main.async {
                previews = images
            }
        }
    }
}

// MARK: - Apply a theme to many apps

struct ThemeApplyView: View {
    let theme: MundoTheme
    @ObservedObject var store: IconStoreModel
    @EnvironmentObject private var lang: LanguageStore
    @EnvironmentObject private var settings: SettingsStore
    @Environment(\.dismiss) private var dismiss

    @State private var selected: Set<String> = []
    @State private var query = ""
    @State private var applying = false
    @State private var doneCount = 0
    @State private var totalCount = 0
    @State private var successCount = 0
    @State private var failures = 0
    @State private var resultShown = false
    @State private var resultTitle = ""
    @State private var resultMessage = ""
    @State private var showRespring = false
    @State private var previews: [String: UIImage] = [:]

    private var filtered: [HomeScreenApp] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return store.homeApps }
        return store.homeApps.filter { app in
            app.displayName.lowercased().contains(q)
                || app.bundleID.lowercased().contains(q)
                || AppCatalog.matches(app.bundleID, query: q)
        }
    }

    private var chosenApps: [HomeScreenApp] {
        store.homeApps.filter { selected.contains($0.bundleID) }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientBackground(intensity: 0.75)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        heroCard
                        if !chosenApps.isEmpty { selectedPreview }
                        appsCard
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 8)
                    .padding(.bottom, 110)
                }

                if applying {
                    GlassBusyOverlay(title: T("themes.applying"),
                                     detail: String(format: T("themes.progress"), doneCount, totalCount))
                }
            }
            .navigationTitle(theme.name(for: lang.code))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(T("common.done")) { dismiss() }
                        .foregroundStyle(MTheme.green)
                }
            }
            .safeAreaInset(edge: .bottom) {
                applyBar
            }
        }
        .alert(resultTitle, isPresented: $resultShown) {
            Button(T("common.ok")) {
                if successCount > 0 { showRespring = true }
            }
        } message: {
            Text(resultMessage)
        }
        .fullScreenCover(isPresented: $showRespring) {
            NeoSpringView()
        }
        .task { if store.homeApps.isEmpty { await store.refreshApps() } }
    }

    // MARK: Hero

    private var heroCard: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(
                        LinearGradient(colors: [theme.topColor, theme.bottomColor],
                                       startPoint: .top, endPoint: .bottom)
                    )
                Image(systemName: theme.symbol)
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(theme.accentColor)
            }
            .frame(width: 72, height: 72)
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.25), lineWidth: 1)
            )
            .shadow(color: theme.glowColor.opacity(0.5), radius: 16, x: 0, y: 6)

            VStack(alignment: .leading, spacing: 6) {
                Text(theme.name(for: lang.code))
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .foregroundStyle(MTheme.textPrimary)
                HStack(spacing: 8) {
                    GlassChip(text: T("pattern." + theme.pattern), symbol: "square.on.square", tint: theme.accentColor)
                    GlassChip(text: String(format: T("themes.selected"), selected.count), symbol: "checkmark.circle.fill")
                }
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(GlassPanel(corner: 26, tint: theme.glowColor.opacity(0.45)))
    }

    // MARK: Selected preview

    private var selectedPreview: some View {
        VStack(alignment: .leading, spacing: 10) {
            MSectionTitle(text: T("themes.preview"))
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(chosenApps.prefix(10)) { app in
                        VStack(spacing: 6) {
                            if let img = previews[app.bundleID] {
                                Image(uiImage: img)
                                    .resizable()
                                    .frame(width: 58, height: 58)
                                    .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                                            .strokeBorder(Color.white.opacity(0.25), lineWidth: 0.8)
                                    )
                            } else {
                                RoundedRectangle(cornerRadius: 15, style: .continuous)
                                    .fill(Color.white.opacity(0.08))
                                    .frame(width: 58, height: 58)
                            }
                            Text(app.displayName)
                                .font(.system(size: 10, weight: .medium, design: .rounded))
                                .foregroundStyle(MTheme.textSecondary)
                                .lineLimit(1)
                                .frame(width: 64)
                        }
                    }
                }
                .padding(.horizontal, 2)
            }
        }
    }

    // MARK: App picker

    private var appsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                MSectionTitle(text: T("themes.apps"))
                Spacer(minLength: 0)
                Button {
                    settings.tapFeedback()
                    toggleAll()
                } label: {
                    Text(selected.isEmpty ? T("themes.selectAll") : T("themes.clearAll"))
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(MTheme.green)
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(MTheme.textTertiary)
                TextField(T("themes.search"), text: $query)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(MTheme.textPrimary)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.white.opacity(0.07))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
                    )
            )

            if store.homeApps.isEmpty {
                Text(T("home.apps.empty"))
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(MTheme.textSecondary)
                Button(T("home.retry")) {
                    Task { await store.refreshApps() }
                }
                .buttonStyle(MSecondaryButtonStyle())
            } else if filtered.isEmpty {
                Text(T("themes.noApps"))
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(MTheme.textSecondary)
                    .padding(.vertical, 8)
            } else {
                VStack(spacing: 8) {
                    ForEach(filtered) { app in
                        appRow(app)
                    }
                }
            }
        }
    }

    private func appRow(_ app: HomeScreenApp) -> some View {
        let isOn = selected.contains(app.bundleID)
        return Button {
            settings.tapFeedback()
            toggle(app.bundleID)
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(
                            LinearGradient(colors: [theme.topColor, theme.bottomColor],
                                           startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                    Image(systemName: ThemeIconRenderer.symbolName(for: app.bundleID, appName: app.displayName))
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(theme.accentColor)
                }
                .frame(width: 38, height: 38)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.2), lineWidth: 0.8)
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text(app.displayName)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(MTheme.textPrimary)
                        .lineLimit(1)
                    Text(app.bundleID)
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundStyle(MTheme.textTertiary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(isOn ? MTheme.green : MTheme.textTertiary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.white.opacity(isOn ? 0.10 : 0.04))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(isOn ? MTheme.green.opacity(0.45) : Color.white.opacity(0.10),
                                          lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: Apply bar

    private var applyBar: some View {
        VStack(spacing: 8) {
            if !chosenApps.isEmpty {
                Text(String(format: T("themes.selected"), chosenApps.count))
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(MTheme.textSecondary)
            }
            Button {
                settings.tapFeedback()
                guard !chosenApps.isEmpty else { return }
                Task { await applyTheme() }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "paintbrush.pointed.fill")
                    Text(chosenApps.isEmpty
                         ? T("themes.apply")
                         : String(format: T("themes.apply.n"), chosenApps.count))
                }
            }
            .buttonStyle(MPrimaryButtonStyle(enabled: !chosenApps.isEmpty && !applying,
                                             tint: theme.glowColor))
            .disabled(chosenApps.isEmpty || applying)
        }
        .padding(.horizontal, 18)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(
            LinearGradient(colors: [Color.clear, Color.black.opacity(0.55)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        )
    }

    // MARK: Actions

    private func toggle(_ bundleID: String) {
        if selected.contains(bundleID) {
            selected.remove(bundleID)
        } else {
            selected.insert(bundleID)
        }
        refreshPreviews()
    }

    private func toggleAll() {
        if selected.isEmpty {
            selected = Set(store.homeApps.map { $0.bundleID })
        } else {
            selected.removeAll()
        }
        refreshPreviews()
    }

    private func refreshPreviews() {
        let chosen = chosenApps
        guard !chosen.isEmpty else { return }
        let code = lang.code
        let current = theme
        var missing: [HomeScreenApp] = []
        for app in chosen where previews[app.bundleID] == nil {
            missing.append(app)
        }
        guard !missing.isEmpty else { return }
        DispatchQueue.global(qos: .userInitiated).async {
            var rendered: [String: UIImage] = [:]
            for app in missing {
                let title = AppCatalog.name(for: app.bundleID, lang: code)
                if let image = ThemeIconRenderer.render(theme: current, appName: title,
                                                        bundleID: app.bundleID, side: 120) {
                    rendered[app.bundleID] = image
                }
            }
            DispatchQueue.main.async {
                var updated = previews
                for (key, value) in rendered { updated[key] = value }
                previews = updated
            }
        }
    }

    private func applyTheme() async {
        guard !applying, !store.busy else { return }
        let chosen = chosenApps
        guard !chosen.isEmpty else { return }
        let code = lang.code
        let current = theme

        applying = true
        failures = 0
        successCount = 0
        doneCount = 0
        totalCount = chosen.count

        for app in chosen {
            let title = AppCatalog.name(for: app.bundleID, lang: code)
            let png: Data? = await Task.detached(priority: .userInitiated) { () -> Data? in
                ThemeIconRenderer.render(theme: current, appName: title,
                                         bundleID: app.bundleID, side: 1024)?.pngData()
            }.value

            if let png {
                let result = await store.apply(bundleID: app.bundleID, title: title,
                                               iconPNG: png, hideOriginal: true)
                switch result {
                case .success:
                    successCount += 1
                case .failure:
                    failures += 1
                }
            } else {
                failures += 1
            }
            doneCount += 1
        }

        applying = false
        if failures == 0 {
            resultTitle = T("themes.done.title")
            resultMessage = String(format: T("themes.done.msg"), successCount)
        } else {
            resultTitle = T("themes.done.title")
            resultMessage = String(format: T("themes.done.partial"), successCount, failures)
        }
        resultShown = true
    }
}

// MARK: - Custom theme builder

struct ThemeBuilderView: View {
    @EnvironmentObject private var lang: LanguageStore
    @EnvironmentObject private var settings: SettingsStore
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var paletteIndex = 0
    @State private var symbol = "sparkles"
    @State private var pattern = "clean"
    @State private var previews: [UIImage] = []

    private let palettes: [(top: String, bottom: String, glow: String, accent: String)] = [
        ("#3A1D57", "#0A0512", "#C77DFF", "#F0DCFF"),
        ("#0D3346", "#03101A", "#3AD1FF", "#D6F6FF"),
        ("#4A1010", "#150303", "#FF5A45", "#FFC2B5"),
        ("#3B2A05", "#120C02", "#FFB627", "#FFE9B0"),
        ("#0B3A2A", "#02120C", "#2FD47A", "#B6FFD9"),
        ("#1A1A1E", "#000000", "#BFC5D2", "#F2F4F8"),
        ("#4A1030", "#14040E", "#FF6FB5", "#FFD1E9"),
        ("#0D1440", "#03040E", "#6C7BFF", "#D3D8FF"),
    ]

    private let symbols = [
        "sparkles", "film.fill", "flame.fill", "crown.fill", "bolt.fill",
        "leaf.fill", "snowflake", "heart.fill", "diamond.fill", "sun.max.fill",
        "soccerball", "gamecontroller.fill", "moon.stars.fill", "star.fill",
    ]

    private let patterns = ["clean", "film", "stripes", "dots", "grid"]

    private var draftName: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? T("builder.unnamed") : trimmed
    }

    private var draft: MundoTheme {
        let p = palettes[min(paletteIndex, palettes.count - 1)]
        return MundoTheme(id: "custom-\(paletteIndex)-\(symbol)-\(pattern)",
                          nameAR: draftName, nameEN: draftName, symbol: symbol,
                          topHex: p.top, bottomHex: p.bottom, glowHex: p.glow,
                          accentHex: p.accent, pattern: pattern, isCustom: true)
    }

    private var previewKey: String { "\(paletteIndex)-\(symbol)-\(pattern)" }

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientBackground(intensity: 0.75)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        previewCard
                        nameCard
                        paletteCard
                        symbolCard
                        patternCard
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 110)
                }
            }
            .navigationTitle(T("builder.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(T("common.cancel")) { dismiss() }
                        .foregroundStyle(MTheme.textSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(T("builder.save")) { save() }
                        .foregroundStyle(MTheme.green)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                }
            }
            .task(id: previewKey) { renderPreview() }
        }
    }

    // MARK: Sections

    private var previewCard: some View {
        VStack(spacing: 12) {
            HStack(spacing: 14) {
                ForEach(Array(previews.enumerated()), id: \.offset) { _, img in
                    Image(uiImage: img)
                        .resizable()
                        .frame(width: 74, height: 74)
                        .clipShape(RoundedRectangle(cornerRadius: 19, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 19, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.25), lineWidth: 1)
                        )
                        .shadow(color: .black.opacity(0.35), radius: 8, x: 0, y: 4)
                }
            }
            .frame(maxWidth: .infinity)
            Text(T("builder.preview"))
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(MTheme.textSecondary)
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(GlassPanel(corner: 28, tint: draft.glowColor.opacity(0.5)))
    }

    private var nameCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            MSectionTitle(text: T("builder.name"))
            TextField(T("builder.name.ph"), text: $name)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(MTheme.textPrimary)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color.white.opacity(0.07))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
                        )
                )
        }
    }

    private var paletteCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            MSectionTitle(text: T("builder.palette"))
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 60), spacing: 10)], spacing: 10) {
                ForEach(palettes.indices, id: \.self) { idx in
                    let p = palettes[idx]
                    Button {
                        settings.tapFeedback()
                        paletteIndex = idx
                    } label: {
                        ZStack {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(
                                    LinearGradient(colors: [Color(hex: p.top), Color(hex: p.bottom)],
                                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                                )
                            Circle()
                                .fill(Color(hex: p.glow))
                                .frame(width: 18, height: 18)
                                .blur(radius: 3)
                        }
                        .frame(height: 54)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(paletteIndex == idx ? MTheme.green : Color.white.opacity(0.18),
                                              lineWidth: paletteIndex == idx ? 2 : 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var symbolCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            MSectionTitle(text: T("builder.symbol"))
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(symbols, id: \.self) { sym in
                        Button {
                            settings.tapFeedback()
                            symbol = sym
                        } label: {
                            Image(systemName: sym)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(symbol == sym ? MTheme.ink : MTheme.textPrimary)
                                .frame(width: 46, height: 46)
                                .background(
                                    Circle().fill(symbol == sym ? MTheme.green : Color.white.opacity(0.08))
                                )
                                .overlay(
                                    Circle().strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private var patternCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            MSectionTitle(text: T("builder.pattern"))
            HStack(spacing: 8) {
                ForEach(patterns, id: \.self) { item in
                    Button {
                        settings.tapFeedback()
                        pattern = item
                    } label: {
                        Text(T("pattern." + item))
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(pattern == item ? MTheme.ink : MTheme.textPrimary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(pattern == item ? MTheme.green : Color.white.opacity(0.08))
                            )
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: Actions

    private func renderPreview() {
        let current = draft
        DispatchQueue.global(qos: .userInitiated).async {
            let samples: [(String, String)] = [
                ("net.whatsapp.WhatsApp", "WhatsApp"),
                ("com.burbn.instagram", "Instagram"),
                ("com.apple.game", "Game"),
            ]
            let images: [UIImage] = samples.compactMap { item in
                ThemeIconRenderer.render(theme: current, appName: item.1,
                                         bundleID: item.0, side: 168)
            }
            DispatchQueue.main.async {
                previews = images
            }
        }
    }

    private func save() {
        let p = palettes[min(paletteIndex, palettes.count - 1)]
        let theme = MundoTheme(
            id: "custom-\(UUID().uuidString)",
            nameAR: draftName, nameEN: draftName,
            symbol: symbol,
            topHex: p.top, bottomHex: p.bottom, glowHex: p.glow, accentHex: p.accent,
            pattern: pattern, isCustom: true
        )
        ThemeLibrary.shared.add(theme)
        settings.successFeedback()
        dismiss()
    }
}
