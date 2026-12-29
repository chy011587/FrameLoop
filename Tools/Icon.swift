import AppKit

@main struct Icon {
  static func main() throws {
    let dir = URL(fileURLWithPath: CommandLine.arguments[1])
    for size in [16, 32, 128, 256, 512] {
      for scale in [1, 2] {
        let n = size * scale
        let ctx = CGContext(
          data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: 0,
          space: CGColorSpaceCreateDeviceRGB(),
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.scaleBy(x: CGFloat(n) / 1024, y: CGFloat(n) / 1024)
        ctx.addPath(
          CGPath(
            roundedRect: CGRect(x: 90, y: 90, width: 844, height: 844), cornerWidth: 192,
            cornerHeight: 192, transform: nil))
        ctx.clip()
        ctx.drawLinearGradient(
          CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [
              CGColor(red: 0.05, green: 0.8, blue: 0.66, alpha: 1),
              CGColor(red: 0.02, green: 0.21, blue: 0.38, alpha: 1),
            ] as CFArray, locations: nil)!, start: CGPoint(x: 120, y: 924),
          end: CGPoint(x: 740, y: 110),
          options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        ctx.setStrokeColor(CGColor(gray: 1, alpha: 1))
        ctx.setLineWidth(52)
        ctx.setLineCap(.round)
        ctx.addArc(
          center: CGPoint(x: 512, y: 512), radius: 260, startAngle: 0.5, endAngle: 5.78,
          clockwise: false)
        ctx.strokePath()
        ctx.setFillColor(CGColor(gray: 1, alpha: 1))
        ctx.addLines(between: [
          CGPoint(x: 444, y: 650), CGPoint(x: 660, y: 512), CGPoint(x: 444, y: 374),
        ])
        ctx.fillPath()
        ctx.fillEllipse(in: CGRect(x: 735, y: 475, width: 74, height: 74))
        try writePNG(
          ctx.makeImage()!,
          dir.appendingPathComponent("icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"))
      }
    }
  }
}
