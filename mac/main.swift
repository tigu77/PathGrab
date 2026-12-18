import Cocoa

final class Controller: NSObject, NSApplicationDelegate {
    let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let panel = NSPanel(contentRect: NSRect(x: 0,y: 0,width: 260,height: 60),
                        styleMask: [.borderless,.nonactivatingPanel], backing: .buffered, defer: false)
    let grab = GrabView()
    var polling: Timer?
    var trusted: Bool?
    let permission = NSMenuItem(title: "손쉬운 사용 권한 설정…", action: #selector(settings), keyEquivalent: "")
    var busy = false
    var last: NSPoint?
    var lastCheck = Date.distantPast
    func applicationDidFinishLaunching(_ notification: Notification) {
        if let button = status.button, let image = NSImage(named: "MenuTemplate") {
            image.isTemplate = true
            image.size = NSSize(width: 20, height: 20)
            button.image = image
            button.imagePosition = .imageLeading
            button.setAccessibilityLabel("PathGrab")
        }
        let menu = NSMenu()
        for setting in Setting.allCases {
            let parent = menu.addItem(withTitle: "", action: nil, keyEquivalent: "")
            let options = NSMenu(title: setting.title)
            parent.submenu = options
            for (index, title) in setting.choices.enumerated() {
                let item = options.addItem(withTitle: title, action: #selector(choose(_:)), keyEquivalent: "")
                item.target = self
                item.representedObject = setting
                item.tag = index
            }
            refresh(parent, setting)
        }
        menu.addItem(.separator())
        permission.target = self
        menu.addItem(permission)
        menu.addItem(withTitle: "PathGrab 종료", action: #selector(quit), keyEquivalent: "q").target = self
        status.menu = menu
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary]
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.contentView = grab
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
        checkAccess()
        // Flags monitors can miss the initial press after a permission change.
        // Only inspect modifier state while idle. Never read typed characters.
        let heartbeat = Timer.scheduledTimer(withTimeInterval: 0.18, repeats: true) { [weak self] _ in
            self?.wake()
        }
        heartbeat.tolerance = 0.03
        Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in self?.checkAccess() }
        NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] _ in self?.wake() }
        NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            self?.wake()
            return event
        }
    }
    func checkAccess() {
        let allowed = AXIsProcessTrusted()
        guard allowed != trusted else { return }
        trusted = allowed
        permission.isHidden = allowed
        let name = status.button?.image == nil ? "PathGrab" : ""
        status.button?.title = name + (allowed ? "" : "⚠")
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        status.button?.toolTip = "PathGrab \(version)" + (allowed ? "" : " · 손쉬운 사용 권한이 필요합니다")
        if !allowed { panel.orderOut(nil) }
        if CommandLine.arguments.contains("--check-access") {
            let menuIcon = status.button?.image?.isTemplate == true
            FileHandle.standardOutput.write(Data("Accessibility: \(allowed), menu icon: \(menuIcon)\n".utf8))
        }
    }
    func wake() {
        guard trusted == true, polling == nil, Setting.held else { return }
        polling = Timer.scheduledTimer(withTimeInterval: 0.06, repeats: true) { [weak self] _ in self?.tick() }
        tick()
    }
    @objc func settings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }
    func refresh(_ parent: NSMenuItem, _ setting: Setting) {
        parent.title = "\(setting.title)    \(setting.current)"
        for item in parent.submenu?.items ?? [] {
            item.state = item.tag == setting.selected ? .on : .off
        }
    }
    @objc func choose(_ sender: NSMenuItem) {
        guard let setting = sender.representedObject as? Setting,
              let parent = sender.parent else { return }
        UserDefaults.standard.set(sender.tag, forKey: setting.rawValue)
        refresh(parent, setting)
        panel.orderOut(nil)
        last = nil
    }
    @objc func quit() { NSApp.terminate(nil) }
    func tick() {
        if grab.dragging || grab.origin != nil || grab.copyButton.trackingClick { return }
        let held = Setting.held
        if !held || NSEvent.pressedMouseButtons != 0 {
            if !held {
                polling?.invalidate()
                polling = nil
            }
            panel.orderOut(nil)
            last = nil
            return
        }
        let p = NSEvent.mouseLocation
        if panel.isVisible, panel.frame.contains(p) { return }
        panel.orderOut(nil)
        guard !busy, AXIsProcessTrusted(), let screen = NSScreen.screens.first,
              last != p || Date().timeIntervalSince(lastCheck) > 0.6 else { return }
        last = p
        lastCheck = Date()
        busy = true
        let point = CGPoint(x:p.x,y:screen.frame.maxY-p.y)
        DispatchQueue.global(qos: .userInitiated).async {
            let file = lookup(point)
            DispatchQueue.main.async {
                self.busy = false
                guard let file, self.last == p, NSEvent.mouseLocation == p,
                      Setting.held, NSEvent.pressedMouseButtons == 0 else { return }
                let size = self.grab.configure(file, moving: Setting.operation == .move)
                let area = NSScreen.screens.first { $0.frame.contains(p) }?.frame ?? screen.frame
                let x = max(area.minX, min(p.x-29, area.maxX-size.width))
                let y = max(area.minY, min(p.y-40, area.maxY-size.height))
                self.panel.setFrame(NSRect(origin: NSPoint(x: x, y: y), size: size), display: true)
                self.panel.orderFrontRegardless()
            }
        }
    }
}
let app = NSApplication.shared
let controller = Controller()
app.delegate = controller
app.run()
