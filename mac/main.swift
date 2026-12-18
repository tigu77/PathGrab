import Cocoa

final class Controller: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let login = LoginItem()
    func menuWillOpen(_ menu: NSMenu) {
        login.refresh()
        updateOCRItem()
    }
    let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private lazy var grab = GrabView()
    private lazy var panel: NSPanel = {
        let panel = NSPanel(contentRect: NSRect(x: 0,y: 0,width: 260,height: 60),
                        styleMask: [.borderless,.nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary]
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.contentView = grab
        return panel
    }()
    private var activation = Setting.activationFlag
    private var held: Bool { NSEvent.modifierFlags.contains(activation) }
    var polling: Timer?
    var trusted: Bool?
    let permission = NSMenuItem(title: "손쉬운 사용 권한 설정…", action: #selector(settings), keyEquivalent: "")
    let ocrItem = NSMenuItem(title: "화면 문자 인식 (OCR)", action: #selector(toggleOCR), keyEquivalent: "")
    var recognizing = false
    var lastOCR: NSPoint?
    var generation = 0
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
        login.install(in: menu)
        permission.target = self
        menu.addItem(permission)
        if #available(macOS 15.2, *) {
            ocrItem.target = self
            ocrItem.toolTip = "일반 인식 실패 시에만 포인터 주변을 캡처합니다. 이미지는 이 Mac에서만 처리하며 저장하거나 전송하지 않습니다."
            menu.addItem(ocrItem)
            updateOCRItem()
        }
        menu.addItem(withTitle: "PathGrab 종료", action: #selector(quit), keyEquivalent: "q").target = self
        status.menu = menu
        menu.delegate = self
        introducePermissions()
        checkAccess()
        // Flags monitors can miss the initial press after a permission change.
        // Only inspect modifier state while idle. Never read typed characters.
        let heartbeat = Timer.scheduledTimer(withTimeInterval: 0.18, repeats: true) { [weak self] _ in
            self?.wake()
        }
        heartbeat.tolerance = 0.03
        let accessTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] timer in
            guard let self else { return }
            self.checkAccess()
            // Check promptly while onboarding. Active lookups also verify trust.
            if self.trusted == true { timer.fireDate = Date(timeIntervalSinceNow: 12) }
        }
        accessTimer.tolerance = 0.3
        NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] _ in self?.wake() }
        NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            self?.wake()
            return event
        }
    }
    // Explain first, then let macOS show one permission request at a time.
    private func introducePermissions() {
        let defaults = UserDefaults.standard
        let key = "didExplainPermissions"
        let needsAX = !AXIsProcessTrusted()
        let needsScreen = ScreenText.enabled && !CGPreflightScreenCaptureAccess()
        guard !defaults.bool(forKey: key) else { return }
        if !needsAX && !needsScreen {
            defaults.set(true, forKey: key)
            return
        }

        let alert = NSAlert()
        alert.messageText = "PathGrab이 권한을 요청하는 이유"
        var details = ["손쉬운 사용 · 필수\n활성화 키를 누르면 포인터 아래의 글자를 읽어 실제 파일이나 폴더를 찾습니다."]
        if ScreenText.enabled {
            details.append("화면 기록 · 선택\n일반 방식으로 경로를 찾지 못할 때만 포인터 주변의 좁은 영역을 캡처해 글자를 읽습니다(OCR).")
            details.append("이미지는 이 Mac의 메모리에서만 처리합니다. 화면이나 소리를 녹화하거나, 이미지를 저장하거나 전송하지 않습니다.")
        }
        alert.informativeText = details.joined(separator: "\n\n")
        alert.addButton(withTitle: "권한 설정 계속")
        if ScreenText.enabled { alert.addButton(withTitle: "OCR 없이 계속") }
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertSecondButtonReturn {
            defaults.set(false, forKey: ScreenText.key)
            updateOCRItem()
        }
        defaults.set(true, forKey: key)
        if needsAX {
            let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
            _ = AXIsProcessTrustedWithOptions(options)
        }
    }

    private func requestScreenAccessOnce() {
        let defaults = UserDefaults.standard
        let key = "didRequestScreenAccess"
        guard ScreenText.enabled, !defaults.bool(forKey: key) else { return }
        defaults.set(true, forKey: key)
        if !CGPreflightScreenCaptureAccess() { _ = CGRequestScreenCaptureAccess() }
        updateOCRItem()
    }

    func updateOCRItem() {
        ocrItem.state = ScreenText.enabled ? .on : .off
        ocrItem.title = ScreenText.enabled && !CGPreflightScreenCaptureAccess()
            ? "화면 문자 인식 (권한 필요)" : "화면 문자 인식 (OCR)"
    }
    @objc func toggleOCR() {
        generation += 1
        UserDefaults.standard.set(!ScreenText.enabled, forKey: ScreenText.key)
        if ScreenText.enabled && AXIsProcessTrusted() && !CGPreflightScreenCaptureAccess() {
            UserDefaults.standard.set(true, forKey: "didRequestScreenAccess")
            if !CGRequestScreenCaptureAccess() {
                NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!)
            }
        }
        updateOCRItem()
    }
    func checkAccess() {
        let allowed = AXIsProcessTrusted()
        guard allowed != trusted else { return }
        trusted = allowed
        permission.isHidden = allowed
        if allowed, #available(macOS 15.2, *) { requestScreenAccessOnce() }
        let name = status.button?.image == nil ? "PathGrab" : ""
        status.button?.title = name + (allowed ? "" : "⚠")
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        status.button?.toolTip = "PathGrab \(version)" + (allowed ? "" : " · 손쉬운 사용 권한이 필요합니다")
        if !allowed && polling != nil { generation += 1; panel.orderOut(nil) }
        if CommandLine.arguments.contains("--check-access") {
            let screen = ScreenText.enabled && CGPreflightScreenCaptureAccess()
            let menuIcon = status.button?.image?.isTemplate == true
            FileHandle.standardOutput.write(Data("Accessibility: \(allowed), menu icon: \(menuIcon), login: \(login.item.state == .on), OCR: \(ScreenText.enabled), screen: \(screen)\n".utf8))
        }
    }
    func wake() {
        guard polling == nil, held else { return }
        checkAccess()
        guard trusted == true else { return }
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
        activation = Setting.activationFlag
        if polling != nil { panel.orderOut(nil) }
        last = nil
    }
    @objc func quit() { NSApp.terminate(nil) }
    func tick() {
        if grab.dragging || grab.origin != nil || grab.copyButton.trackingClick { return }
        let held = self.held
        if !held || NSEvent.pressedMouseButtons != 0 {
            generation += 1
            lastOCR = nil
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
        if last != p { generation += 1; lastOCR = nil }
        panel.orderOut(nil)
        guard !busy, AXIsProcessTrusted(), let screen = NSScreen.screens.first,
              last != p || Date().timeIntervalSince(lastCheck) > 0.6 else { return }
        last = p
        lastCheck = Date()
        busy = true
        let point = CGPoint(x:p.x,y:screen.frame.maxY-p.y)
        let ticket = generation
        let display = NSScreen.screens.first { $0.frame.contains(p) }?.frame ?? screen.frame
        let visible = CGRect(x:display.minX, y:screen.frame.maxY-display.maxY,
                             width:display.width, height:display.height)
        let valid = {
            self.generation == ticket && self.trusted == true && self.last == p &&
                NSEvent.mouseLocation == p && self.held && NSEvent.pressedMouseButtons == 0
        }
        let finish: (URL?) -> Void = { file in
            guard let file, valid(), !self.panel.isVisible else {return}
            let size = self.grab.configure(file, moving: Setting.operation == .move)
            let x = max(display.minX, min(p.x-29, display.maxX-size.width))
            let y = max(display.minY, min(p.y-40, display.maxY-size.height))
            self.panel.setFrame(NSRect(origin: NSPoint(x:x,y:y),size:size), display:true)
            self.panel.orderFrontRegardless()
        }
        DispatchQueue.global(qos: .userInitiated).async {
            var bounds: CGRect?
            let file = lookup(point, captureArea: &bounds)
            let surface = bounds
            DispatchQueue.main.async {
                self.busy = false
                guard #available(macOS 15.2, *), file == nil, let surface, valid(),
                      ScreenText.enabled, !self.recognizing, self.lastOCR != p, CGPreflightScreenCaptureAccess()
                else { finish(file); return }
                DispatchQueue.main.asyncAfter(deadline: .now()+0.20) {
                    guard valid(), ScreenText.enabled else { finish(nil); return }
                    self.recognizing = true
                    self.lastOCR = p
                    let rect = ScreenText.region(point: point, visible: surface.intersection(visible))
                    ScreenText.capture(rect, point: point, atLeftEdge: rect.minX == floor(surface.minX)) { result in
                        DispatchQueue.main.async {
                            self.recognizing = false
                            finish(result)
                        }
                    }
                }
            }
        }
    }
}
let app = NSApplication.shared
let controller = Controller()
app.delegate = controller
app.run()
