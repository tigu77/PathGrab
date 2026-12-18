import AppKit

func color(_ hex: Int) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16)/255, green: CGFloat((hex >> 8) & 255)/255,
            blue: CGFloat(hex & 255)/255, alpha: 1)
}
func shape(_ points: [(CGFloat,CGFloat)]) -> NSBezierPath {
    let p = NSBezierPath()
    for (i,pt) in points.enumerated() {
        let point = NSPoint(x: pt.0,y: pt.1)
        if i == 0 { p.move(to: point) } else { p.line(to: point) }
    }
    p.close()
    p.lineJoinStyle = .round
    return p
}
func gradient(_ path: NSBezierPath, _ top: Int, _ bottom: Int) {
    NSGradient(starting: color(top), ending: color(bottom))!.draw(in: path,angle: 90)
}
func shadow(_ radius: CGFloat, _ offset: CGFloat) {
    let s = NSShadow()
    s.shadowColor = color(0x051945).withAlphaComponent(0.38)
    s.shadowBlurRadius = radius
    s.shadowOffset = NSSize(width: 0, height: -offset)
    s.set()
}
func drawApp() {
    let base = NSBezierPath(roundedRect: NSRect(x:100,y:100,width:824,height:824),xRadius:184,yRadius:184)
    NSGraphicsContext.saveGraphicsState()
    shadow(22,13)
    color(0x1942BF).setFill()
    base.fill()
    NSGraphicsContext.restoreGraphicsState()
    gradient(base,0x318DFF,0x2534C1)
    let rim = NSBezierPath(roundedRect: NSRect(x:104,y:104,width:816,height:816),xRadius:180,yRadius:180)
    NSColor.white.withAlphaComponent(0.22).setStroke()
    rim.lineWidth = 6
    rim.stroke()
    let folder = NSBezierPath()
    folder.move(to: .init(x:220,y:604))
    folder.line(to: .init(x:220,y:344))
    folder.curve(to: .init(x:284,y:280), controlPoint1:.init(x:220,y:304),controlPoint2:.init(x:244,y:280))
    folder.line(to:.init(x:412,y:280))
    folder.curve(to:.init(x:526,y:348),controlPoint1:.init(x:465,y:280),controlPoint2:.init(x:476,y:348))
    folder.line(to:.init(x:732,y:348))
    folder.curve(to:.init(x:796,y:412),controlPoint1:.init(x:772,y:348),controlPoint2:.init(x:796,y:372))
    folder.line(to:.init(x:796,y:604))
    folder.close()
    NSGraphicsContext.saveGraphicsState()
    shadow(25,18)
    gradient(folder,0xD6F9FF,0x66B6FF)
    let front = NSBezierPath(roundedRect:NSRect(x:212,y:397,width:592,height:322),xRadius:60,yRadius:60)
    gradient(front,0xFFFFFF,0xD6E9FF)
    NSGraphicsContext.restoreGraphicsState()
    let slash = NSBezierPath()
    slash.move(to:.init(x:476,y:474))
    slash.line(to:.init(x:404,y:640))
    slash.lineWidth = 55
    slash.lineCapStyle = .round
    color(0x2358DF).setStroke()
    slash.stroke()
    let arrow = shape([(582,510),(828,642),(719,673),(789,782),(728,821),(660,706),(591,792)])
    arrow.lineWidth = 49
    color(0x12308F).setStroke()
    arrow.stroke()
    gradient(arrow,0xFFEF89,0xFFAC28)
}
func drawMenu() {
    let folder = NSBezierPath(roundedRect:.init(x:1.5,y:5,width:16,height:10), xRadius:1.8,yRadius:1.8)
    folder.move(to:.init(x:1.5,y:8))
    folder.line(to:.init(x:1.5,y:4.5))
    folder.curve(to:.init(x:3.4,y:2.5),controlPoint1:.init(x:1.5,y:3),controlPoint2:.init(x:2,y:2.5))
    folder.line(to:.init(x:7,y:2.5))
    folder.line(to:.init(x:10,y:5))
    folder.move(to:.init(x:8.5,y:7.5))
    folder.line(to:.init(x:6.5,y:12.5))
    folder.lineCapStyle = .round
    folder.lineJoinStyle = .round
    folder.lineWidth = 1.6
    NSColor.black.setStroke()
    folder.stroke()
    let arrow = shape([(11,8),(19.5,12.5),(15.7,13.6),(18,17),(16,18.2),(13.8,14.6),(11.3,17.4)])
    arrow.lineWidth = 2.4
    NSGraphicsContext.current!.cgContext.setBlendMode(.clear)
    arrow.stroke()
    NSGraphicsContext.current!.cgContext.setBlendMode(.normal)
    NSColor.black.setFill()
    arrow.fill()
}
func render(_ size:Int, _ name:String, menu:Bool = false) throws {
    let bmp = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:size,pixelsHigh:size,bitsPerSample:8,
        samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:bmp)
    let ctx = NSGraphicsContext.current!.cgContext
    let scale = CGFloat(size)/(menu ? 20 : 1024)
    ctx.translateBy(x:0,y:CGFloat(size))
    ctx.scaleBy(x:scale,y:-scale)
    if menu { drawMenu() } else { drawApp() }
    NSGraphicsContext.restoreGraphicsState()
    try bmp.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/"+name+".png"))
}
try FileManager.default.createDirectory(atPath: "build/PathGrab.iconset", withIntermediateDirectories: true)
for scale in [1,2] {
    let suffix = scale == 1 ? "" : "@2x"
    for n in [16,32,128,256,512] {
        try render(n*scale,"PathGrab.iconset/icon_\(n)x\(n)"+suffix)
    }
    try render(20*scale,"MenuTemplate"+suffix,menu:true)
}

// Regenerate the checked-in Windows icon with swift tools/Icons.swift --windows.
if CommandLine.arguments.contains("--windows") {
    let sizes = [16, 20, 24, 32, 40, 48, 64, 128, 256]
    var ico = Data([0, 0, 1, 0, UInt8(sizes.count), 0])
    var payload = Data()
    for size in sizes {
        try render(size, "win-icon")
        let png = try Data(contentsOf: URL(fileURLWithPath: "build/win-icon.png"))
        let dimension = UInt8(truncatingIfNeeded: size)
        ico.append(contentsOf: [dimension, dimension, 0, 0, 1, 0, 32, 0])
        for n in [png.count, 6 + 16 * sizes.count + payload.count] {
            withUnsafeBytes(of: UInt32(n).littleEndian) { ico.append(contentsOf: $0) }
        }
        payload.append(png)
    }
    ico.append(payload)
    try ico.write(to: URL(fileURLWithPath: "windows/PathGrab.ico"))
}
