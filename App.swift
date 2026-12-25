import AppKit
import SwiftUI
import Carbon.HIToolbox

final class Panel: NSPanel {
    var takesKeys = false
    override var canBecomeKey: Bool { takesKeys }
    init(_ view: some View, takesKeys: Bool) {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        self.takesKeys = takesKeys
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = takesKeys
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        contentView = Host(rootView: AnyView(view))
    }
}
final class Host: NSHostingView<AnyView> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

final class App: NSObject, NSApplicationDelegate {
    let store: Store
    init(file: URL) { store = Store(url: file) }
    var drawer: Panel!
    var tabs: [Panel] = []
    var hotKey: EventHotKeyRef?
    var isOpen = false
    var shortcutStatus: OSStatus = -1

    func applicationDidFinishLaunching(_ n: Notification) {
        NSApp.mainMenu = editMenu()
        drawer = Panel(Drawer(store: store, close: { [weak self] in self?.close() },
                              copied: { [weak self] _ in self?.close() }), takesKeys: true)
        drawer.title = "Later"
        placeTabs()
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification,
                                               object: nil, queue: .main) { [weak self] _ in
            self?.close(); self?.placeTabs()
        }
        registerShortcut()
    }
    /// Opening the app again (Spotlight, Finder) opens the drawer.
    func applicationShouldHandleReopen(_ s: NSApplication, hasVisibleWindows: Bool) -> Bool { open(on: mouseScreen()); return false }

    func placeTabs() {
        tabs.forEach { $0.close() }
        tabs = NSScreen.screens.map { screen in
            let p = Panel(EdgeTab { [weak self] in self?.open(on: screen) }, takesKeys: false)
            let f = screen.visibleFrame
            p.setFrame(NSRect(x: f.maxX - 14, y: f.midY - 30, width: 14, height: 60), display: true)
            if !isOpen { p.orderFrontRegardless() }
            return p
        }
    }
    func mouseScreen() -> NSScreen? {
        NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
    }

    func toggle() {
        if !isOpen { open(on: mouseScreen()) }
        else if drawer.isKeyWindow { close() }
        else { focus() }
    }
    func open(on screen: NSScreen?) {
        guard let f = screen?.visibleFrame else { return }
        if isOpen { focus(); return }
        isOpen = true
        store.reload()
        let h = min(f.height - 24, 560)
        let end = NSRect(x: f.maxX - 312, y: f.midY - h / 2, width: 300, height: h)
        tabs.forEach { $0.orderOut(nil) }
        let still = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        drawer.setFrame(still ? end : end.offsetBy(dx: 12, dy: 0), display: true)
        drawer.alphaValue = still ? 1 : 0
        focus()
        guard !still else { return }
        NSAnimationContext.runAnimationGroup { c in
            c.duration = 0.15
            drawer.animator().setFrame(end, display: true)
            drawer.animator().alphaValue = 1
        }
    }
    func focus() {
        drawer.makeKeyAndOrderFront(nil)
        drawer.orderFrontRegardless()
        if let tv = textView(in: drawer.contentView) { drawer.makeFirstResponder(tv) }
    }
    func textView(in v: NSView?) -> NSTextView? {
        guard let v else { return nil }
        if let t = v as? NSTextView { return t }
        for s in v.subviews { if let t = textView(in: s) { return t } }
        return nil
    }
    func close() {
        guard isOpen else { return }
        isOpen = false
        drawer.orderOut(nil)
        tabs.forEach { $0.orderFrontRegardless() }
    }

    func registerShortcut() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, me in
            Unmanaged<App>.fromOpaque(me!).takeUnretainedValue().toggle()
            return noErr
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), nil)
        let status = RegisterEventHotKey(UInt32(kVK_Space), UInt32(controlKey | optionKey),
                                         EventHotKeyID(signature: 0x4C54_5231, id: 1),
                                         GetApplicationEventTarget(), OptionBits(kEventHotKeyExclusive), &hotKey)
        shortcutStatus = status
        if status != noErr { store.message = "Control+Option+Space is taken by another app" }
    }

    /// Without this menu, Cmd+V, Cmd+A and Cmd+Z do nothing in the text field.
    func editMenu() -> NSMenu {
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        let main = NSMenu()
        main.addItem(NSMenuItem())
        let item = NSMenuItem(); item.submenu = edit; main.addItem(item)
        return main
    }
}

