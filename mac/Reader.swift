import Cocoa

private func read(_ element: AXUIElement, _ key: String, _ arg: CFTypeRef? = nil) -> CFTypeRef? {
    var result: CFTypeRef?
    if let arg {
        AXUIElementCopyParameterizedAttributeValue(element, key as CFString, arg, &result)
    } else {
        AXUIElementCopyAttributeValue(element, key as CFString, &result)
    }
    return result
}

private func range(_ value: CFTypeRef?) -> CFRange? {
    guard let value, CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
    var r = CFRange()
    guard AXValueGetValue(value as! AXValue, .cfRange, &r), r.location >= 0 else { return nil }
    return r
}

private func box(_ value: CFTypeRef?) -> CGRect? {
    guard let value, CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
    var rect = CGRect.zero
    return AXValueGetValue(value as! AXValue, .cgRect, &rect) ? rect : nil
}

private func labelFrame(_ element: AXUIElement) -> CGRect? {
    if let rect = box(read(element, "AXFrame")), !rect.isEmpty { return rect }
    var origin = CGPoint.zero
    var size = CGSize.zero
    guard let p = read(element, "AXPosition"), CFGetTypeID(p) == AXValueGetTypeID(),
          let s = read(element, "AXSize"), CFGetTypeID(s) == AXValueGetTypeID(),
          AXValueGetValue(p as! AXValue, .cgPoint, &origin),
          AXValueGetValue(s as! AXValue, .cgSize, &size) else { return nil }
    return CGRect(origin: origin, size: size)
}

private func commandAt(_ element: AXUIElement, _ text: String, _ point: CGPoint) -> URL? {
    guard text.contains("cd ") else { return nil }
    return Path.commandHit(text, point: point, frame: labelFrame(element)) { span in
        var r = CFRange(location: span.location, length: span.length)
        guard let arg = AXValueCreate(.cfRange, &r) else { return nil }
        return box(read(element, "AXBoundsForRange", arg))
    }
}

private func terminalPath(_ element: AXUIElement, index: Int) -> (resolved: Bool, url: URL?) {
    guard let count = read(element, "AXNumberOfCharacters") as? NSNumber,
          index >= 0, index < count.intValue else { return (false,nil) }
    let lower = max(0, index-2048)
    var span = CFRange(location: lower, length: min(count.intValue, index+2048)-lower)
    guard let arg = AXValueCreate(.cfRange, &span),
          let buffer = read(element, "AXStringForRange", arg) as? String else { return (false,nil) }
    var directory: URL?
    if let window = read(element, "AXWindow"), CFGetTypeID(window) == AXUIElementGetTypeID() {
        directory = Path.terminalDirectory(read(window as! AXUIElement, "AXDocument") as? String)
    }
    return (true, Path.terminalLine(buffer, at: index-lower, directory: directory))
}

func lookup(_ point: CGPoint) -> URL? {
    var hit: AXUIElement?
    let system = AXUIElementCreateSystemWide()
    AXUIElementSetMessagingTimeout(system, 0.15)
    AXUIElementCopyElementAtPosition(system, Float(point.x), Float(point.y), &hit)
    var p = point
    guard var element = hit, let pos = AXValueCreate(.cgPoint, &p) else { return nil }
    var pid: pid_t = 0
    AXUIElementGetPid(element, &pid)
    let bundle = NSRunningApplication(processIdentifier: pid)?.bundleIdentifier
    if bundle == "com.google.Chrome" {
        let chrome = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(chrome, 0.15)
        if (read(chrome, "AXManualAccessibility") as? Bool) != true {
            AXUIElementSetAttributeValue(chrome, "AXManualAccessibility" as CFString, kCFBooleanTrue)
        }
    }
    for _ in 0..<6 {
        AXUIElementSetMessagingTimeout(element, 0.15)
        if read(element, "AXSubrole") as? String == "AXSecureTextField" { return nil }
        let cursor = range(read(element, "AXRangeForPosition", pos))
        if bundle == "com.apple.Terminal", let cursor,
           read(element, "AXRole") as? String == "AXTextArea" {
            let result = terminalPath(element, index: cursor.location)
            if result.resolved { return result.url }
        }
        if let cursor,
           let line = read(element, "AXLineForIndex", cursor.location as NSNumber),
           let span = read(element, "AXRangeForLine", line),
           let bounds = range(span), bounds.length <= 4096,
           let s = read(element, "AXStringForRange", span) as? String,
           let url = Path.find(s, at: cursor.location - bounds.location) { return url }
        let role = read(element, "AXRole") as? String
        if role == "AXStaticText" || role == "AXLink" || role == "AXCode" {
            for key in ["AXValue", "AXTitle", "AXDescription"] {
                guard let s = read(element, key) as? String else { continue }
                if let url = Path.label(s, offset: cursor?.location) { return url }
                if let url = commandAt(element, s, point) { return url }
            }
        }
        if role == "AXGroup" || role == "AXButton" {
            for key in ["AXTitle", "AXDescription", "AXValue"] {
                if let s = read(element, key) as? String, let url = commandAt(element, s, point) { return url }
            }
        }
        guard let parent = read(element, "AXParent"), CFGetTypeID(parent) == AXUIElementGetTypeID() else { break }
        element = parent as! AXUIElement
    }
    return nil
}
