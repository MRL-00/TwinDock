import AppKit

struct Tile: Equatable {
    enum Kind: Equatable { case app, item, trash }
    let kind: Kind
    let url: URL
    let title: String
    var bundleID: String?
    var running = false

    var process: NSRunningApplication? {
        guard let bundleID else { return nil }
        return NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
            .first { !$0.isTerminated && $0.activationPolicy == .regular }
    }

    func icon() -> NSImage {
        if kind == .trash, let image = NSImage(contentsOfFile: "/System/Library/CoreServices/CoreTypes.bundle/Contents/Resources/TrashIcon.icns") ?? NSImage(named: NSImage.trashEmptyName) { return image }
        return NSWorkspace.shared.icon(forFile: url.path)
    }

    func open() {
        if kind == .app {
            let config = NSWorkspace.OpenConfiguration()
            config.activates = true
            NSWorkspace.shared.openApplication(at: url, configuration: config) { _, error in
                if let error {
                    DispatchQueue.main.async { NSApp.presentError(error) }
                }
            }
        } else if !NSWorkspace.shared.open(url) {
            NSSound.beep()
        }
    }

    func reveal() {
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }
}

struct Contents: Equatable {
    var apps: [Tile]
    var items: [Tile]
    let size: CGFloat
    let indicators: Bool
    let edge: String

    static func read() -> Contents {
        let ws = NSWorkspace.shared
        let prefs = UserDefaults.standard.persistentDomain(forName: "com.apple.dock") ?? [:]
        let running = ws.runningApplications.filter { $0.activationPolicy == .regular && !$0.isTerminated }
        let ids = Set(running.compactMap(\.bundleIdentifier))
        var apps = [Tile]()
        var items = [Tile]()
        var seen = Set<String>()

        func append(_ url: URL, _ id: String?, _ title: String?) {
            guard seen.insert(id ?? url.path).inserted else { return }
            let name = title ?? url.deletingPathExtension().lastPathComponent
            apps.append(Tile(kind: .app, url: url, title: name, bundleID: id, running: id.map(ids.contains) ?? true))
        }

        func pins(_ key: String) -> [[String: Any]] {
            let entries = prefs[key] as? [[String: Any]] ?? []
            return entries.compactMap { $0["tile-data"] as? [String: Any] }
        }

        func location(_ pin: [String: Any]) -> URL? {
            guard let data = pin["file-data"] as? [String: Any],
                  let value = data["_CFURLString"] as? String,
                  let url = URL(string: value), url.isFileURL else { return nil }
            return url
        }

        let finder = "com.apple.finder"
        if let url = ws.urlForApplication(withBundleIdentifier: finder) {
            append(url, finder, "Finder")
        }
        for pin in pins("persistent-apps") {
            let id = pin["bundle-identifier"] as? String
            var url = location(pin)
            if let id, url.map({ !FileManager.default.fileExists(atPath: $0.path) }) ?? true {
                url = ws.urlForApplication(withBundleIdentifier: id) ?? url
            }
            guard let url else { continue }
            append(url, id ?? Bundle(url: url)?.bundleIdentifier, pin["file-label"] as? String)
        }
        for app in running {
            if let url = app.bundleURL { append(url, app.bundleIdentifier, app.localizedName) }
        }
        for pin in pins("persistent-others") {
            guard let url = location(pin) else { continue }
            items.append(Tile(kind: .item, url: url, title: pin["file-label"] as? String ?? url.lastPathComponent))
        }
        let trash = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".Trash", isDirectory: true)
        items.append(Tile(kind: .trash, url: trash, title: "Trash"))
        return Contents(apps: apps, items: items,
                        size: CGFloat(prefs["tilesize"] as? Double ?? 48),
                        indicators: prefs["show-process-indicators"] as? Bool ?? true,
                        edge: prefs["orientation"] as? String ?? "bottom")
    }
}

struct Display {
    let id: UInt32
    let frame: CGRect
    let visible: CGRect

    static var current: [Display] {
        NSScreen.screens.compactMap { screen in
            guard let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else { return nil }
            return Display(id: id.uint32Value, frame: screen.frame, visible: screen.visibleFrame)
        }
    }

    func inset(_ edge: String) -> CGFloat {
        switch edge {
        case "left": return visible.minX - frame.minX
        case "right": return frame.maxX - visible.maxX
        default: return visible.minY - frame.minY
        }
    }

    static func host(_ displays: [Display], edge: String, previous: UInt32?) -> UInt32? {
        if let dock = displays.max(by: { $0.inset(edge) < $1.inset(edge) }), dock.inset(edge) > 8 {
            return dock.id
        }
        return displays.first { $0.id == previous }?.id ?? displays.first?.id
    }
}

struct Layout {
    let size: CGFloat
    let step: CGFloat
    let divider: CGFloat
    let rect: CGRect

    init(display: CGRect, apps: Int, items: Int, preferred: CGFloat) {
        let count = CGFloat(apps + items)
        step = min(max(18, preferred + 2), floor((display.width - 48) / count))
        size = max(1, step - 2)
        let width = step * count + 24
        divider = 12 + CGFloat(apps) * step
        rect = CGRect(x: floor(display.midX - width / 2), y: display.minY + 5, width: width, height: size + 14)
    }
}
