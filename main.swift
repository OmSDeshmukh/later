import AppKit

let app = NSApplication.shared
let delegate = App(file: FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    .appendingPathComponent("Later/later.txt"))
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
