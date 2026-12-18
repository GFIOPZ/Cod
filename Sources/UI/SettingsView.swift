// SPDX-License-Identifier: GPL-3.0-only
//
//  SettingsView.swift
//  MUNDO+
//
//  Section 2: default icon image, default name and language (Arabic / English).
//

import SwiftUI
import PhotosUI

struct SettingsView: View {
    @EnvironmentObject private var lang: LanguageStore
    @EnvironmentObject private var settings: SettingsStore

    @State private var photoItem: PhotosPickerItem?
    @State private var nameDraft: String = ""
    @State private var didSetup = false
    @State private var savedToast = false
    @State private var defaultPreview: UIImage?
    @State private var loadingPhoto = false

    var body: some View {
        ZStack {
            Color.clear
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    Text(T("tab.settings"))
                        .font(.system(size: 26, weight: .heavy, design: .rounded))
                        .foregroundStyle(MTheme.textPrimary)
                        .padding(.horizontal, 4)

                    defaultImageCard
                    defaultNameCard
                    languageCard
                    feedbackCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 120)
            }
        }
        .task {
            guard !didSetup else { return }
            didSetup = true
            nameDraft = settings.defaultName
            defaultPreview = settings.defaultImage
        }
        .onChange(of: photoItem) { item in
            guard let item else { return }
            loadPhoto(item)
        }
        .overlay(alignment: .top) {
            if savedToast {
                Text(T("settings.saved"))
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(MTheme.ink)
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(Capsule().fill(MTheme.green))
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
    }

    // MARK: Default image

    private var defaultImageCard: some View {
        MCard(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                Text(T("settings.defaultImage"))
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(MTheme.textPrimary)

                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(MTheme.surfaceHi)
                        if let preview = defaultPreview {
                            Image(uiImage: preview)
                                .resizable()
                                .scaledToFill()
                                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        } else {
                            Image(systemName: "photo")
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundStyle(MTheme.textTertiary)
                        }
                    }
                    .frame(width: 84, height: 84)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(MTheme.stroke, lineWidth: 1)
                    )

                    VStack(alignment: .leading, spacing: 8) {
                        PhotosPicker(selection: $photoItem, matching: .images, preferredItemEncoding: .current) {
                            HStack(spacing: 7) {
                                Image(systemName: "photo.badge.plus")
                                Text(T("settings.pick"))
                            }
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(MTheme.ink)
                            .padding(.horizontal, 16).padding(.vertical, 11)
                            .background(Capsule().fill(MTheme.green))
                        }
                        .buttonStyle(.plain)
                        .disabled(loadingPhoto)

                        if defaultPreview != nil {
                            Button {
                                settings.tapFeedback()
                                settings.defaultImageData = nil
                                defaultPreview = nil
                            } label: {
                                Text(T("settings.clear"))
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .foregroundStyle(MTheme.textSecondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    Spacer(minLength: 0)
                }

                Text(T("settings.defaultImage.footer"))
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(MTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: Default name

    private var defaultNameCard: some View {
        MCard(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                Text(T("settings.defaultName"))
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(MTheme.textPrimary)

                TextField(T("settings.defaultName.placeholder"), text: $nameDraft)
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

                Button {
                    settings.tapFeedback()
                    settings.defaultName = nameDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ? "MUNDO"
                        : nameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                    nameDraft = settings.defaultName
                    withAnimation { savedToast = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                        withAnimation { savedToast = false }
                    }
                } label: {
                    Text(T("settings.save"))
                }
                .buttonStyle(MSecondaryButtonStyle())

                Text(T("settings.defaultName.footer"))
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(MTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: Language

    private var languageCard: some View {
        MCard(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                Text(T("settings.lang"))
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(MTheme.textPrimary)

                HStack(spacing: 10) {
                    LangPill(code: "ar", label: "العربية", flag: "🇮🇶")
                    LangPill(code: "en", label: "English", flag: "🇬🇧")
                }

                Text(T("settings.lang.footer"))
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(MTheme.textSecondary)
            }
        }
    }

    // MARK: Feedback (haptics & sounds)

    private var feedbackCard: some View {
        MCard(padding: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text(T("settings.feedback"))
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(MTheme.textPrimary)
                Toggle(isOn: $settings.hapticsEnabled) {
                    Text(T("settings.haptics"))
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(MTheme.textPrimary)
                }
                .tint(MTheme.green)
                Text(T("settings.haptics.footer"))
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(MTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func loadPhoto(_ item: PhotosPickerItem) {
        loadingPhoto = true
        Task {
            defer { loadingPhoto = false }
            if let data = try? await item.loadTransferable(type: Data.self),
               let img = ImageTools.load(data, maxSide: 1400) {
                defaultPreview = img
                if let png = ImageTools.squareIcon(from: img, zoom: 1, offset: .zero, outputSide: 1024) {
                    settings.defaultImageData = png
                }
            }
        }
    }
}

private struct LangPill: View {
    @EnvironmentObject private var lang: LanguageStore
    @EnvironmentObject private var settings: SettingsStore
    let code: String
    let label: String
    let flag: String

    var body: some View {
        let active = lang.code == code
        Button {
            guard lang.code != code else { return }
            settings.tapFeedback()
            withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                lang.code = code
            }
        } label: {
            HStack(spacing: 8) {
                Text(flag).font(.system(size: 16))
                Text(label)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                if active {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 14, weight: .semibold))
                }
            }
            .foregroundStyle(active ? MTheme.ink : MTheme.textPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(active ? MTheme.green : MTheme.surfaceHi)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(active ? Color.clear : MTheme.stroke, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}
