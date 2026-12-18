// SPDX-License-Identifier: GPL-3.0-only
//
//  IconEditorView.swift
//  MUNDO+
//
//  The icon editor: pick a photo, crop it to a square, type the name and apply.
//

import SwiftUI
import PhotosUI

struct IconEditorView: View {
    let app: HomeScreenApp
    @ObservedObject var store: IconStoreModel
    @EnvironmentObject private var lang: LanguageStore
    @EnvironmentObject private var settings: SettingsStore
    @Environment(\.dismiss) private var dismiss

    @State private var image: UIImage?
    @State private var zoom: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var zoomStart: CGFloat = 1
    @State private var dragStart: CGSize = .zero
    @State private var dragging = false

    @State private var name: String = ""
    @State private var hideOriginal: Bool = true
    @State private var photoItem: PhotosPickerItem?
    @State private var loadingPhoto = false
    @State private var usingDefault = false
    @State private var showRespring = false
    @State private var didSetup = false
    @State private var resultAlert: AlertInfo?
    @State private var pendingRespring = false
    @State private var restoredOK = false

    private var existingRecord: ThemedIconRecord? {
        store.records.first { $0.bundleID == app.bundleID }
    }

    var body: some View {
        ZStack {
            MTheme.bg.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    appHeader
                    imageCard
                    nameCard
                    optionsCard
                    actions
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 40)
            }

            if store.busy { BusyOverlay(title: store.busyTitle) }
        }
        .navigationTitle(app.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(MTheme.bg, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .task {
            guard !didSetup else { return }
            didSetup = true
            if let rec = existingRecord {
                name = rec.title
            } else {
                name = settings.defaultName
            }
            if let def = settings.defaultImage {
                image = ImageTools.normalized(def)
                usingDefault = true
            }
        }
        .onChange(of: photoItem) { item in
            guard let item else { return }
            loadPhoto(item)
        }
        .fullScreenCover(isPresented: $showRespring) {
            NeoSpringView()
        }
        .alert(resultAlert?.title ?? "", isPresented: Binding(
            get: { resultAlert != nil },
            set: { if !$0 { resultAlert = nil } }
        )) {
            if pendingRespring {
                Button(T("editor.success.respring")) {
                    pendingRespring = false
                    resultAlert = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        showRespring = true
                    }
                }
                Button(T("editor.success.later"), role: .cancel) {
                    pendingRespring = false
                    resultAlert = nil
                }
            } else {
                Button(T("common.ok")) { resultAlert = nil }
            }
        } message: {
            if let msg = resultAlert?.message { Text(msg) }
        }
    }

    // MARK: Header

    private var appHeader: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(MTheme.surfaceHi)
                Text(String(app.displayName.first ?? "A").uppercased())
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundStyle(MTheme.green)
            }
            .frame(width: 52, height: 52)

            VStack(alignment: .leading, spacing: 3) {
                Text(app.displayName)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(MTheme.textPrimary)
                    .lineLimit(1)
                Text(app.bundleID)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(MTheme.textTertiary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            if existingRecord != nil {
                Text(T("editor.already"))
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(MTheme.green)
                    .padding(.horizontal, 8).padding(.vertical, 5)
                    .background(Capsule().fill(MTheme.green.opacity(0.14)))
            }
        }
    }

    // MARK: Image card + cropper

    private var imageCard: some View {
        MCard(padding: 14) {
            VStack(spacing: 12) {
                HStack {
                    Text(T("editor.image"))
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(MTheme.textSecondary)
                    Spacer()
                    if image != nil {
                        Button(T("editor.reset")) {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                zoom = 1; zoomStart = 1; offset = .zero
                            }
                        }
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(MTheme.green)
                    }
                }

                if let image {
                    SquareCropper(image: image, zoom: $zoom, offset: $offset,
                                  zoomStart: $zoomStart, dragStart: $dragStart, dragging: $dragging)
                        .frame(maxWidth: .infinity)
                        .aspectRatio(1, contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(MTheme.stroke, lineWidth: 1)
                        )
                    Text(T("editor.cropHint"))
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(MTheme.textTertiary)
                        .frame(maxWidth: .infinity, alignment: .center)
                    if usingDefault {
                        Text(T("editor.defaultImageHint"))
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(MTheme.green.opacity(0.85))
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(MTheme.surfaceHi)
                        VStack(spacing: 10) {
                            Image(systemName: "photo.on.rectangle.angled")
                                .font(.system(size: 30, weight: .semibold))
                                .foregroundStyle(MTheme.textTertiary)
                            Text(T("editor.chooseImage"))
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundStyle(MTheme.textSecondary)
                        }
                    }
                    .aspectRatio(1, contentMode: .fit)
                }

                PhotosPicker(selection: $photoItem, matching: .images, preferredItemEncoding: .current) {
                    HStack(spacing: 8) {
                        Image(systemName: "photo.stack")
                        Text(T(image == nil ? "editor.chooseImage" : "editor.changeImage"))
                    }
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(MTheme.textPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: MTheme.cornerSmall, style: .continuous)
                            .fill(MTheme.surfaceHi)
                            .overlay(
                                RoundedRectangle(cornerRadius: MTheme.cornerSmall, style: .continuous)
                                    .stroke(MTheme.stroke, lineWidth: 1)
                            )
                    )
                }
                .buttonStyle(.plain)
                .disabled(loadingPhoto)
            }
        }
    }

    // MARK: Name field

    private var nameCard: some View {
        MCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                Text(T("editor.name"))
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(MTheme.textSecondary)
                TextField(T("editor.name.placeholder"), text: $name)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(MTheme.textPrimary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 13)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(MTheme.surfaceHi)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(MTheme.stroke, lineWidth: 1)
                            )
                    )
                    .submitLabel(.done)
            }
        }
    }

    // MARK: Options

    private var optionsCard: some View {
        MCard(padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                Toggle(isOn: $hideOriginal) {
                    Text(T("editor.hideOriginal"))
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(MTheme.textPrimary)
                }
                .tint(MTheme.green)
                Text(T("editor.hideOriginal.footer"))
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(MTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: Actions

    private var actions: some View {
        VStack(spacing: 10) {
            Button {
                settings.tapFeedback()
                applyIcon()
            } label: {
                HStack(spacing: 8) {
                    if store.busy {
                        ProgressView().tint(MTheme.ink)
                    } else {
                        Image(systemName: "checkmark.circle.fill")
                    }
                    Text(T("editor.apply"))
                }
            }
            .buttonStyle(MPrimaryButtonStyle(enabled: image != nil && !store.busy))
            .disabled(image == nil || store.busy)

            if let rec = existingRecord {
                Button {
                    settings.tapFeedback()
                    Task {
                        if await store.restore(rec) {
                            restoredOK = true
                            resultAlert = AlertInfo(title: T("editor.restore.success.title"),
                                                    message: T("editor.restore.success.msg"))
                            pendingRespring = true
                        }
                    }
                } label: {
                    Text(T("editor.restore"))
                }
                .buttonStyle(MSecondaryButtonStyle())
            }
        }
    }

    // MARK: Actions logic

    private func loadPhoto(_ item: PhotosPickerItem) {
        loadingPhoto = true
        Task {
            defer { loadingPhoto = false }
            if let data = try? await item.loadTransferable(type: Data.self),
               let loaded = ImageTools.load(data) {
                image = loaded
                usingDefault = false
                zoom = 1; zoomStart = 1; offset = .zero
            } else {
                resultAlert = AlertInfo(title: T("error.title"), message: T("err.icondata"))
            }
        }
    }

    private func clampedOffset() -> CGSize {
        let side = max(UIScreen.main.bounds.width - 64, 1)
        guard let image else { return .zero }
        let base = max(side / image.size.width, side / image.size.height) * max(zoom, 1)
        let drawW = image.size.width * base
        let drawH = image.size.height * base
        let maxX = max(drawW - side, 0) / 2 / side
        let maxY = max(drawH - side, 0) / 2 / side
        return CGSize(width: min(max(offset.width, -maxX), maxX),
                      height: min(max(offset.height, -maxY), maxY))
    }

    private func applyIcon() {
        guard let image else { return }
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            resultAlert = AlertInfo(title: T("error.title"), message: T("err.emptyName"))
            return
        }
        let off = clampedOffset()
        guard let png = ImageTools.squareIcon(from: image, zoom: zoom, offset: off, outputSide: 1024) else {
            resultAlert = AlertInfo(title: T("error.title"), message: T("err.icondata"))
            return
        }
        Task {
            let result = await store.apply(bundleID: app.bundleID, title: trimmedName,
                                           iconPNG: png, hideOriginal: hideOriginal)
            switch result {
            case .success:
                settings.successFeedback()
                pendingRespring = true
                resultAlert = AlertInfo(title: T("editor.success.title"), message: T("editor.success.msg"))
            case .failure(let error):
                pendingRespring = false
                resultAlert = AlertInfo(title: T("error.title"), message: error.localizedDescription)
            }
        }
    }
}

// MARK: - Square cropper view (matches ImageTools.squareIcon math)

struct SquareCropper: View {
    let image: UIImage
    @Binding var zoom: CGFloat
    @Binding var offset: CGSize
    @Binding var zoomStart: CGFloat
    @Binding var dragStart: CGSize
    @Binding var dragging: Bool

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let z = max(zoom, 1)
            let base = max(side / image.size.width, side / image.size.height) * z
            let drawW = image.size.width * base
            let drawH = image.size.height * base

            let maxX = max(drawW - side, 0) / 2 / side
            let maxY = max(drawH - side, 0) / 2 / side
            let nx = min(max(offset.width, -maxX), maxX)
            let ny = min(max(offset.height, -maxY), maxY)

            let x = (side - drawW) / 2 + nx * side
            let y = (side - drawH) / 2 + ny * side

            ZStack {
                Color.black
                Image(uiImage: image)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: drawW, height: drawH)
                    .position(x: x + drawW / 2, y: y + drawH / 2)
            }
            .frame(width: side, height: side)
            .clipped()
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 1)
                    .onChanged { value in
                        if !dragging {
                            dragging = true
                            dragStart = offset
                        }
                        let dx = dragStart.width + value.translation.width / side
                        let dy = dragStart.height + value.translation.height / side
                        offset = CGSize(width: min(max(dx, -maxX), maxX),
                                        height: min(max(dy, -maxY), maxY))
                    }
                    .onEnded { _ in dragging = false }
            )
            .simultaneousGesture(
                MagnificationGesture()
                    .onChanged { value in
                        if zoomStart == 1 && value == 1 { return }
                        zoom = min(max(zoomStart * value, 1), 5)
                    }
                    .onEnded { _ in
                        zoomStart = zoom
                    }
            )
            .onAppear {
                if zoomStart < 1 { zoomStart = 1 }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }
}
