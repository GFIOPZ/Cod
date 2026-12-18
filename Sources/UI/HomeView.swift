// SPDX-License-Identifier: GPL-3.0-only
//
//  HomeView.swift
//  MUNDO+
//
//  Section 1: pick an app, pick a photo, apply — plus the safety backup card
//  and the list of customised icons.
//

import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var lang: LanguageStore
    @EnvironmentObject private var settings: SettingsStore
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var store = IconStoreModel()
    @State private var showPicker = false
    @State private var editingApp: HomeScreenApp?
    @State private var showRestoreAllConfirm = false
    @State private var showRespring = false
    @State private var restoredToast = false

    var body: some View {
        ZStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    header
                    backupCard
                    if !store.repairedBundleIDs.isEmpty { repairCard }
                    if !store.records.isEmpty { themedSection }
                    appsSection
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 120)
            }
            .background(Color.clear)

            if store.busy { BusyOverlay(title: store.busyTitle) }
        }
        .task { await store.refreshApps() }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                Task { await store.runRepairIfNeeded() }
            }
        }
        .onChange(of: showRespring) { showing in
            if !showing { store.dismissRepairNotice() }
        }
        .sheet(isPresented: $showPicker) {
            IconFlowView(store: store)
                .environmentObject(lang)
                .environmentObject(settings)
        }
        .sheet(item: $editingApp) { app in
            NavigationStack {
                IconEditorView(app: app, store: store)
            }
            .environmentObject(lang)
            .environmentObject(settings)
        }
        .fullScreenCover(isPresented: $showRespring) {
            NeoSpringView()
        }
        .confirmationDialog(T("home.restoreAll.confirm.title"), isPresented: $showRestoreAllConfirm, titleVisibility: .visible) {
            Button(T("home.restoreAll"), role: .destructive) {
                Task {
                    await store.restoreAll()
                    if store.offerRespring {
                        store.offerRespring = false
                        showRespring = true
                    }
                }
            }
            Button(T("common.cancel"), role: .cancel) {}
        } message: {
            Text(T("home.restoreAll.confirm.msg"))
        }
        .alert(store.alert?.title ?? "", isPresented: Binding(
            get: { store.alert != nil },
            set: { if !$0 { store.alert = nil } }
        )) {
            Button(T("common.ok")) { store.alert = nil }
        } message: {
            if let msg = store.alert?.message { Text(msg) }
        }
        .overlay(alignment: .top) {
            if restoredToast {
                Text(T("home.restored"))
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(MTheme.ink)
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(Capsule().fill(MTheme.green))
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center, spacing: 14) {
                Image("Logo")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 56, height: 56)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(MTheme.stroke, lineWidth: 1)
                    )
                VStack(alignment: .leading, spacing: 3) {
                    Text("MUNDO+")
                        .font(.system(size: 26, weight: .heavy, design: .rounded))
                        .foregroundStyle(MTheme.textPrimary)
                    Text(T("brand.tagline"))
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(MTheme.textSecondary)
                }
                Spacer(minLength: 0)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(T("home.hero.badge"))
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(MTheme.green)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(Capsule().fill(MTheme.green.opacity(0.14)))
                Text(T("home.hero.title"))
                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                    .foregroundStyle(MTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(T("home.hero.sub"))
                    .font(.system(size: 14, weight: .regular, design: .rounded))
                    .foregroundStyle(MTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button {
                settings.tapFeedback()
                showPicker = true
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "wand.and.stars")
                    Text(T("home.change"))
                }
            }
            .buttonStyle(MPrimaryButtonStyle())
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(GlassPanel(corner: 30, tint: MTheme.green.opacity(0.55)))
    }

    // MARK: Backup card

    private var backupCard: some View {
        MCard(padding: 16) {
            HStack(spacing: 14) {
                ZStack {
                    Circle().fill(MTheme.green.opacity(0.14)).frame(width: 42, height: 42)
                    Image(systemName: store.hasLayoutBackup ? "checkmark.shield.fill" : "shield")
                        .foregroundStyle(MTheme.green)
                        .font(.system(size: 18, weight: .semibold))
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(store.hasLayoutBackup ? T("home.backup.ok") : T("home.backup.none"))
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(MTheme.textPrimary)
                    if let date = store.backupDate {
                        Text(T("home.backup.date") + " · " + Self.dateFormatter.string(from: date))
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(MTheme.textSecondary)
                    } else {
                        Text(T("home.backup.desc"))
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(MTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 0)
                Button {
                    settings.tapFeedback()
                    Task { await store.manualBackup() }
                } label: {
                    Text(T("home.backup.manual"))
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(MTheme.ink)
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(Capsule().fill(MTheme.green))
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: Repair notice

    private var repairCard: some View {
        MCard(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle().fill(MTheme.green.opacity(0.16)).frame(width: 42, height: 42)
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .foregroundStyle(MTheme.green)
                            .font(.system(size: 18, weight: .semibold))
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text(T("home.repair.title"))
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(MTheme.textPrimary)
                        Text(store.repairedBundleIDs
                            .map { AppCatalog.name(for: $0, lang: lang.code) }
                            .joined(separator: " · "))
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(MTheme.textSecondary)
                            .lineLimit(2)
                    }
                }
                Text(T("home.repair.desc"))
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(MTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 10) {
                    Button {
                        settings.tapFeedback()
                        showRespring = true
                    } label: {
                        Text(T("home.repair.respring"))
                    }
                    .buttonStyle(MPrimaryButtonStyle())
                    Button {
                        store.dismissRepairNotice()
                    } label: {
                        Text(T("common.ok"))
                    }
                    .buttonStyle(MSecondaryButtonStyle())
                }
            }
        }
    }

    // MARK: Themed icons

    private var themedSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                MSectionTitle(text: T("home.themed"))
                Button {
                    settings.tapFeedback()
                    showRestoreAllConfirm = true
                } label: {
                    Text(T("home.restoreAll"))
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(MTheme.green)
                }
                .buttonStyle(.plain)
            }
            VStack(spacing: 10) {
                ForEach(store.records) { rec in
                    ThemedRow(record: rec, store: store) {
                        settings.tapFeedback()
                        editingApp = HomeScreenApp(
                            bundleID: rec.bundleID,
                            displayName: AppCatalog.name(for: rec.bundleID, lang: lang.code)
                        )
                    } onRestored: {
                        settings.successFeedback()
                        withAnimation { restoredToast = true }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                            withAnimation { restoredToast = false }
                        }
                        // The Home Screen only shows the original icon again after a
                        // SpringBoard refresh — offer it right away.
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                            showRespring = true
                        }
                    }
                }
            }
        }
    }

    // MARK: Apps

    private var appsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            MSectionTitle(text: T("home.apps"))
            if store.homeApps.isEmpty {
                MCard(padding: 18) {
                    VStack(spacing: 12) {
                        Text(T("home.apps.empty"))
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundStyle(MTheme.textSecondary)
                            .multilineTextAlignment(.center)
                        Button(T("home.retry")) {
                            Task { await store.refreshApps() }
                        }
                        .buttonStyle(MSecondaryButtonStyle())
                    }
                }
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 12)], spacing: 12) {
                    ForEach(store.homeApps) { app in
                        Button {
                            settings.tapFeedback()
                            editingApp = app
                        } label: {
                            AppTile(app: app)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f
    }()
}

// MARK: - App tile

struct AppTile: View {
    let app: HomeScreenApp

    private var tint: Color {
        let palette: [Color] = [
            Color(red: 0.20, green: 0.60, blue: 0.95),
            Color(red: 0.93, green: 0.38, blue: 0.42),
            Color(red: 0.55, green: 0.42, blue: 0.92),
            Color(red: 0.96, green: 0.62, blue: 0.20),
            Color(red: 0.16, green: 0.72, blue: 0.52),
            Color(red: 0.86, green: 0.32, blue: 0.66),
            Color(red: 0.26, green: 0.70, blue: 0.78),
        ]
        var h: UInt64 = 5381
        for b in app.bundleID.utf8 { h = (h &* 33) &+ UInt64(b) }
        return palette[Int(h % UInt64(palette.count))]
    }

    private var initial: String {
        String(app.displayName.first ?? "A").uppercased()
    }

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [tint.opacity(0.95), tint.opacity(0.55)],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        )
                    )
                Text(initial)
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
            }
            .frame(width: 60, height: 60)
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(MTheme.stroke, lineWidth: 1)
            )

            Text(app.displayName)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(MTheme.textSecondary)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(width: 84)
        }
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(MTheme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(MTheme.stroke, lineWidth: 1)
                )
        )
    }
}

// MARK: - Themed icon row

struct ThemedRow: View {
    let record: ThemedIconRecord
    @ObservedObject var store: IconStoreModel
    var onEdit: () -> Void
    var onRestored: () -> Void
    @State private var thumb: UIImage?

    init(record: ThemedIconRecord, store: IconStoreModel, onEdit: @escaping () -> Void, onRestored: @escaping () -> Void) {
        self.record = record
        self.store = store
        self.onEdit = onEdit
        self.onRestored = onRestored
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(MTheme.surfaceHi)
                if let thumb {
                    Image(uiImage: thumb)
                        .resizable()
                        .scaledToFill()
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                } else {
                    Image(systemName: "photo")
                        .foregroundStyle(MTheme.textTertiary)
                }
            }
            .frame(width: 46, height: 46)

            VStack(alignment: .leading, spacing: 2) {
                Text(record.title)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(MTheme.textPrimary)
                    .lineLimit(1)
                Text(AppCatalog.name(for: record.bundleID, lang: LanguageStore.shared.code))
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(MTheme.textSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)

            Button {
                Task {
                    if await store.restore(record) { onRestored() }
                }
            } label: {
                Text(T("home.restore"))
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(MTheme.textPrimary)
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(Capsule().fill(MTheme.surfaceHi))
                    .overlay(Capsule().stroke(MTheme.stroke, lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(MTheme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(MTheme.stroke, lineWidth: 1)
                )
        )
        .contentShape(Rectangle())
        .onTapGesture { onEdit() }
        .task(id: record.webclipID) {
            let data = IconStore.shared.thumbnailData(for: record)
            thumb = data.flatMap { ImageTools.thumbnail($0, side: 92) }
        }
    }
}

// MARK: - Busy overlay

struct BusyOverlay: View {
    let title: String
    var body: some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()
            VStack(spacing: 12) {
                ProgressView().tint(MTheme.green)
                Text(title)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(MTheme.textPrimary)
            }
            .padding(.horizontal, 26).padding(.vertical, 20)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(MTheme.surface)
                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(MTheme.stroke, lineWidth: 1))
            )
        }
        .transition(.opacity)
    }
}

// MARK: - Pick-app flow (single sheet with a navigation stack)

struct IconFlowView: View {
    @EnvironmentObject private var lang: LanguageStore
    @EnvironmentObject private var settings: SettingsStore
    @ObservedObject var store: IconStoreModel
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private var results: [HomeScreenApp] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return store.homeApps }
        return store.homeApps.filter { app in
            app.displayName.lowercased().contains(q)
                || app.bundleID.lowercased().contains(q)
                || AppCatalog.matches(app.bundleID, query: q)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientBackground(intensity: 0.8)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 12) {
                        searchField
                        if results.isEmpty {
                            MCard(padding: 18) {
                                Text(T("home.apps.empty"))
                                    .font(.system(size: 13, weight: .medium, design: .rounded))
                                    .foregroundStyle(MTheme.textSecondary)
                            }
                        } else {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 12)], spacing: 12) {
                                ForEach(results) { app in
                                    NavigationLink {
                                        IconEditorView(app: app, store: store)
                                    } label: {
                                        AppTile(app: app)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 8)
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle(T("home.apps"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(T("common.done")) { dismiss() }
                        .foregroundStyle(MTheme.green)
                }
            }
            .toolbarBackground(MTheme.bg, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .task { if store.homeApps.isEmpty { await store.refreshApps() } }
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(MTheme.textTertiary)
            TextField(T("home.search"), text: $query)
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(MTheme.textPrimary)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(MTheme.surface)
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(MTheme.stroke, lineWidth: 1))
        )
    }
}
