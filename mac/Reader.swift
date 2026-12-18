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

// Some renderers return a canvas at the pointer and separate accessible
// labels under a sibling. Limit traversal to the hit area and a small budget.
private func adjacentText(_ root: AXUIElement, point: CGPoint, canvas: CGRect?, depth: Int,
                          budget: inout Int) -> URL? {
    guard depth > 0, budget > 0 else { return nil }
    var children: CFArray?
    guard AXUIElementCopyAttributeValues(root, "AXChildren" as CFString, 0, 48, &children) == .success,
          let list = children as? [AXUIElement] else {return nil}
    for child in list {
        guard budget > 0 else {break}
        budget -= 1
        guard let frame = labelFrame(child), frame.insetBy(dx: -48, dy: -24).contains(point),
              read(child, "AXSubrole") as? String != "AXSecureTextField" else { continue }
        let role = read(child, "AXRole") as? String
        if role == "AXList", let canvas, abs(frame.width - canvas.width) <= 2,
           abs(frame.height - canvas.height) <= 2, abs(frame.minX - canvas.minX) < 48,
           abs(frame.minY - canvas.minY) < 24,
           let rows = read(child, "AXChildren") as? [AXUIElement], !rows.isEmpty,
           (7...60).contains(frame.height / CGFloat(rows.count)) {
            return Path.gridPath(point: point, canvas: canvas, count: rows.count) { i in
                let group = rows[i]
                guard let bounds = labelFrame(group), abs(bounds.minX - frame.minX) <= 2,
                      read(group, "AXSubrole") as? String != "AXSecureTextField",
                      let labels = read(group, "AXChildren") as? [AXUIElement], labels.count == 1,
                      read(labels[0], "AXRole") as? String == "AXStaticText",
                      let text = read(labels[0], "AXValue") as? String else { return nil }
                return (text, bounds.width)
            }
        }
        guard frame.contains(point) else { continue }
        if role == "AXStaticText", frame.height < 60, let text = read(child,"AXValue") as? String,
           let url = Path.atPoint(text, box: frame, point: point) { return url }
        if role != "AXImage", let url = adjacentText(child, point: point, canvas: canvas, depth: depth-1, budget: &budget) { return url }
    }
    return nil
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
    var surface: CGRect?
    var searchSiblings = false
    var metadata: String?
    var visiblePath = false
    var budget = 72
    for depth in 0..<8 {
        AXUIElementSetMessagingTimeout(element, 0.15)
        if read(element, "AXSubrole") as? String == "AXSecureTextField" { return nil }
        let role = read(element, "AXRole") as? String
        var cursor = range(read(element, "AXRangeForPosition", pos))
        if role == "AXStaticText", cursor?.location == 0,
           Path.labelOffset(0, frame: labelFrame(element), point: point) == nil { cursor = nil }
        if depth == 0 {
            searchSiblings = role == "AXImage" || role == "AXCanvas"
            if let frame = labelFrame(element), frame.contains(point) { surface = frame }
        }
        if depth > 0 && searchSiblings && depth <= 5 && budget > 0,
           let url = adjacentText(element, point: point, canvas: surface, depth: 6, budget: &budget) {return url}
        if let cursor, let (line, offset) = textAtPointer(element, index: cursor.location) {
            if let url = Path.find(line, at: offset) { return url }
            if line.contains("/"), let directory = workingDirectory(element),
               let url = Path.find(line, at: offset, relativeTo: directory) { return url }
            if role == "AXTextArea" { return nil }
        }
        if role == "AXStaticText" || role == "AXLink" || role == "AXCode" {
            for key in ["AXValue", "AXTitle", "AXDescription"] {
                guard let s = read(element, key) as? String else { continue }
                if s.contains("/") { visiblePath = true }
                if let url = Path.label(s, offset: cursor?.location) { return url }
                if let url = commandAt(element, s, point) { return url }
                if cursor == nil, let frame = labelFrame(element), frame.height < 60,
                   let url = Path.atPoint(s, box: frame, point: point) { return url }
            }
        }
        if role == "AXGroup" || role == "AXButton" {
            for key in ["AXTitle", "AXDescription", "AXValue"] {
                if let s = read(element, key) as? String, let url = commandAt(element, s, point) { return url }
            }
        }
        // Visible path text takes priority over any hidden target.
        if depth <= 2, !visiblePath, let frame = labelFrame(element), frame.contains(point) {
            if role == "AXLink", let target = read(element, "AXURL") {
                metadata = (target as? URL)?.absoluteString ?? (target as? String)
            } else if metadata == nil, frame.height <= 80,
                      role == "AXStaticText" || role == "AXGroup" || role == "AXButton" {
                if let help = read(element, "AXHelp") as? String, !help.isEmpty { metadata = help }
            }
        }
        guard let parent = read(element, "AXParent"), CFGetTypeID(parent) == AXUIElementGetTypeID() else { break }
        element = parent as! AXUIElement
    }
    return visiblePath ? nil : metadata.flatMap(Path.localTarget)
}
