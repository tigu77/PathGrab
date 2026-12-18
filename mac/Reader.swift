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

func lookup(_ point: CGPoint) -> URL? {
    var hit: AXUIElement?
    let system = AXUIElementCreateSystemWide()
    AXUIElementSetMessagingTimeout(system, 0.15)
    AXUIElementCopyElementAtPosition(system, Float(point.x), Float(point.y), &hit)
    var p = point
    guard var element = hit, let pos = AXValueCreate(.cgPoint, &p) else { return nil }
    for _ in 0..<4 {
        AXUIElementSetMessagingTimeout(element, 0.15)
        if read(element, "AXSubrole") as? String == "AXSecureTextField" { return nil }
        if let cursor = range(read(element, "AXRangeForPosition", pos)),
           let line = read(element, "AXLineForIndex", cursor.location as NSNumber),
           let span = read(element, "AXRangeForLine", line),
           let bounds = range(span), bounds.length <= 4096,
           let s = read(element, "AXStringForRange", span) as? String {
            return Path.find(s, at: cursor.location - bounds.location)
        }
        if read(element, "AXRole") as? String == "AXStaticText",
           let s = read(element, "AXValue") as? String,
           let url = Path.find(s, at: 0), s == url.path || s == url.absoluteString { return url }
        guard let parent = read(element, "AXParent"), CFGetTypeID(parent) == AXUIElementGetTypeID() else { break }
        element = parent as! AXUIElement
    }
    return nil
}
