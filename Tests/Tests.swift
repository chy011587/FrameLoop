import AppKit

@main struct Tests {
  static func main() throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let file = URL(fileURLWithPath: CommandLine.arguments[1])
    let recorder = Recorder(root)
    var pixel: CVPixelBuffer?
    precondition(CVPixelBufferCreate(nil, 320, 180, kCVPixelFormatType_32BGRA, nil, &pixel) == 0)
    CVPixelBufferLockBaseAddress(pixel!, [])
    memset(CVPixelBufferGetBaseAddress(pixel!)!, 255, CVPixelBufferGetDataSize(pixel!))
    CVPixelBufferUnlockBaseAddress(pixel!, [])
    recorder.queue.sync {
      recorder.append(pixel!, at: 1)
      recorder.append(pixel!, at: 1.15)
      recorder.stamp(1.4)
      recorder.paused = true
      recorder.append(pixel!, at: 2)
      recorder.paused = false
      recorder.append(pixel!, at: 4)
      recorder.stamp(4.2)
    }
    precondition(recorder.frames.map(\.ms) == [150, 250, 200])
    let jpeg = try recorder.frames[0].read()
    precondition(jpeg.width == 320 && jpeg.height == 180)
    print("PASS simulated BGRA buffer, JPEG storage, pause gap, final delay")
    var list = [Frame]()
    for i in 0..<24 {
      let ctx = CGContext(
        data: nil, width: 800, height: 450, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
      ctx.setFillColor(CGColor(red: 0.05, green: 0.1, blue: 0.17, alpha: 1))
      ctx.fill(CGRect(x: 0, y: 0, width: 800, height: 450))
      for n in 0..<17 {
        let h = 42 + 200 * pow((1 + cos(Double(i) * Double.pi / 12 - Double(n) * 0.39)) / 2, 2)
        ctx.setFillColor(
          CGColor(
            red: 0.2, green: 0.9 - CGFloat(n) * 0.017, blue: 0.72 + CGFloat(n) * 0.015, alpha: 1))
        ctx.addPath(
          CGPath(
            roundedRect: CGRect(x: 100 + 36 * Double(n), y: 225 - h / 2, width: 24, height: h),
            cornerWidth: 12, cornerHeight: 12, transform: nil))
        ctx.fillPath()
      }
      let f = root.appendingPathComponent("\(i).png")
      try writePNG(ctx.makeImage()!, f)
      list.append(Frame(file: f, ms: i == 0 ? 120 : 60))
    }
    try exportGIF(list, file, 640, 1, true) { _ in }
    let back = try loadFrames([file], root)
    let first = try back[0].read()
    precondition(first.width == 640 && first.height == 360 && back.map(\.ms) == list.map(\.ms))
    let edited = back.reduced().yoyo()
    precondition(edited.count == 24 && edited.first!.ms == 180 && edited.last!.ms == 180)
    let test = root.appendingPathComponent("test.gif")
    for _ in 0..<2 { try exportGIF(edited, test, 480, 2, false) { _ in } }
    let check = try loadFrames([test], root)
    precondition(check.map(\.ms) == edited.map { $0.ms / 2 })
    print("PASS GIF import, delays, resize, reduce, yoyo, speed, overwrite")
  }
}
