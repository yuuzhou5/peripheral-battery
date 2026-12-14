import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var item: NSStatusItem!
    private var timer: Timer?
    private var updating = false
    private var readings = [Reading(name: "G PRO X Superlight 2", detail: "Consultando…")]
    private var updated: Date?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        render()
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in self?.refresh() }
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(refresh), name: NSWorkspace.didWakeNotification, object: nil)
    }

    private func symbol(_ name: String, description: String? = nil) -> NSImage? {
        let configuration = NSImage.SymbolConfiguration(pointSize: 15, weight: .medium)
        let image = NSImage(systemSymbolName: name, accessibilityDescription: description)?
            .withSymbolConfiguration(configuration)
        image?.isTemplate = true
        return image
    }

    private func render() {
        let title = NSMutableAttributedString(string: "")
        let symbols = ["computermouse", "keyboard"]
        for (index, reading) in readings.enumerated() {
            if index > 0 { title.append(NSAttributedString(string: "   ")) }
            if let image = symbol(symbols[index], description: reading.name) {
                let attachment = NSTextAttachment()
                image.isTemplate = true
                attachment.image = image
                // Fit the native symbol into a 20×16 pt box without stretching it.
                // Keep NSImage's symbol representation for Retina rendering.
                let scale = min(20 / image.size.width, 16 / image.size.height)
                let size = NSSize(width: image.size.width * scale, height: image.size.height * scale)
                let font = item.button!.font!
                attachment.bounds = NSRect(x: 0, y: (font.capHeight - size.height) / 2,
                                           width: size.width, height: size.height)
                title.append(NSAttributedString(attachment: attachment))
            }
            title.append(NSAttributedString(string: " " + reading.compact))
        }
        item.button?.attributedTitle = title
        item.button?.toolTip = readings.map { "\($0.name): \($0.compact)" }.joined(separator: " • ")
        let menu = NSMenu()
        for (index, reading) in readings.enumerated() {
            let row = NSMenuItem(title: "\(reading.name)   \(reading.compact)", action: nil, keyEquivalent: "")
            row.image = symbol(symbols[index])
            menu.addItem(row)
            menu.addItem(NSMenuItem(title: reading.detail, action: nil, keyEquivalent: ""))
            menu.addItem(.separator())
        }
        let status = updated.map { "Atualizado às " + $0.formatted(date: .omitted, time: .shortened) } ?? "Consultando…"
        menu.addItem(NSMenuItem(title: status + " · a cada 60 s", action: nil, keyEquivalent: ""))
        let refreshItem = NSMenuItem(title: updating ? "Atualizando…" : "Atualizar agora", action: #selector(refresh), keyEquivalent: "r")
        refreshItem.target = self
        refreshItem.isEnabled = !updating
        menu.addItem(refreshItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Sair", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        menu.autoenablesItems = false
        for row in menu.items where row.action == nil { row.isEnabled = false }
        item.menu = menu
    }

    @objc private func refresh() {
        guard !updating else { return }
        updating = true
        render()
        DispatchQueue.global(qos: .utility).async {
            // Links are opened, scheduled and closed on the same worker thread.
            let values = readPeripherals()
            DispatchQueue.main.async {
                self.readings = values
                self.updated = Date()
                self.updating = false
                self.render()
            }
        }
    }
}

if CommandLine.arguments.contains("--probe") {
    probe()
    if let keyboard = readBluetoothKeychron() { print(keyboard.name, keyboard.compact, keyboard.detail) }
} else if CommandLine.arguments.contains("--check") {
    for value in readPeripherals() { print("\(value.name): \(value.compact) · \(value.detail)") }
} else if CommandLine.arguments.contains("--self-test") {
    assert(decode([17, 1, 6, 26, 81, 8, 0, 0])?.0 == 81)
    assert(decode([17, 1, 6, 26, 0, 0, 1, 0])?.1 == true)
    assert(decode([17, 1, 6, 26, 255, 8, 0, 0]) == nil)
    assert(decode([17, 1]) == nil)
    let sample = " -Other (id=2) 90%;\n -Keychron K17 Max (id=52171668)\t"
    assert(decodeBluetoothKeychron(sample + "50%;")?.percent == 50)
    assert(decodeBluetoothKeychron(sample + "0%;")?.percent == 0)
    assert(decodeBluetoothKeychron(sample + "100%;")?.percent == 100)
    assert(decodeBluetoothKeychron(sample + "101%;") == nil)
    assert(decodeBluetoothKeychron(sample + "unknown;\n -Other (id=1) 40%;") == nil)
    print("Battery decoder checks passed")
} else {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.run()
}
