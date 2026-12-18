import Cocoa
import ServiceManagement

final class LoginItem: NSObject {
    let item = NSMenuItem(title: "로그인 시 자동 실행", action: nil, keyEquivalent: "")
    private let service = SMAppService.mainApp

    func install(in menu: NSMenu) {
        item.target = self
        item.action = #selector(toggle)
        menu.addItem(item)
        let defaults = UserDefaults.standard
        let key = "didConfigureLogin"
        if !defaults.bool(forKey: key) {
            defaults.set(true, forKey: key)
            let status = service.status
            if status == .notRegistered || status == .notFound { setEnabled(true, automatic: true) }
        }
        refresh()
    }

    func refresh() {
        let status = service.status
        if CommandLine.arguments.contains("--check-access") {
            FileHandle.standardOutput.write(Data("Login service: \(status.rawValue)\n".utf8))
        }
        item.state = status == .enabled ? .on : .off
        item.title = status == .requiresApproval ? "로그인 시 자동 실행 (시스템 설정에서 허용…)" : "로그인 시 자동 실행"
    }

    @objc private func toggle() {
        if service.status == .requiresApproval {
            SMAppService.openSystemSettingsLoginItems()
            return
        }
        setEnabled(service.status != .enabled)
    }

    private func setEnabled(_ enabled: Bool, automatic: Bool = false) {
        do {
            if enabled { try service.register() }
            else { try service.unregister() }
        } catch {
            if automatic {
                if CommandLine.arguments.contains("--check-access") {
                    FileHandle.standardOutput.write(Data("Login error: \(error as NSError)\n".utf8))
                }
                return
            }
            let alert = NSAlert()
            alert.messageText = "로그인 시 자동 실행 설정을 변경할 수 없습니다"
            alert.informativeText = error.localizedDescription
            alert.addButton(withTitle: "확인")
            alert.addButton(withTitle: "로그인 항목 열기")
            if alert.runModal() == .alertSecondButtonReturn {
                SMAppService.openSystemSettingsLoginItems()
            }
        }
        refresh()
    }
}
