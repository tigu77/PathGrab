import Cocoa

let full = "/System/Applications/Calculator.app"
let region = CGRect(x: 0,y: 0,width: 900,height: 64)
func render(_ line: String, white: Bool) -> CGImage {
    let image = NSBitmapImageRep(bitmapDataPlanes: nil,pixelsWide:1800,pixelsHigh:128,bitsPerSample:8,
        samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:image)
    (white ? NSColor.white : NSColor.black).setFill()
    NSRect(x:0,y:0,width:1800,height:128).fill()
    (line as NSString).draw(at: NSPoint(x:42,y:48),withAttributes:[
        .font:NSFont.monospacedSystemFont(ofSize:28,weight:.regular),
        .foregroundColor:white ? NSColor.black : NSColor.white])
    NSGraphicsContext.restoreGraphicsState()
    return image.cgImage!
}
for white in [true,false] {
    let image = render(full, white:white)
    precondition(ScreenText.recognize(image,rect:region,point:.init(x:100,y:32))?.path==full)
    precondition(ScreenText.recognize(image,rect:region,point:.init(x:100,y:2)) == nil)
}
let small = CGRect(x: -800, y: 20, width: 400, height: 200)
let strip = ScreenText.region(point: CGPoint(x: -790, y: 21), visible: small)
precondition(small.contains(strip) && strip.height <= 28)
precondition(ScreenText.region(point: .zero, visible: small).isEmpty)
print("Light, dark, off-target and display bounds passed")

let suite = "org.pathgrab.tests." + UUID().uuidString
let defaults = UserDefaults(suiteName: suite)!
defer { defaults.removePersistentDomain(forName: suite) }
precondition(ScreenText.preference(in: defaults))
defaults.set(false, forKey: ScreenText.key)
precondition(!ScreenText.preference(in: defaults))
defaults.set(true, forKey: ScreenText.key)
precondition(ScreenText.preference(in: defaults))
print("Default on and explicit preferences passed")
