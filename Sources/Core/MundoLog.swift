// SPDX-License-Identifier: GPL-3.0-only
//
//  MundoLog.swift
//  MUNDO+
//
//  Lightweight in-memory + on-disk log (kept for support / debugging).
//

import Foundation
import Combine

final class MundoLog: ObservableObject {
    static let shared = MundoLog()

    @Published private(set) var lines: [String] = []

    private let maxLines = 400
    private let queue = DispatchQueue(label: "com.hassany.mundo.log")

    private var fileURL: URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("mundo.log")
    }

    private init() {
        if let text = try? String(contentsOf: fileURL, encoding: .utf8) {
            lines = text.split(separator: "\n").map(String.init).suffix(maxLines).map { $0 }
        }
    }

    func append(_ line: String) {
        let stamp = Self.formatter.string(from: Date())
        let entry = "[\(stamp)] \(line)"
        DispatchQueue.main.async {
            self.lines.append(entry)
            if self.lines.count > self.maxLines {
                self.lines.removeFirst(self.lines.count - self.maxLines)
            }
        }
        queue.async {
            let text = self.lines.suffix(120).joined(separator: "\n")
            try? text.write(to: self.fileURL, atomically: true, encoding: .utf8)
        }
    }

    func clear() {
        DispatchQueue.main.async { self.lines.removeAll() }
        queue.async { try? FileManager.default.removeItem(at: self.fileURL) }
    }

    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f
    }()
}
