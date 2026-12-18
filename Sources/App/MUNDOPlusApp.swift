// SPDX-License-Identifier: GPL-3.0-only
//
//  MUNDOPlusApp.swift
//  MUNDO+
//
//  App entry point.
//

import SwiftUI

@main
struct MUNDOPlusApp: App {
    @StateObject private var lang = LanguageStore.shared
    @StateObject private var settings = SettingsStore.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(lang)
                .environmentObject(settings)
                .environment(\.layoutDirection, lang.direction)
                .preferredColorScheme(.dark)
        }
    }
}
