import ScreenCaptureKit
import SwiftUI

@MainActor final class Studio: NSObject, ObservableObject, NSApplicationDelegate, NSWindowDelegate {
  @Published var frames = [Frame]()
  @Published var history = [[Frame]]()
  @Published var index = 0
  @Published var fps = 10
  @Published var width = 1280
  @Published var cap = 1440
  @Published var cursor = true
  @Published var loop = true
  @Published var playing = false
  @Published var paused = false
  @Published var speed = 1.0
  @Published var elapsed = 0
  @Published var busy = ""
  @Published var message = ""
  @Published var delay = "100"
  @Published var saved: URL?
  var main: NSWindow!, panel: NSPanel?, overlays = [NSWindow]()
  var border: RecordingBorder?
  func togglePause() {
    paused.toggle()
    recorder?.pause(paused)
    border?.indicate(paused: paused)
  }
  var recorder: Recorder?, timer: Timer?, clock: Timer?
  var project: URL?
  var dirty = false
  func applicationDidFinishLaunching(_ notification: Notification) {
    let menu = NSMenu()
    let item = NSMenuItem()
    menu.addItem(item)
    let app = NSMenu()
    item.submenu = app
    app.addItem(
      withTitle: "退出 FrameLoop", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    let edit = NSMenuItem()
    menu.addItem(edit)
    let sub = NSMenu(title: "编辑")
    edit.submenu = sub
    for (title, key, action) in [
      ("剪切", "x", "cut:"), ("复制", "c", "copy:"), ("粘贴", "v", "paste:"), ("全选", "a", "selectAll:"),
    ] {
      sub.addItem(withTitle: title, action: NSSelectorFromString(action), keyEquivalent: key)
    }
    NSApp.mainMenu = menu
    main = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 1030, height: 700),
      styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false
    )
    main.title = "FrameLoop"
    main.isReleasedWhenClosed = false
    main.delegate = self
    main.contentView = NSHostingView(rootView: StudioView(s: self))
    main.center()
    show()
    if let path = ProcessInfo.processInfo.environment["FRAMELOOP_FIXTURE"] {
      load([URL(fileURLWithPath: path)])
    }
  }
  func show() {
    main.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true)
  }
  func confirm() -> Bool {
    guard dirty else { return true }
    let alert = NSAlert()
    alert.messageText = "放弃尚未导出的内容？"
    alert.informativeText = "当前帧和编辑记录将被清除。"
    alert.addButton(withTitle: "取消")
    alert.addButton(withTitle: "放弃")
    return alert.runModal() == .alertSecondButtonReturn
  }
  func windowShouldClose(_ sender: NSWindow) -> Bool {
    NSApp.terminate(nil)
    return false
  }
  func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
    if recorder != nil || !busy.isEmpty {
      NSSound.beep()
      return .terminateCancel
    }
    return confirm() ? .terminateNow : .terminateCancel
  }
  func applicationWillTerminate(_ notification: Notification) { clear(project) }
  func clear(_ dir: URL?) { if let dir { try? FileManager.default.removeItem(at: dir) } }
  func directory() throws -> URL {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(
      "FrameLoop-" + UUID().uuidString)
    try FileManager.default.createDirectory(
      at: url, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
    return url
  }
  func replace(_ list: [Frame], _ dir: URL) {
    clear(project)
    project = dir
    history = []
    frames = list
    go(0)
    dirty = true
    saved = nil
    message = ""
    speed = 1
  }
  func go(_ i: Int) {
    guard !frames.isEmpty else { return }
    index = min(max(i, 0), frames.count - 1)
    delay = String(frames[index].ms)
  }
  func edit(_ next: [Frame], _ i: Int = 0) {
    stopPlay()
    guard !next.isEmpty else { return }
    history.append(frames)
    if history.count > 30 { history.removeFirst() }
    frames = next
    go(i)
    dirty = true
    saved = nil
  }
  func undo() {
    stopPlay()
    if let old = history.popLast() {
      frames = old
      go(index)
      dirty = true
      saved = nil
    }
  }
  func setDelay() {
    guard let n = Int(delay), (20...655350).contains(n) else {
      message = "请输入 20 至 655350 毫秒"
      return
    }
    var list = frames
    list[index].ms = n
    edit(list, index)
    message = ""
  }
  func stopPlay() {
    timer?.invalidate()
    playing = false
  }
  func play() {
    playing = true
    timer = Timer.scheduledTimer(
      withTimeInterval: max(0.02, Double(frames[index].ms) / 1000 / speed), repeats: false
    ) { [weak self] _ in
      Task { @MainActor in
        guard let self, self.playing else { return }
        if self.index == self.frames.count - 1 && !self.loop {
          self.stopPlay()
          self.go(0)
          return
        }
        self.go((self.index + 1) % self.frames.count)
        self.play()
      }
    }
  }
  func choose() {
    stopPlay()
    let p = NSOpenPanel()
    p.allowedContentTypes = [.gif, .png, .jpeg]
    p.allowsMultipleSelection = true
    if p.runModal() == .OK && confirm() { load(p.urls) }
  }
  func load(_ urls: [URL]) {
    busy = "正在读取图片…"
    Task {
      defer { busy = "" }
      do {
        let d = try directory()
        do {
          let list = try await Task.detached { try loadFrames(urls, d) }.value
          replace(list, d)
        } catch {
          clear(d)
          throw error
        }
      } catch { message = error.localizedDescription }
    }
  }
  func save() {
    stopPlay()
    let panel = NSSavePanel()
    panel.allowedContentTypes = [.gif]
    panel.nameFieldStringValue = "FrameLoop.gif"
    guard panel.runModal() == .OK, let file = panel.url else { return }
    let list = frames
    let w = width
    let v = speed
    let l = loop
    busy = "正在导出…"
    message = ""
    saved = nil
    Task {
      defer { busy = "" }
      do {
        try await Task.detached {
          try exportGIF(list, file, w, v, l) { n in
            if n % 5 == 0 {
              DispatchQueue.main.async {
                if !self.busy.isEmpty { self.busy = "正在导出  \(n) / \(list.count)" }
              }
            }
          }
        }.value
        dirty = false
        saved = file
      } catch { message = error.localizedDescription }
    }
  }
  func select(_ full: Bool) {
    stopPlay()
    guard confirm() else { return }
    guard CGPreflightScreenCaptureAccess() || CGRequestScreenCaptureAccess() else {
      message = "请在系统设置中允许 FrameLoop 录屏，然后退出并重新打开应用。"
      if let url = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")
      {
        NSWorkspace.shared.open(url)
      }
      return
    }
    let target = main.screen ?? NSScreen.main
    main.orderOut(nil)
    for screen in NSScreen.screens {
      guard let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? UInt32
      else { continue }
      if full {
        if screen == target {
          start(id, CGRect(origin: .zero, size: screen.frame.size), screen)
          return
        }
        continue
      }
      let w = Overlay(
        contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
      w.setFrame(screen.frame, display: false)
      w.level = .screenSaver
      w.backgroundColor = .clear
      w.isOpaque = false
      w.isReleasedWhenClosed = false
      let v = Selection(frame: CGRect(origin: .zero, size: screen.frame.size))
      v.done = { [weak self] rect in
        guard let self else { return }
        self.overlays.forEach { $0.orderOut(nil) }
        self.overlays = []
        if let rect { self.start(id, rect, screen) } else { self.show() }
      }
      w.contentView = v
      overlays.append(w)
      w.makeKeyAndOrderFront(nil)
      w.makeFirstResponder(v)
    }
    if overlays.isEmpty {
      show()
      message = "未找到显示器"
    }
  }
  func start(_ id: UInt32, _ rect: CGRect, _ screen: NSScreen) {
    do {
      let rec = Recorder(try directory())
      recorder = rec
      paused = false
      elapsed = 0
      message = ""
      busy = "正在启动…"
      rec.failure = { [weak self] reason in self?.finish(reason) }
      let p = NSPanel(
        contentRect: NSRect(x: 0, y: 0, width: 300, height: 54),
        styleMask: [.nonactivatingPanel, .titled, .fullSizeContentView], backing: .buffered,
        defer: false)
      p.titleVisibility = .hidden
      p.titlebarAppearsTransparent = true
      p.isMovableByWindowBackground = true
      p.isReleasedWhenClosed = false
      p.level = .floating
      p.hidesOnDeactivate = false
      p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
      p.contentView = NSHostingView(rootView: Controls(s: self))
      let area = recordingRect(rect, on: screen.frame)
      let outline = RecordingBorder(area: area, display: screen.frame)
      border = outline
      outline.orderFrontRegardless()
      p.setFrameOrigin(controlsOrigin(area: area, visible: screen.visibleFrame, size: p.frame.size))
      panel = p
      p.orderFrontRegardless()
      Task {
        do {
          try await rec.start(id, rect, fps, cursor, cap)
          guard recorder === rec else { return }
          busy = ""
          clock = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in if let self, !self.paused { self.elapsed += 1 } }
          }
        } catch { finish(error.localizedDescription) }
      }
    } catch {
      show()
      message = error.localizedDescription
    }
  }
  func finish(_ error: String = "") {
    guard let rec = recorder else { return }
    border?.orderOut(nil)
    border = nil
    recorder = nil
    clock?.invalidate()
    busy = "正在整理帧…"
    panel?.orderOut(nil)
    panel = nil
    Task {
      let list = await rec.stop()
      if list.isEmpty {
        clear(rec.folder)
        message = error.isEmpty ? "未收到画面，请检查录屏权限后重试。" : error
      } else {
        replace(list, rec.folder)
        message = error
      }
      busy = ""
      show()
    }
  }
}
