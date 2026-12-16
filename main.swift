import AppKit
import ServiceManagement

final class Controller: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var status: NSStatusItem!
    private let menu = NSMenu()
    private var panels: [UInt32: DockPanel] = [:]
    private var contents = Contents.read()
    private var host: UInt32?
    private var paused = false
    private var frames: [UInt32: CGRect] = [:]
    private var ticks = 0

    func applicationDidFinishLaunching(_ notification: Notification) {
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        status.button?.image = NSImage(systemSymbolName: "display.2", accessibilityDescription: "TwinDock")
        status.button?.toolTip = "TwinDock"
        menu.delegate = self
        status.menu = menu
        NotificationCenter.default.addObserver(self, selector: #selector(refresh), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification,
                     NSWorkspace.didWakeNotification, NSWorkspace.screensDidWakeNotification,
                     NSWorkspace.activeSpaceDidChangeNotification] {
            NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(refresh), name: name, object: nil)
        }
        let timer = Timer(timeInterval: 0.5, target: self, selector: #selector(poll), userInfo: nil, repeats: true)
        timer.tolerance = 0.1
        RunLoop.main.add(timer, forMode: .common)
        sync(force: true)
    }

    @objc private func poll() {
        ticks += 1
        if ticks >= 6 { refresh() } else { sync(force: false) }
        let pointer = NSEvent.mouseLocation
        for panel in panels.values {
            let hovering = panel.frame.insetBy(dx: -3, dy: -6).contains(pointer)
            if hovering && NSEvent.modifierFlags.contains(.shift) && panel.isVisible {
                Caption.shared.hide()
                panel.orderOut(nil)
            } else if !hovering && !panel.isVisible {
                panel.orderFrontRegardless()
            }
        }
    }

    @objc private func refresh() {
        ticks = 0
        let latest = Contents.read()
        let changed = latest != contents
        contents = latest
        sync(force: changed)
    }

    private func sync(force: Bool) {
        let displays = Display.current
        guard !displays.isEmpty else { return }
        host = Display.host(displays, edge: contents.edge, previous: host)
        let targets = displays.filter { !paused && $0.id != host }
        let next = Dictionary(uniqueKeysWithValues: targets.map { ($0.id, $0.frame) })
        guard force || frames != next else { return }
        Caption.shared.hide()
        for id in Array(panels.keys) where next[id] == nil {
            panels.removeValue(forKey: id)?.orderOut(nil)
        }
        for display in targets {
            let panel = panels[display.id] ?? DockPanel()
            panel.render(contents, on: display)
            panels[display.id] = panel
        }
        frames = next
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        func item(_ text: String, _ action: Selector?, key: String = "") -> NSMenuItem {
            let button = menu.addItem(withTitle: text, action: action, keyEquivalent: key)
            button.target = self
            return button
        }
        let count = panels.count
        let info = paused ? "Paused" : count == 0 ? "Waiting for a second display" : count == 1 ? "1 extra Dock" : "\(count) extra Docks"
        _ = item("TwinDock · " + info, nil)
        if count > 0 { _ = item("Hold Shift over a Dock to see behind it", nil) }
        menu.addItem(.separator())
        _ = item(paused ? "Show Extra Docks" : "Hide Extra Docks", #selector(toggle))
        _ = item("Refresh from Apple Dock", #selector(reload))
        let service = SMAppService.mainApp
        let login = item(service.status == .requiresApproval ? "Approve Open at Login…" : "Open at Login", #selector(toggleLogin))
        login.state = service.status == .enabled ? .on : .off
        menu.addItem(.separator())
        _ = item("Quit TwinDock", #selector(stop), key: "q")
    }

    @objc private func toggle() {
        paused.toggle()
        sync(force: true)
    }

    @objc private func reload() {
        contents = Contents.read()
        sync(force: true)
    }

    @objc private func toggleLogin() {
        let service = SMAppService.mainApp
        do {
            switch service.status {
            case .enabled: try service.unregister()
            case .requiresApproval: SMAppService.openSystemSettingsLoginItems()
            default:
                try service.register()
                if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
            }
        } catch { NSApp.presentError(error) }
    }

    @objc private func stop() { NSApp.terminate(nil) }
}

let application = NSApplication.shared
application.setActivationPolicy(.accessory)
let controller = Controller()
application.delegate = controller
application.run()
