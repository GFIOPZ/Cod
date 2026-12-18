// SPDX-License-Identifier: GPL-3.0-only
//
//  SettingsStore.swift
//  MUNDO+
//
//  User preferences: default icon image, default icon name, haptics/sounds.
//

import Foundation
import Combine
import UIKit
import AudioToolbox

final class SettingsStore: ObservableObject {
    static let shared = SettingsStore()

    private let defaults = UserDefaults.standard
    private let nameKey = "mundo.defaultName.v1"
    private let hapticsKey = "mundo.haptics.v1"

    /// The default image used when the user doesn't pick one per app.
    @Published var defaultImageData: Data? {
        didSet { saveImage() }
    }

    /// The default name shown under icons.
    @Published var defaultName: String {
        didSet { defaults.set(defaultName, forKey: nameKey) }
    }

    @Published var hapticsEnabled: Bool {
        didSet { defaults.set(hapticsEnabled, forKey: hapticsKey) }
    }

    private var imageURL: URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("MUNDO", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("default-icon.png")
    }

    private init() {
        defaultName = defaults.string(forKey: nameKey) ?? "MUNDO"
        if defaults.object(forKey: hapticsKey) == nil {
            hapticsEnabled = true
        } else {
            hapticsEnabled = defaults.bool(forKey: hapticsKey)
        }
        defaultImageData = try? Data(contentsOf: imageURL)
    }

    private func saveImage() {
        let url = imageURL
        if let data = defaultImageData {
            try? data.write(to: url, options: .atomic)
        } else {
            try? FileManager.default.removeItem(at: url)
        }
    }

    var defaultImage: UIImage? {
        guard let data = defaultImageData else { return nil }
        return UIImage(data: data)
    }

    /// Light haptic tap + optional UI sound.
    func tapFeedback() {
        guard hapticsEnabled else { return }
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
        AudioServicesPlaySystemSound(1104)
    }

    func successFeedback() {
        guard hapticsEnabled else { return }
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        AudioServicesPlaySystemSound(1057)
    }
}
