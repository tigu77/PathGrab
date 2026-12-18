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

// Character offsets and ranges are UTF-16. Read across visual rows before
// asking for a single display row, which can be a valid but unrelated folder.
private func textAtPointer(_ element: AXUIElement, index: Int) -> (String, Int)? {
    guard index >= 0, index < Int.max - 4097 else { return nil }
    var limit = (read(element, "AXNumberOfCharacters") as? NSNumber)?.intValue
    if limit == nil, let visible = range(read(element, "AXVisibleCharacterRange")),
       visible.length > 0, visible.location <= index, visible.length < Int.max-visible.location {
        limit = visible.location + visible.length
    }
    if let count = limit, index < count {
        var readRange = false
        for radius in [256, 2049] {
            let lower = max(0, index - radius)
            let upper = min(count, index + radius)
            var span = CFRange(location: lower, length: upper - lower)
            guard let arg = AXValueCreate(.cfRange, &span),
                  let buffer = read(element, "AXStringForRange", arg) as? String,
                  buffer.utf16.count == span.length else { break }
            readRange = true
            if let row = Path.logicalLine(buffer, at: index-lower,
                                          clippedStart: lower > 0, clippedEnd: upper < count) {
                return row
            }
            if lower == 0 && upper == count { break }
        }
        // Never replace a clipped or empty logical line with a partial path.
        if readRange { return nil }
    }
    // Some providers implement only single-line queries.
    guard let line = read(element, "AXLineForIndex", index as NSNumber) as? NSNumber,
          let span = read(element, "AXRangeForLine", line),
          let bounds = range(span), bounds.length > 0, bounds.length <= 4096,
          let text = read(element, "AXStringForRange", span) as? String else { return nil }
    return Path.logicalLine(text, at: index - bounds.location)
}

private func workingDirectory(_ element: AXUIElement) -> URL? {
    if let directory = Path.terminalDirectory(read(element, "AXDocument") as? String) {
        return directory
    }
    guard let window = read(element, "AXWindow"), CFGetTypeID(window) == AXUIElementGetTypeID() else { return nil }
    return Path.terminalDirectory(read(window as! AXUIElement, "AXDocument") as? String)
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
    // Some providers expose the text tree only after an explicit request.
    let provider = AXUIElementCreateApplication(pid)
    AXUIElementSetMessagingTimeout(provider, 0.15)
    var writable = DarwinBoolean(false)
    let flag = "AXManualAccessibility" as CFString
    if AXUIElementIsAttributeSettable(provider, flag, &writable) == .success,
       writable.boolValue, (read(provider, "AXManualAccessibility") as? Bool) != true {
        AXUIElementSetAttributeValue(provider, flag, kCFBooleanTrue)
    }
    for _ in 0..<6 {
        AXUIElementSetMessagingTimeout(element, 0.15)
        if read(element, "AXSubrole") as? String == "AXSecureTextField" { return nil }
        let cursor = range(read(element, "AXRangeForPosition", pos))
        let role = read(element, "AXRole") as? String
        if let cursor, let (line, offset) = textAtPointer(element, index: cursor.location) {
            if let url = Path.find(line, at: offset) { return url }
            if line.contains("/"), let directory = workingDirectory(element),
               let url = Path.find(line, at: offset, relativeTo: directory) { return url }
            if role == "AXTextArea" { return nil }
        }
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
