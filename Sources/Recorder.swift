import AppKit
import CoreImage
import ScreenCaptureKit

final class Recorder: NSObject, SCStreamOutput, SCStreamDelegate {
  let queue = DispatchQueue(label: "FrameLoop.frames")
  let context = CIContext(options: [.cacheIntermediates: false])
  let folder: URL
  var stream: SCStream?
  var frames = [Frame]()
  var paused = false, ended = false
  var last: Double?
  var interval = 100
  var failure: ((String) -> Void)?
  init(_ folder: URL) { self.folder = folder }
  func start(_ id: CGDirectDisplayID, _ rect: CGRect, _ fps: Int, _ cursor: Bool, _ maxWidth: Int)
    async throws
  {
    let content = try await SCShareableContent.excludingDesktopWindows(
      false, onScreenWindowsOnly: true)
    guard let display = content.displays.first(where: { $0.displayID == id }) else {
      throw Problem("显示器已断开")
    }
    let mine = content.applications.filter { $0.processID == getpid() }
    guard !mine.isEmpty else { throw Problem("无法排除录屏控制窗口，请重试") }
    let filter = SCContentFilter(
      display: display, excludingApplications: mine, exceptingWindows: [])
    let cfg = SCStreamConfiguration()
    cfg.sourceRect = rect
    let ratio = min(CGFloat(filter.pointPixelScale), CGFloat(maxWidth) / rect.width)
    cfg.width = max(2, Int(rect.width * ratio) / 2 * 2)
    cfg.height = max(2, Int(rect.height * ratio) / 2 * 2)
    cfg.showsCursor = cursor
    cfg.minimumFrameInterval = CMTime(value: 1, timescale: Int32(fps))
    cfg.pixelFormat = kCVPixelFormatType_32BGRA
    cfg.queueDepth = 4
    interval = 1000 / fps
    let s = SCStream(filter: filter, configuration: cfg, delegate: self)
    stream = s
    try s.addStreamOutput(self, type: .screen, sampleHandlerQueue: queue)
    try await s.startCapture()
  }
  func fail(_ msg: String) {
    guard !ended else { return }
    ended = true
    DispatchQueue.main.async { self.failure?(msg) }
  }
  func stream(_ stream: SCStream, didStopWithError error: Error) {
    queue.async { self.fail(error.localizedDescription) }
  }
  func stamp(_ now: Double) {
    if let t = last, !frames.isEmpty {
      frames[frames.count - 1].ms = max(20, Int(((now - t) * 1000).rounded()))
    }
    last = nil
  }
  func pause(_ p: Bool) {
    let t = CACurrentMediaTime()
    queue.async {
      if p { self.stamp(t) }
      self.paused = p
    }
  }
  func stream(
    _ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer,
    of type: SCStreamOutputType
  ) {
    guard !paused, !ended, sampleBuffer.isValid,
      let a = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: false)
        as? [[SCStreamFrameInfo: Any]],
      a.first?[.status] as? Int == SCFrameStatus.complete.rawValue,
      let buffer = sampleBuffer.imageBuffer
    else { return }
    append(buffer, at: CACurrentMediaTime())
  }
  func append(_ buffer: CVPixelBuffer, at now: Double) {
    guard !paused, !ended else { return }
    autoreleasepool {
      do {
        let file = folder.appendingPathComponent(UUID().uuidString + ".jpg")
        try context.writeJPEGRepresentation(
          of: CIImage(cvPixelBuffer: buffer), to: file,
          colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
          options: [.init(rawValue: kCGImageDestinationLossyCompressionQuality as String): 0.95])
        stamp(now)
        frames.append(Frame(file: file, ms: interval))
        last = now
        if frames.count % 30 == 0,
          let free = try folder.resourceValues(forKeys: [.volumeAvailableCapacityKey])
            .volumeAvailableCapacity, free < 500_000_000
        {
          fail("磁盘空间不足，已停止录制")
        }
      } catch { fail(error.localizedDescription) }
    }
  }
  func stop() async -> [Frame] {
    let t = CACurrentMediaTime()
    queue.sync {
      ended = true
      stamp(t)
    }
    try? await stream?.stopCapture()
    stream = nil
    return queue.sync { frames }
  }
}

final class Selection: NSView {
  var originPoint = CGPoint.zero, box = CGRect.zero
  var done: ((CGRect?) -> Void)?
  override var acceptsFirstResponder: Bool { true }
  override func resetCursorRects() { addCursorRect(bounds, cursor: .crosshair) }
  override func keyDown(with event: NSEvent) { if event.keyCode == 53 { done?(nil) } }
  override func mouseDown(with event: NSEvent) { originPoint = event.locationInWindow }
  override func mouseDragged(with event: NSEvent) {
    let p = event.locationInWindow
    box = CGRect(
      x: originPoint.x, y: originPoint.y, width: p.x - originPoint.x, height: p.y - originPoint.y
    ).standardized.integral.intersection(bounds)
    needsDisplay = true
  }
  override func mouseUp(with event: NSEvent) {
    mouseDragged(with: event)
    if box.width >= 16 && box.height >= 16 {
      done?(CGRect(x: box.minX, y: bounds.height - box.maxY, width: box.width, height: box.height))
    }
  }
  override func draw(_ dirtyRect: NSRect) {
    NSColor.black.withAlphaComponent(0.4).setFill()
    bounds.fill()
    let label: String
    if box.isEmpty {
      label = "拖动选择录制区域   ·   Esc 取消"
    } else {
      NSColor.clear.setFill()
      box.fill(using: .copy)
      NSColor.systemMint.setStroke()
      let path = NSBezierPath(rect: box)
      path.lineWidth = 3
      path.stroke()
      label = "\(Int(box.width)) × \(Int(box.height)) pt"
    }
    let attr: [NSAttributedString.Key: Any] = [
      .foregroundColor: NSColor.white, .backgroundColor: NSColor.black.withAlphaComponent(0.75),
      .font: NSFont.systemFont(ofSize: 18, weight: .medium),
    ]
    let text = "  " + label + "  "
    text.draw(
      at: CGPoint(
        x: (bounds.width - text.size(withAttributes: attr).width) / 2, y: bounds.height - 80),
      withAttributes: attr)
  }
}
final class Overlay: NSWindow { override var canBecomeKey: Bool { true } }

// ScreenCaptureKit source rectangles start at the display's top left.
// AppKit uses global coordinates starting at the main display's bottom left.
func recordingRect(_ source: CGRect, on display: CGRect) -> CGRect {
  CGRect(
    x: display.minX + source.minX, y: display.maxY - source.maxY, width: source.width,
    height: source.height)
}

final class RecordingBorder: NSPanel {
  private let ring = CALayer()
  func indicate(paused: Bool) {
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    ring.borderColor = (paused ? NSColor.systemOrange : NSColor.systemRed).cgColor
    CATransaction.commit()
  }
  init(area: CGRect, display: CGRect) {
    let outer = area.insetBy(dx: -4, dy: -4).intersection(display)
    super.init(
      contentRect: outer, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
      defer: false)
    isReleasedWhenClosed = false
    isOpaque = false
    backgroundColor = .clear
    hasShadow = false
    ignoresMouseEvents = true
    hidesOnDeactivate = false
    isExcludedFromWindowsMenu = true
    collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .stationary]
    level = .statusBar
    setFrame(outer, display: false)
    let view = NSView(frame: CGRect(origin: .zero, size: outer.size))
    view.wantsLayer = true
    view.layer?.borderColor = NSColor.black.withAlphaComponent(0.65).cgColor
    view.layer?.borderWidth = 1
    ring.frame = view.bounds.insetBy(dx: 1, dy: 1)
    ring.borderWidth = 3
    view.layer?.addSublayer(ring)
    contentView = view
    indicate(paused: false)
  }
}

func controlsOrigin(area: CGRect, visible: CGRect, size: CGSize) -> CGPoint {
  let safe = visible.insetBy(dx: 10, dy: 10)
  let x = min(max(area.midX - size.width / 2, safe.minX), safe.maxX - size.width)
  let y = min(max(area.midY - size.height / 2, safe.minY), safe.maxY - size.height)
  let candidates = [
    CGPoint(x: x, y: area.maxY + 12), CGPoint(x: x, y: area.minY - size.height - 12),
    CGPoint(x: area.maxX + 12, y: y), CGPoint(x: area.minX - size.width - 12, y: y),
  ]
  return candidates.first { safe.contains(CGRect(origin: $0, size: size)) }
    ?? CGPoint(x: x, y: safe.maxY - size.height)
}
