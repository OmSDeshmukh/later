import SwiftUI
import ServiceManagement

var board = NSPasteboard.general   // the tests swap in a private one

/// Enter adds, Shift+Enter makes a new line. NSTextView keeps input methods and undo working.
struct Editor: NSViewRepresentable {
    @Binding var text: String
    var onEnter: () -> Void
    var onEscape: () -> Void

    func makeCoordinator() -> C { C(self) }
    func makeNSView(context: Context) -> NSScrollView {
        let sv = NSTextView.scrollableTextView()
        sv.drawsBackground = false
        sv.autohidesScrollers = true
        let tv = sv.documentView as! NSTextView
        tv.delegate = context.coordinator
        tv.drawsBackground = false
        tv.isRichText = false
        tv.allowsUndo = true
        tv.font = .systemFont(ofSize: 13)
        tv.textContainerInset = NSSize(width: 4, height: 7)
        tv.isAutomaticQuoteSubstitutionEnabled = false
        tv.isAutomaticDashSubstitutionEnabled = false
        tv.isAutomaticTextReplacementEnabled = false
        tv.setAccessibilityLabel("New text")
        return sv
    }
    func updateNSView(_ sv: NSScrollView, context: Context) {
        context.coordinator.parent = self
        let tv = sv.documentView as! NSTextView
        if tv.string != text { tv.string = text }
    }
    final class C: NSObject, NSTextViewDelegate {
        var parent: Editor
        init(_ p: Editor) { parent = p }
        func textDidChange(_ n: Notification) { parent.text = (n.object as! NSTextView).string }
        func textView(_ tv: NSTextView, doCommandBy sel: Selector) -> Bool {
            if sel == #selector(NSResponder.insertNewline(_:)) {
                if NSApp.currentEvent?.modifierFlags.contains(.shift) == true { return false }
                parent.onEnter(); return true
            }
            if sel == #selector(NSResponder.cancelOperation(_:)) { parent.onEscape(); return true }
            return false
        }
    }
}

struct Row: View {
    let line: Line
    let copied: Bool
    let pick: () -> Void
    let delete: () -> Void
    @State private var hover = false

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            Button(action: pick) {
                Text(line.text)
                    .font(.system(size: 13))
                    .strikethrough(line.used)
                    .foregroundStyle(line.used ? .secondary : .primary)
                    .lineLimit(6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8).padding(.leading, 8)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Click to copy")
            .accessibilityLabel("Copy: \(line.text)")
            Button(action: delete) {
                Image(systemName: "xmark").font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 32).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .opacity(hover ? 1 : 0.35)
            .help("Delete")
            .accessibilityLabel("Delete: \(line.text)")
        }
        .background(RoundedRectangle(cornerRadius: 7)
            .fill(copied ? Color.accentColor.opacity(0.22) : Color.primary.opacity(hover ? 0.07 : 0)))
        .onHover { hover = $0 }
    }
}

struct Drawer: View {
    @ObservedObject var store: Store
    let close: () -> Void
    let copied: (Line) -> Void
    @State private var flash: UUID?
    @State private var atLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Later").font(.system(size: 14, weight: .semibold))
                Spacer()
                Menu {
                    Toggle("Open at login", isOn: Binding(get: { atLogin }, set: setLogin))
                    Button("Show the text file") {
                        NSWorkspace.shared.activateFileViewerSelecting([store.url])
                    }
                    Divider()
                    Button("Quit Later") { NSApp.terminate(nil) }
                } label: { Image(systemName: "ellipsis") }
                .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
                .accessibilityLabel("Options")
                Button(action: close) { Image(systemName: "chevron.right").frame(width: 22, height: 22).contentShape(Rectangle()) }
                    .buttonStyle(.plain).help("Close (Esc)").accessibilityLabel("Close the drawer")
            }
            ZStack(alignment: .topLeading) {
                Editor(text: $store.draft, onEnter: store.addDraft, onEscape: close)
                if store.draft.isEmpty {
                    Text("Type, then press Enter").font(.system(size: 13)).foregroundStyle(.secondary)
                        .padding(.leading, 9).padding(.top, 7).allowsHitTesting(false)
                }
            }
            .frame(height: 64)
            .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.05)))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.primary.opacity(0.15)))

            ScrollView {
                LazyVStack(spacing: 2) {
                    ForEach(store.lines) { l in
                        Row(line: l, copied: flash == l.id, pick: { pick(l) }, delete: { store.delete(l) })
                    }
                }
            }
            HStack {
                Text(store.message.isEmpty ? (store.lines.isEmpty ? "Nothing kept yet" : "Click a line to copy it") : store.message)
                    .font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(2)
                Spacer()
                if store.lines.contains(where: \.used) {
                    Button("Clear used", action: store.clearUsed).controlSize(.small)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.primary.opacity(0.12)))
    }

    private func pick(_ l: Line) {
        board.clearContents()
        guard board.setString(l.text, forType: .string) else { store.message = "Couldn't copy that"; return }
        flash = l.id
        store.markUsed(l)
        // Close so that the next Cmd+V lands in the app you were in, not in this field.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { flash = nil; copied(l) }
    }

    private func setLogin(_ on: Bool) {
        do { if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() } }
        catch { store.message = "Couldn't change that: \(error.localizedDescription)" }
        atLogin = SMAppService.mainApp.status == .enabled
    }
}

struct EdgeTab: View {
    let open: () -> Void
    @State private var hover = false
    var body: some View {
        Button(action: open) {
            Image(systemName: "chevron.left").font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.regularMaterial, in: UnevenRoundedRectangle(topLeadingRadius: 7, bottomLeadingRadius: 7))
                .overlay(UnevenRoundedRectangle(topLeadingRadius: 7, bottomLeadingRadius: 7).stroke(Color.primary.opacity(0.18)))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(hover ? 1 : 0.7)
        .onHover { hover = $0 }
        .help("Open Later (Control+Option+Space)")
        .accessibilityLabel("Open Later")
    }
}
