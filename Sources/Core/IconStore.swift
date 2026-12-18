// SPDX-License-Identifier: GPL-3.0-only
//
//  IconStore.swift
//  MUNDO+
//
//  Custom app icons via WebClips (`ApplicationBundleIdentifier`) + automatic
//  in-place swap in SpringBoard's `IconState.plist` so the original app icon
//  moves to the App Library automatically on a SpringBoard refresh.
//
//  Adapted from Facet (GPL-3.0) by the MUNDO+ project.
//

import Foundation
import UIKit
import Darwin

enum IconStoreError: LocalizedError {
    case invalidInput(String)
    case io(String)
    case noBackup
    case verifyFailed

    var errorDescription: String? {
        switch self {
        case .invalidInput(let s): return s
        case .io(let s): return L("Read/write failed: ") + s
        case .noBackup: return L("err.restoreUnavailable")
        case .verifyFailed: return L("err.writeVerify")
        }
    }
}

struct HomeScreenApp: Identifiable, Hashable {
    let bundleID: String
    let displayName: String

    var id: String { bundleID }
}

struct ThemedIconRecord: Identifiable, Codable, Equatable {
    let id: UUID
    let bundleID: String
    let webclipID: String
    let title: String
    let hideOriginal: Bool
    let createdAt: Date
}

final class IconStore {
    static let shared = IconStore()

    private let fm = FileManager.default
    private let libraryRoot = "/private/var/mobile/Library"
    private let webClipsDir = "/private/var/mobile/Library/WebClips"
    private let iconStatePath = "/private/var/mobile/Library/SpringBoard/IconState.plist"
    private let desiredIconStatePath = "/private/var/mobile/Library/SpringBoard/DesiredIconState.plist"

    private let inPlaceBasePath = "/private/var/mobile/Library/SpringBoard/.mundo-icons"

    private var baseDir: URL {
        URL(fileURLWithPath: inPlaceBasePath, isDirectory: true)
    }

    private var backupsDir: URL {
        baseDir.appendingPathComponent("Backups", isDirectory: true)
    }

    private var thumbnailsDir: URL {
        baseDir.appendingPathComponent("Thumbnails", isDirectory: true)
    }

    private var recordsURL: URL {
        baseDir.appendingPathComponent("records.json")
    }

    private var iconStateBackupURL: URL {
        backupsDir.appendingPathComponent("IconState.plist")
    }

    private var desiredIconStateBackupURL: URL {
        backupsDir.appendingPathComponent("DesiredIconState.plist")
    }

    var hasLayoutBackup: Bool {
        Hotd0g.fileExists(iconStateBackupURL.path)
    }

    var backupDate: Date? {
        Hotd0g.modificationDate(iconStateBackupURL.path)
    }

    // MARK: - Records & Thumbnails

    func loadRecords() -> [ThemedIconRecord] {
        (try? readRecords()) ?? []
    }

    /// A failed read must never turn into an empty list during a mutation.
    private func readRecords() throws -> [ThemedIconRecord] {
        guard let data = try Hotd0g.readOptional(recordsURL.path) else {
            return []
        }
        let list = try JSONDecoder().decode([ThemedIconRecord].self, from: data)
        guard list.allSatisfy({ !$0.webclipID.isEmpty && !$0.webclipID.contains("/") }) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return list.sorted { $0.createdAt > $1.createdAt }
    }

    private func saveRecords(_ records: [ThemedIconRecord]) throws {
        try Hotd0g.ensureDirectory(baseDir.path)
        let data = try JSONEncoder().encode(records)
        try Hotd0g.writeCreating(recordsURL.path, data)
    }

    func thumbnailData(for record: ThemedIconRecord) -> Data? {
        let url = thumbnailsDir.appendingPathComponent("\(record.webclipID).png")
        if let thumb = (try? Hotd0g.readOptional(url.path)) ?? nil {
            return thumb
        }
        let clipIcon = "\(webClipsDir)/\(record.webclipID).webclip/icon.png"
        return (try? Hotd0g.readOptional(clipIcon)) ?? nil
    }

    private func saveThumbnail(_ pngData: Data, webclipID: String) {
        try? Hotd0g.ensureDirectory(thumbnailsDir.path)
        let url = thumbnailsDir.appendingPathComponent("\(webclipID).png")
        try? Hotd0g.writeCreating(url.path, pngData)
    }

    private func removeThumbnail(webclipID: String) {
        let url = thumbnailsDir.appendingPathComponent("\(webclipID).png")
        try? Hotd0g.remove(url.path)
    }

    // MARK: - Scan Home Screen Apps

    func scanHomeScreenApps() throws -> [HomeScreenApp] {
        try Hotd0g.grant(libraryRoot)
        let data: Data? = (try? Hotd0g.readOptional(iconStatePath)) ?? nil ?? fm.contents(atPath: iconStatePath)
        guard let data,
              let obj = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil),
              let dict = obj as? [String: Any] else {
            throw IconStoreError.io(L("err.noIconState"))
        }
        var found: [String] = []
        var seen = Set<String>()

        func collect(_ value: Any?) {
            if let str = value as? String {
                // Skip WebClip 32-hex IDs; keep standard reverse-DNS bundle IDs.
                let looksLikeBundle = str.contains(".") && !str.contains(" ")
                    && !str.contains("/") && !str.contains(":")
                if looksLikeBundle, seen.insert(str).inserted {
                    found.append(str)
                }
            } else if let arr = value as? [Any] {
                for item in arr { collect(item) }
            } else if let d = value as? [String: Any] {
                for value in d.values { collect(value) }
            }
        }

        collect(dict["buttonBar"])
        collect(dict["iconLists"])

        let lang = LanguageStore.shared.code
        return found.map { id in
            HomeScreenApp(bundleID: id, displayName: AppCatalog.name(for: id, lang: lang))
        }
    }

    // MARK: - Apply Custom Icon

    func apply(bundleID: String, title: String, iconPNG: Data, hideOriginal: Bool,
               log: (String) -> Void) throws -> ThemedIconRecord {
        let cleanID = bundleID.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanID.isEmpty, cleanID.contains(".") else {
            throw IconStoreError.invalidInput(L("err.invalidBundle"))
        }
        guard !cleanTitle.isEmpty else {
            throw IconStoreError.invalidInput(L("err.emptyName"))
        }
        guard iconPNG.count > 0 else {
            throw IconStoreError.invalidInput(L("err.icondata"))
        }

        try Hotd0g.grant(libraryRoot)
        try backupIconStateIfNeeded(log)

        // Reuse existing webclip if this bundleID was already themed.
        var records = try readRecords()
        let existingIndex = records.firstIndex { $0.bundleID == cleanID }
        let webclipID = existingIndex.map { records[$0].webclipID }
            ?? UUID().uuidString.replacingOccurrences(of: "-", with: "")

        try ensureDirectory(webClipsDir)
        do {
            try Hotd0g.grant(webClipsDir)
            log("granted \(webClipsDir)")
        } catch {
            log("direct WebClips grant failed (\(error.localizedDescription)), using Library lease")
        }
        let clipDir = "\(webClipsDir)/\(webclipID).webclip"
        try ensureDirectory(clipDir)

        // 1. icon.png
        let iconPath = "\(clipDir)/icon.png"
        try writeRawFile(iconPath, data: iconPNG)
        log("wrote \(webclipID).webclip/icon.png (\(iconPNG.count)B)")

        // 2. Info.plist → direct app launch.
        //
        // Only `ApplicationBundleIdentifier` launches the real app. The `URL` key
        // MUST be absent entirely: if it exists (even "https://mundo.local") iOS
        // treats the icon as a web bookmark, opens Safari instead of the app and
        // the user sees the app as a "reference/shortcut" rather than the app.
        let info: [String: Any] = [
            "ApplicationBundleIdentifier": cleanID,
            "IsAppClip": false,
            "FullScreen": true,
            "ContentMode": "UIWebClipContentModeRecommended",
            "Title": cleanTitle,
            "IconIsPrecomposed": true,
            "RemovalDisallowed": false,
        ]
        guard let infoData = try? PropertyListSerialization.data(fromPropertyList: info, format: .binary, options: 0) else {
            throw IconStoreError.io("could not encode WebClip Info.plist")
        }
        try writeRawFile("\(clipDir)/Info.plist", data: infoData)
        log("wrote \(webclipID).webclip/Info.plist → \(cleanID)")

        // 3. Update IconState.plist (+ DesiredIconState.plist if present)
        if hideOriginal {
            let swapped = try swapInIconState(from: cleanID, to: webclipID, appendIfMissing: true, log: log)
            log(swapped ? "replaced \(cleanID) in place with \(webclipID)" : "added \(webclipID) to home screen")
        } else {
            _ = try appendToIconStateIfAbsent(webclipID, log: log)
            log("added \(webclipID) to home screen (kept original)")
        }

        let record = ThemedIconRecord(
            id: existingIndex.map { records[$0].id } ?? UUID(),
            bundleID: cleanID,
            webclipID: webclipID,
            title: cleanTitle,
            hideOriginal: hideOriginal,
            createdAt: Date()
        )
        if let idx = existingIndex {
            records[idx] = record
        } else {
            records.insert(record, at: 0)
        }
        try saveRecords(records)
        saveThumbnail(iconPNG, webclipID: webclipID)
        return record
    }

    /// Repairs WebClips created by older builds (≤ 1.2.0) that carried a `URL`
    /// key. That key turns the themed icon into a web bookmark — tapping it opens
    /// Safari instead of the app. We rewrite the Info.plist in place without the
    /// URL (and with the app-launch keys) so the existing icon starts opening the
    /// real app after the next SpringBoard refresh.
    func migrateWebClipPlists(log: (String) -> Void) throws -> [String] {
        let records = try readRecords()
        guard !records.isEmpty else { return [] }
        try Hotd0g.grant(libraryRoot)
        var fixed: [String] = []
        for rec in records {
            let infoPath = "\(webClipsDir)/\(rec.webclipID).webclip/Info.plist"
            guard let data = (try? Hotd0g.readOptional(infoPath)) ?? nil,
                  let dict = (try? PropertyListSerialization.propertyList(
                      from: data, options: [], format: nil)) as? [String: Any]
            else { continue }

            let bundleMatches = (dict["ApplicationBundleIdentifier"] as? String) == rec.bundleID
            let looksLegacy = dict["URL"] != nil
                || dict["ClassicMode"] != nil
                || dict["IconIsScreenShotBased"] != nil
                || (dict["IsAppClip"] as? Bool) != false
                || (dict["ContentMode"] as? String) != "UIWebClipContentModeRecommended"
                || (dict["FullScreen"] as? Bool) != true
                || (dict["IconIsPrecomposed"] as? Bool) != true
            guard looksLegacy || !bundleMatches else { continue }

            let title = (dict["Title"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? rec.title
            let info: [String: Any] = [
                "ApplicationBundleIdentifier": rec.bundleID,
                "IsAppClip": false,
                "FullScreen": true,
                "ContentMode": "UIWebClipContentModeRecommended",
                "Title": title,
                "IconIsPrecomposed": true,
                "RemovalDisallowed": false,
            ]
            guard let encoded = try? PropertyListSerialization.data(
                fromPropertyList: info, format: .binary, options: 0) else { continue }
            try writeRawFile(infoPath, data: encoded)
            fixed.append(rec.bundleID)
            log("migrated \(rec.webclipID).webclip/Info.plist (removed URL key)")
        }
        return fixed
    }

    // MARK: - Restore Single / All

    func restore(_ record: ThemedIconRecord, log: (String) -> Void) throws {
        try Hotd0g.grant(libraryRoot)
        let clipDir = "\(webClipsDir)/\(record.webclipID).webclip"
        var records = try readRecords()
        guard records.contains(where: { $0.id == record.id && $0.webclipID == record.webclipID }) else {
            throw CocoaError(.fileReadNoSuchFile)
        }

        if record.hideOriginal {
            _ = try swapInIconState(from: record.webclipID, to: record.bundleID, appendIfMissing: false, log: log)
            log("restored \(record.bundleID) in IconState.plist")
        } else {
            try removeFromIconState(record.webclipID, log: log)
            log("removed \(record.webclipID) from IconState.plist")
        }

        try removeWebClipDirectory(clipDir)
        log("removed \(record.webclipID).webclip")
        records.removeAll { $0.id == record.id }
        try saveRecords(records)
        removeThumbnail(webclipID: record.webclipID)
    }

    func restoreAll(log: (String) -> Void) throws {
        try Hotd0g.grant(libraryRoot)
        let records = try readRecords()
        // Validate both snapshots before deleting any clips or their recovery records.
        guard let primary = try Hotd0g.readOptional(iconStateBackupURL.path) else {
            throw IconStoreError.noBackup
        }
        let desired = try Hotd0g.readOptional(desiredIconStateBackupURL.path)
        _ = try StoredFile.dictionary(primary, at: iconStateBackupURL)
        if let desired {
            _ = try StoredFile.dictionary(desired, at: desiredIconStateBackupURL)
        }
        try writeRawFile(iconStatePath, data: primary)
        try verifyOnDisk(iconStatePath, expected: primary)
        log("restored original IconState.plist")
        if let desired {
            try writeRawFile(desiredIconStatePath, data: desired)
            try verifyOnDisk(desiredIconStatePath, expected: desired)
            log("restored original DesiredIconState.plist")
        }

        for rec in records {
            try removeWebClipDirectory("\(webClipsDir)/\(rec.webclipID).webclip")
            removeThumbnail(webclipID: rec.webclipID)
        }
        log("removed \(records.count) WebClip(s)")
        try saveRecords([])
        try? Hotd0g.remove(iconStateBackupURL.path)
        try? Hotd0g.remove(desiredIconStateBackupURL.path)
    }

    // MARK: - Manual / automatic backup

    /// Creates the pre-change snapshot. Safe to call repeatedly.
    func ensureBackup(log: (String) -> Void) throws {
        try Hotd0g.grant(libraryRoot)
        try backupIconStateIfNeeded(log)
    }

    private func backupIconStateIfNeeded(_ log: (String) -> Void) throws {
        do {
            try Hotd0g.ensureDirectory(backupsDir.path)
        } catch {
            throw IconStoreError.invalidInput(L("err.backupFailed"))
        }
        let layouts: [(String, Data, [String: Any])]
        do {
            layouts = try self.layouts()
        } catch {
            throw IconStoreError.invalidInput(L("err.backupFailed"))
        }
        for (path, data, _) in layouts {
            let url = path == iconStatePath ? iconStateBackupURL : desiredIconStateBackupURL
            if let saved = try Hotd0g.readOptional(url.path) {
                // Refuse to proceed on a corrupt saved snapshot.
                _ = try StoredFile.dictionary(saved, at: url)
                continue
            }
            try Hotd0g.writeCreating(url.path, data)
            // Verify the snapshot really landed on disk before touching anything.
            guard let check = try Hotd0g.readOptional(url.path), check == data else {
                throw IconStoreError.invalidInput(L("err.backupFailed"))
            }
            log("backed up \(url.lastPathComponent) (\(data.count)B)")
        }
    }

    /// Only the secondary layout may be absent. Decode both before any edits.
    private func layouts() throws -> [(String, Data, [String: Any])] {
        var result: [(String, Data, [String: Any])] = []
        for path in [iconStatePath, desiredIconStatePath] {
            let url = URL(fileURLWithPath: path)
            guard let data = try StoredFile.readIfPresent(url) else {
                if path == iconStatePath {
                    throw CocoaError(.fileReadNoSuchFile)
                }
                continue
            }
            result.append((path, data, try StoredFile.dictionary(data, at: url)))
        }
        return result
    }

    // MARK: - IconState.plist Helpers

    /// Replaces `oldID` with `newID` anywhere in the layout (pages, folders, dock,
    /// any nested dict — including field names we don't know about on newer iOS
    /// builds) and collapses duplicates, so exactly one icon is left behind.
    private func swapInIconState(from oldID: String, to newID: String,
                                 appendIfMissing: Bool, log: (String) -> Void) throws -> Bool {
        var swappedPrimary = false
        for (path, _, layout) in try layouts() {
            var dict = layout
            var replaced = false
            if let updated = replaceValue(dict, from: oldID, to: newID, replaced: &replaced) as? [String: Any] {
                dict = updated
            }
            if replaced {
                dict = dedupeIdentifier(dict, id: newID) as? [String: Any] ?? dict
            } else if appendIfMissing && !containsIdentifier(dict, id: newID) {
                appendIdentifier(newID, into: &dict)
            }
            try writeLayout(dict, to: path)
            if path == iconStatePath { swappedPrimary = replaced }
        }
        return swappedPrimary
    }

    /// SpringBoard re-adds an app's own icon to the last page whenever it thinks
    /// the app has no icon on the Home Screen — most often right after the app is
    /// updated from the App Store, or after SpringBoard rebuilds its layout.
    ///
    /// `apply` patches the layout only once, so instead of trusting it we re-check
    /// on every launch / foreground and put the custom icon back where the original
    /// reappeared. Returns the bundle IDs that had to be fixed.
    func repairIfNeeded(log: (String) -> Void) throws -> [String] {
        let records = try readRecords().filter { $0.hideOriginal }
        guard !records.isEmpty else { return [] }
        try Hotd0g.grant(libraryRoot)

        var fixed: [String] = []
        var updates: [(path: String, dict: [String: Any])] = []

        for (path, _, layout) in try layouts() {
            var dict = layout
            var changed = false

            for rec in records {
                let hasOriginal = containsIdentifier(dict, id: rec.bundleID)
                let hasCustom = containsIdentifier(dict, id: rec.webclipID)

                if hasOriginal {
                    if hasCustom {
                        dict = removeValue(dict, target: rec.bundleID) as? [String: Any] ?? dict
                        log("dropped re-added original \(rec.bundleID)")
                    } else {
                        var replaced = false
                        if let updated = replaceValue(dict, from: rec.bundleID, to: rec.webclipID, replaced: &replaced) as? [String: Any] {
                            dict = updated
                        }
                        log("swapped re-added \(rec.bundleID) → \(rec.webclipID) (replaced=\(replaced))")
                    }
                    changed = true
                    if !fixed.contains(rec.bundleID) { fixed.append(rec.bundleID) }
                }
                // A custom icon the user pulled off the Home Screen on purpose is
                // left alone — we only fix what the system put back.
                if countIdentifier(dict, id: rec.webclipID) > 1 {
                    dict = dedupeIdentifier(dict, id: rec.webclipID) as? [String: Any] ?? dict
                    log("collapsed duplicate icons for \(rec.webclipID)")
                    changed = true
                    if !fixed.contains(rec.bundleID) { fixed.append(rec.bundleID) }
                }
            }

            if changed { updates.append((path: path, dict: dict)) }
        }

        for update in updates {
            try writeLayout(update.dict, to: update.path)
        }
        return fixed
    }

    private func appendToIconStateIfAbsent(_ newID: String, log: (String) -> Void) throws -> Bool {
        for (path, _, layout) in try layouts() {
            var dict = layout
            if containsIdentifier(dict, id: newID) { continue }
            appendIdentifier(newID, into: &dict)
            try writeLayout(dict, to: path)
        }
        return true
    }

    private func removeFromIconState(_ targetID: String, log: (String) -> Void) throws {
        for (path, _, layout) in try layouts() {
            var dict = layout
            dict = removeValue(dict, target: targetID) as? [String: Any] ?? dict
            try writeLayout(dict, to: path)
        }
    }

    private func writeLayout(_ dict: [String: Any], to path: String) throws {
        guard let encoded = try? PropertyListSerialization.data(fromPropertyList: dict, format: .binary, options: 0) else {
            throw IconStoreError.io("could not encode \((path as NSString).lastPathComponent)")
        }
        try writeRawFile(path, data: encoded)
        try verifyOnDisk(path, expected: encoded)
    }

    /// Appends an icon to the last page that actually holds icons.
    private func appendIdentifier(_ id: String, into dict: inout [String: Any]) {
        var pages = (dict["iconLists"] as? [Any]) ?? []
        var index = pages.count - 1
        while index > 0, let page = pages[index] as? [Any], page.isEmpty { index -= 1 }
        if index >= 0, var page = pages[index] as? [Any] {
            page.append(id)
            pages[index] = page
        } else {
            pages.append([id])
        }
        dict["iconLists"] = pages
    }

    // MARK: - Layout tree helpers (format-agnostic: strings, arrays, dicts)

    private func replaceValue(_ value: Any, from oldID: String, to newID: String, replaced: inout Bool) -> Any {
        if let str = value as? String {
            if str == oldID {
                replaced = true
                return newID
            }
            return str
        }
        if let arr = value as? [Any] {
            return arr.map { replaceValue($0, from: oldID, to: newID, replaced: &replaced) }
        }
        if let d = value as? [String: Any] {
            var out: [String: Any] = [:]
            out.reserveCapacity(d.count)
            for (key, sub) in d {
                let newKey = (key == oldID && d[newID] == nil) ? newID : key
                if newKey != key { replaced = true }
                out[newKey] = replaceValue(sub, from: oldID, to: newID, replaced: &replaced)
            }
            return out
        }
        return value
    }

    private func removeValue(_ value: Any, target: String) -> Any {
        if let arr = value as? [Any] {
            return arr.compactMap { item -> Any? in
                if let str = item as? String, str == target { return nil }
                if let d = item as? [String: Any], d["iconLists"] == nil, containsIdentifier(d, id: target) {
                    return nil
                }
                return removeValue(item, target: target)
            }
        }
        if let d = value as? [String: Any] {
            var out: [String: Any] = [:]
            for (key, sub) in d {
                if key == target { continue }
                out[key] = removeValue(sub, target: target)
            }
            return out
        }
        return value
    }

    private func dedupeIdentifier(_ value: Any, id: String) -> Any {
        if let arr = value as? [Any] {
            var seen = false
            var out: [Any] = []
            out.reserveCapacity(arr.count)
            for item in arr {
                if let str = item as? String, str == id {
                    if seen { continue }
                    seen = true
                    out.append(item)
                } else {
                    out.append(dedupeIdentifier(item, id: id))
                }
            }
            return out
        }
        if let d = value as? [String: Any] {
            var out: [String: Any] = [:]
            for (key, sub) in d { out[key] = dedupeIdentifier(sub, id: id) }
            return out
        }
        return value
    }

    private func containsIdentifier(_ value: Any, id: String) -> Bool {
        if let str = value as? String { return str == id }
        if let arr = value as? [Any] { return arr.contains { containsIdentifier($0, id: id) } }
        if let d = value as? [String: Any] {
            if d.keys.contains(id) { return true }
            return d.values.contains { containsIdentifier($0, id: id) }
        }
        return false
    }

    private func countIdentifier(_ value: Any, id: String) -> Int {
        if let str = value as? String { return str == id ? 1 : 0 }
        if let arr = value as? [Any] { return arr.reduce(0) { $0 + countIdentifier($1, id: id) } }
        if let d = value as? [String: Any] { return d.values.reduce(0) { $0 + countIdentifier($1, id: id) } }
        return 0
    }

    // MARK: - Low-level File Helpers

    private func ensureDirectory(_ path: String) throws {
        var isDir: ObjCBool = false
        if fm.fileExists(atPath: path, isDirectory: &isDir), isDir.boolValue { return }
        if mkdir(path, 0o755) != 0, errno != EEXIST {
            throw IconStoreError.io("mkdir \(path): \(String(cString: strerror(errno)))")
        }
    }

    private func writeRawFile(_ path: String, data: Data) throws {
        let fd = open(path, O_CREAT | O_WRONLY | O_TRUNC, 0o644)
        guard fd >= 0 else {
            throw IconStoreError.io("\((path as NSString).lastPathComponent): \(String(cString: strerror(errno)))")
        }
        defer { close(fd) }
        var ok = true
        data.withUnsafeBytes { raw in
            var remaining = raw.count
            var base = raw.baseAddress
            while remaining > 0 {
                let n = Darwin.write(fd, base, remaining)
                if n <= 0 { ok = false; break }
                remaining -= n
                base = base?.advanced(by: n)
            }
        }
        if !ok || fsync(fd) != 0 {
            throw IconStoreError.io("write \((path as NSString).lastPathComponent): \(String(cString: strerror(errno)))")
        }
    }

    /// Reads the file back and compares with what we meant to write.
    private func verifyOnDisk(_ path: String, expected: Data) throws {
        if let actual = fm.contents(atPath: path) {
            if actual == expected { return }
            throw IconStoreError.verifyFailed
        }
        if let actual = (try? Hotd0g.readOptional(path)) ?? nil {
            if actual == expected { return }
            throw IconStoreError.verifyFailed
        }
        throw IconStoreError.verifyFailed
    }

    private func removeWebClipDirectory(_ dir: String) throws {
        guard fm.fileExists(atPath: dir) else {
            // A prior attempt may have removed this clip before saving the records.
            return
        }
        try? Hotd0g.grant(webClipsDir)
        Hotd0g.removeDirectoryRecursive(dir)
        if fm.fileExists(atPath: dir) {
            throw IconStoreError.io("could not remove \((dir as NSString).lastPathComponent)")
        }
    }
}

// MARK: - Observable model used by the UI

final class LineCollector {
    private let lock = NSLock()
    private var lines: [String] = []
    private let tag: String

    init(tag: String) { self.tag = tag }

    func add(_ line: String) {
        lock.lock(); lines.append(line); lock.unlock()
        MundoLog.shared.append("[\(tag)] \(line)")
    }

    var snapshot: [String] {
        lock.lock(); defer { lock.unlock() }
        return lines
    }
}

struct AlertInfo: Identifiable {
    let id = UUID()
    let title: String
    let message: String?
}

@MainActor
final class IconStoreModel: ObservableObject {
    @Published var records: [ThemedIconRecord] = []
    @Published var homeApps: [HomeScreenApp] = []
    @Published var busy = false
    @Published var busyTitle = ""
    @Published var alert: AlertInfo?
    @Published var offerRespring = false
    @Published var scanFailed = false
    @Published var repairedBundleIDs: [String] = []

    var hasLayoutBackup: Bool { IconStore.shared.hasLayoutBackup }
    var backupDate: Date? { IconStore.shared.backupDate }

    init() {
        records = IconStore.shared.loadRecords()
    }

    func refreshApps() async {
        let apps: [HomeScreenApp] = await Task.detached(priority: .userInitiated) { () -> [HomeScreenApp] in
            (try? IconStore.shared.scanHomeScreenApps()) ?? []
        }.value
        homeApps = apps
        scanFailed = apps.isEmpty
        records = IconStore.shared.loadRecords()
        await runRepairIfNeeded()
    }

    /// Self-heal: if iOS put an original app icon back on the Home Screen, swap our
    /// custom icon in again and tell the UI so it can offer a Home Screen refresh.
    func runRepairIfNeeded() async {
        guard !busy else { return }
        let collector = LineCollector(tag: "repair")
        let fixed: [String] = await Task.detached(priority: .userInitiated) { () -> [String] in
            _ = try? IconStore.shared.migrateWebClipPlists(log: { collector.add($0) })
            return (try? IconStore.shared.repairIfNeeded(log: { collector.add($0) })) ?? []
        }.value
        if !fixed.isEmpty {
            repairedBundleIDs = fixed
        }
    }

    func dismissRepairNotice() {
        repairedBundleIDs = []
    }

    func manualBackup() async {
        guard !busy else { return }
        busy = true
        busyTitle = L("home.busy.backup")
        let collector = LineCollector(tag: "backup")
        let failure: Error? = await Task.detached(priority: .userInitiated) { () -> Error? in
            do {
                try IconStore.shared.ensureBackup(log: { collector.add($0) })
                return nil
            } catch {
                return error
            }
        }.value
        busy = false
        if let failure {
            alert = AlertInfo(title: L("error.title"), message: failure.localizedDescription)
        } else {
            alert = AlertInfo(title: L("home.backup.ok"), message: L("home.backup.desc"))
        }
    }

    func apply(bundleID: String, title: String, iconPNG: Data, hideOriginal: Bool) async -> Result<ThemedIconRecord, Error> {
        guard !busy else { return .failure(IconStoreError.invalidInput(L("err.busy"))) }
        busy = true
        busyTitle = L("editor.applying")
        let collector = LineCollector(tag: "icons")
        let result: Result<ThemedIconRecord, Error> = await Task.detached(priority: .userInitiated) { () -> Result<ThemedIconRecord, Error> in
            do {
                let rec = try IconStore.shared.apply(
                    bundleID: bundleID, title: title, iconPNG: iconPNG,
                    hideOriginal: hideOriginal, log: { collector.add($0) }
                )
                return .success(rec)
            } catch {
                return .failure(error)
            }
        }.value
        busy = false
        records = IconStore.shared.loadRecords()
        return result
    }

    func restore(_ record: ThemedIconRecord) async -> Bool {
        guard !busy else { return false }
        busy = true
        busyTitle = L("home.busy.restore")
        let collector = LineCollector(tag: "icons")
        let failure: Error? = await Task.detached(priority: .userInitiated) { () -> Error? in
            do {
                try IconStore.shared.restore(record, log: { collector.add($0) })
                return nil
            } catch {
                return error
            }
        }.value
        busy = false
        records = IconStore.shared.loadRecords()
        if let failure {
            alert = AlertInfo(title: L("error.title"), message: failure.localizedDescription)
            return false
        }
        return true
    }

    func restoreAll() async {
        guard !busy else { return }
        busy = true
        busyTitle = L("home.busy.restore")
        let collector = LineCollector(tag: "icons")
        let failure: Error? = await Task.detached(priority: .userInitiated) { () -> Error? in
            do {
                try IconStore.shared.restoreAll(log: { collector.add($0) })
                return nil
            } catch {
                return error
            }
        }.value
        busy = false
        records = IconStore.shared.loadRecords()
        if let failure {
            alert = AlertInfo(title: L("error.title"), message: failure.localizedDescription)
        } else {
            alert = AlertInfo(title: L("home.restored"), message: nil)
            offerRespring = true
        }
    }
}
