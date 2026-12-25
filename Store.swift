import Foundation

struct Line: Identifiable, Equatable {
    let id = UUID()
    var text: String
    var used = false
}

/// The list lives in one readable text file:
///   - [ ] still to use
///   - [x] already copied
///         (further lines of the same text are indented by six spaces)
enum TextFile {
    static let indent = "      "

    static func encode(_ lines: [Line]) -> String {
        lines.map { l in
            (l.used ? "- [x] " : "- [ ] ") + l.text.components(separatedBy: "\n").joined(separator: "\n" + indent)
        }.joined(separator: "\n") + (lines.isEmpty ? "" : "\n")
    }

    static func decode(_ s: String) -> [Line] {
        var out: [Line] = []
        var rows = s.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
        if rows.last == "" { rows.removeLast() }
        for row in rows {
            if row.hasPrefix("- [ ] ") { out.append(Line(text: String(row.dropFirst(6)))) }
            else if row.hasPrefix("- [x] ") { out.append(Line(text: String(row.dropFirst(6)), used: true)) }
            else if row.hasPrefix(indent), !out.isEmpty { out[out.count - 1].text += "\n" + row.dropFirst(6) }
            else if !row.trimmingCharacters(in: .whitespaces).isEmpty { out.append(Line(text: row)) }
        }
        return out
    }
}

final class Store: ObservableObject {
    @Published var lines: [Line] = []
    @Published var draft = ""
    @Published var message = ""
    let url: URL
    private var readable = true

    init(url: URL) { self.url = url; reload() }

    func reload() {
        guard FileManager.default.fileExists(atPath: url.path) else { lines = []; readable = true; return }
        do {
            lines = TextFile.decode(try String(contentsOf: url, encoding: .utf8))
            readable = true
        } catch {
            readable = false   // never overwrite a file we could not read
            message = "Can't read the file, so changes won't save"
        }
    }

    private func save() {
        guard readable else { message = "Not saved: can't read the file"; return }
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try TextFile.encode(lines).write(to: url, atomically: true, encoding: .utf8)
        } catch { message = "Not saved: \(error.localizedDescription)" }
    }

    func addDraft() {
        let t = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        lines.insert(Line(text: t), at: 0)
        draft = ""
        message = ""
        save()
    }
    func markUsed(_ l: Line) {
        guard let i = lines.firstIndex(where: { $0.id == l.id }) else { return }
        lines[i].used = true
        save()
    }
    func delete(_ l: Line) { lines.removeAll { $0.id == l.id }; save() }
    func clearUsed() { lines.removeAll { $0.used }; save() }
}
