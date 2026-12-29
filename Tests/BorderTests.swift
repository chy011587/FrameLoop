import AppKit

@main struct BorderTests {
  @MainActor static func main() {
    _ = NSApplication.shared
    let external = CGRect(x: -1920, y: 200, width: 1920, height: 1080)
    precondition(
      recordingRect(CGRect(x: 50, y: 100, width: 600, height: 300), on: external)
        == CGRect(x: -1870, y: 880, width: 600, height: 300))
    let screen = NSScreen.main!.frame
    let center = CGRect(x: screen.midX - 200, y: screen.midY - 120, width: 400, height: 240)
      .integral
    let size = CGSize(width: 300, height: 54)
    for area in [
      center, screen, CGRect(x: screen.minX, y: screen.maxY - 240, width: 400, height: 240),
    ] {
      let b = RecordingBorder(area: area, display: screen)
      b.orderFrontRegardless()
      CATransaction.flush()
      precondition(b.isVisible && b.ignoresMouseEvents && !b.isOpaque && !b.hidesOnDeactivate)
      precondition(b.frame == area.insetBy(dx: -4, dy: -4).intersection(screen))
      let line = b.contentView!.layer!.sublayers!.first!
      precondition(line.borderWidth == 3 && line.borderColor == NSColor.systemRed.cgColor)
      b.indicate(paused: true)
      precondition(line.borderColor == NSColor.systemOrange.cgColor)
      b.indicate(paused: false)
      precondition(line.borderColor == NSColor.systemRed.cgColor)
      let panel = CGRect(
        origin: controlsOrigin(area: area, visible: screen, size: size), size: size)
      precondition(screen.contains(panel) && (area == screen || !panel.intersects(area)))
      b.orderOut(nil)
      precondition(!b.isVisible)
    }
    print(
      "PASS native border, display edges, full screen, external coordinates, click-through, pause/resume, dismissal, controls"
    )
  }
}
