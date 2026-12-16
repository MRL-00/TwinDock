import AppKit

class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isFloatingPanel = true
        level = .floating
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]
        animationBehavior = .none
        backgroundColor = .clear
        hasShadow = true
        isOpaque = false
        acceptsMouseMovedEvents = true
    }
}

final class Caption: FloatingPanel {
    static let shared = Caption()
    weak var source: TileButton?

    func show(_ button: TileButton) {
        guard let window = button.window, let screen = window.screen else { return }
        let label = NSTextField(labelWithString: button.tile.title)
        label.font = NSFont.systemFont(ofSize: 13, weight: .medium)
        label.lineBreakMode = .byTruncatingTail
        label.alignment = .center
        label.sizeToFit()
        let width = min(290, ceil(label.frame.width) + 22)
        let anchor = window.convertToScreen(button.convert(button.bounds, to: nil))
        let x = max(screen.frame.minX + 4, min(screen.frame.maxX - width - 4, floor(anchor.midX - width / 2)))
        let frame = CGRect(x: x, y: window.frame.maxY + 9, width: width, height: 27)
        let glass = NSGlassEffectView(frame: CGRect(origin: .zero, size: frame.size))
        glass.cornerRadius = 12
        let view = NSView(frame: glass.bounds)
        label.frame = CGRect(x: 9, y: 5, width: width - 18, height: 17)
        view.addSubview(label)
        glass.contentView = view
        ignoresMouseEvents = true
        source = button
        setFrame(frame, display: false)
        contentView = glass
        orderFrontRegardless()
    }

    func hide() {
        source = nil
        orderOut(nil)
    }
}

final class TileButton: NSButton {
    let tile: Tile
    private let dot: Bool
    private let artwork: NSImage

    init(tile: Tile, frame: CGRect, indicators: Bool) {
        self.tile = tile
        dot = indicators && tile.running
        artwork = tile.icon()
        super.init(frame: frame)
        title = ""
        isBordered = false
        setButtonType(.momentaryChange)
        setAccessibilityLabel(tile.title)
        target = self
        action = #selector(launch)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }

    required init?(coder: NSCoder) { nil }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseEntered(with event: NSEvent) { Caption.shared.show(self) }
    override func mouseExited(with event: NSEvent) {
        if Caption.shared.source === self { Caption.shared.hide() }
    }

    override func draw(_ dirtyRect: NSRect) {
        let size = bounds.width - 2
        let frame = CGRect(x: 1, y: 7, width: size, height: size)
        NSGraphicsContext.current?.imageInterpolation = .high
        artwork.draw(in: frame, from: .zero, operation: .sourceOver, fraction: isHighlighted ? 0.55 : 1, respectFlipped: true, hints: nil)
        if dot {
            NSColor.labelColor.withAlphaComponent(0.73).setFill()
            NSBezierPath(ovalIn: CGRect(x: floor(bounds.midX) - 2, y: bounds.height - 8, width: 4, height: 4)).fill()
        }
    }

    @objc private func launch() {
        Caption.shared.hide()
        if NSEvent.modifierFlags.contains(.command), tile.kind != .trash { tile.reveal() }
        else { tile.open() }
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        Caption.shared.hide()
        let menu = NSMenu(title: tile.title)
        func add(_ title: String, _ selector: Selector) {
            menu.addItem(withTitle: title, action: selector, keyEquivalent: "").target = self
        }
        add("Open " + tile.title, #selector(openItem))
        if tile.kind != .trash { add("Show in Finder", #selector(revealItem)) }
        if let app = tile.process {
            menu.addItem(.separator())
            add(app.isHidden ? "Show" : "Hide", #selector(toggleHidden))
            if tile.bundleID != "com.apple.finder" { add("Quit", #selector(quitItem)) }
        }
        return menu
    }

    @objc private func openItem() { tile.open() }
    @objc private func revealItem() { tile.reveal() }
    @objc private func toggleHidden() {
        guard let app = tile.process else { return }
        if app.isHidden { tile.open() } else { app.hide() }
    }
    @objc private func quitItem() { tile.process?.terminate() }
}

final class DockPanel: FloatingPanel {
    func render(_ contents: Contents, on display: Display) {
        let layout = Layout(display: display.frame, apps: contents.apps.count, items: contents.items.count, preferred: contents.size)
        let glass = NSGlassEffectView(frame: CGRect(origin: .zero, size: layout.rect.size))
        glass.cornerRadius = min(23, round(layout.rect.height * 0.32))
        let row = NSView(frame: glass.bounds)
        let separator = NSBox(frame: NSRect(x: layout.divider - 2, y: 7, width: 5, height: layout.size))
        separator.boxType = .separator
        row.addSubview(separator)
        for (index, tile) in (contents.apps + contents.items).enumerated() {
            let x = 3 + CGFloat(index) * layout.step + (index < contents.apps.count ? 0 : 18)
            let rect = CGRect(x: x, y: 0, width: layout.step, height: layout.rect.height)
            row.addSubview(TileButton(tile: tile, frame: rect, indicators: contents.indicators))
        }
        glass.contentView = row
        setFrame(layout.rect, display: false)
        contentView = glass
        orderFrontRegardless()
    }
}
