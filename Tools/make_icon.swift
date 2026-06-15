import AppKit

// 离屏绘制 app 图标：蓝紫渐变圆角底 + 两个错位窗口（表达“窗口切换”）
func makeIcon(_ px: Int) -> Data {
    let size = CGFloat(px)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px,
                              bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                              isPlanar: false, colorSpaceName: .deviceRGB,
                              bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    let purple = NSColor(srgbRed: 0.49, green: 0.36, blue: 0.99, alpha: 1)

    // 圆角渐变背景
    let inset = size * 0.06
    let bgRect = NSRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
    let bgPath = NSBezierPath(roundedRect: bgRect, xRadius: size * 0.22, yRadius: size * 0.22)
    let grad = NSGradient(colors: [
        NSColor(srgbRed: 0.36, green: 0.55, blue: 0.96, alpha: 1),
        purple
    ])!
    grad.draw(in: bgPath, angle: -90)

    // 后窗口（半透明）
    let backRect = NSRect(x: size * 0.36, y: size * 0.42, width: size * 0.38, height: size * 0.30)
    let backPath = NSBezierPath(roundedRect: backRect, xRadius: size * 0.045, yRadius: size * 0.045)
    NSColor(white: 1, alpha: 0.45).setFill()
    backPath.fill()

    // 前窗口（实心白）
    let frontRect = NSRect(x: size * 0.24, y: size * 0.26, width: size * 0.44, height: size * 0.36)
    let frontPath = NSBezierPath(roundedRect: frontRect, xRadius: size * 0.05, yRadius: size * 0.05)
    NSColor(white: 1, alpha: 0.97).setFill()
    frontPath.fill()

    // 前窗口标题栏（裁切到前窗口圆角内）
    NSGraphicsContext.saveGraphicsState()
    frontPath.addClip()
    let barRect = NSRect(x: frontRect.minX, y: frontRect.maxY - size * 0.075,
                         width: frontRect.width, height: size * 0.075)
    purple.withAlphaComponent(0.9).setFill()
    NSBezierPath(rect: barRect).fill()
    NSGraphicsContext.restoreGraphicsState()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let sizes: [(String, Int)] = [
    ("16x16", 16), ("16x16@2x", 32),
    ("32x32", 32), ("32x32@2x", 64),
    ("128x128", 128), ("128x128@2x", 256),
    ("256x256", 256), ("256x256@2x", 512),
    ("512x512", 512), ("512x512@2x", 1024)
]

let dir = "dtab.iconset"
try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
for (name, px) in sizes {
    try! makeIcon(px).write(to: URL(fileURLWithPath: "\(dir)/icon_\(name).png"))
}
print("图标生成完成：\(dir)")
