import SwiftUI

struct Controls: View {
  @ObservedObject var s: Studio
  var body: some View {
    HStack(spacing: 14) {
      Circle().fill(s.paused ? .orange : .red).frame(width: 10, height: 10)
      if s.busy.isEmpty {
        Text(String(format: "%02d:%02d", s.elapsed / 60, s.elapsed % 60)).monospacedDigit()
        Button(s.paused ? "继续" : "暂停") { s.togglePause() }
        Button("停止录制") { s.finish() }.buttonStyle(.borderedProminent).tint(.red)
      } else {
        Text(s.busy)
      }
    }.padding().frame(width: 300, height: 54)
  }
}
struct Picture: View {
  let frame: Frame
  var limit = 0
  var body: some View {
    if let img = try? frame.read(limit) {
      Image(decorative: img, scale: 1).resizable().scaledToFit()
    } else {
      Text("无法读取画面")
    }
  }
}
struct StudioView: View {
  @ObservedObject var s: Studio
  let mint = Color(red: 0.04, green: 0.49, blue: 0.44)
  var header: some View {
    HStack(spacing: 14) {
      Image(systemName: "rectangle.stack.badge.play.fill").font(.title).foregroundStyle(mint)
      Text("FrameLoop").font(.title2.bold())
      Spacer()
      Button(action: s.choose) { Label("导入图片 / GIF", systemImage: "square.and.arrow.down") }
      Button("录制全屏") { s.select(true) }
      Button {
        s.select(false)
      } label: {
        Label("框选录制", systemImage: "record.circle")
      }
      .buttonStyle(.borderedProminent).tint(mint).keyboardShortcut("r")
    }.controlSize(.large)
  }
  var stage: some View {
    ZStack {
      RoundedRectangle(cornerRadius: 14).fill(Color(red: 0.07, green: 0.105, blue: 0.15))
      if s.frames.indices.contains(s.index) {
        GeometryReader { geo in
          Picture(frame: s.frames[s.index]).frame(width: geo.size.width, height: geo.size.height)
        }.padding(10)
      } else {
        VStack(spacing: 16) {
          Image(systemName: "viewfinder.rectangular").font(.system(size: 54, weight: .light))
            .foregroundStyle(.mint)
          Text("把屏幕操作做成动图").font(.title2.bold()).foregroundStyle(.white)
          Text("拖动框选区域，松开鼠标开始录制。按 Esc 取消选区。").foregroundStyle(.white.opacity(0.73))
          Button("选择录制区域") { s.select(false) }.buttonStyle(.borderedProminent).tint(mint)
            .controlSize(.large)
        }
      }
    }.frame(minHeight: 200)
  }
  var settings: some View {
    VStack(alignment: .leading, spacing: 15) {
      Label("录制设置", systemImage: "record.circle").font(.headline)
      Picker("帧率", selection: $s.fps) {
        ForEach([5, 10, 15, 20, 25, 30], id: \.self) { Text("\($0) fps") }
      }
      Picker("最大宽度", selection: $s.cap) {
        ForEach([720, 1080, 1440, 1920, 2560], id: \.self) { Text("\($0) px") }
      }
      Toggle("显示鼠标指针", isOn: $s.cursor)
      Divider()
      Label("GIF 导出", systemImage: "photo.on.rectangle").font(.headline)
      Picker("宽度", selection: $s.width) {
        Text("原始尺寸").tag(0)
        ForEach([480, 640, 800, 960, 1280, 1440, 1920], id: \.self) { Text("\($0) px") }
      }
      Picker("倍速", selection: $s.speed) {
        ForEach([0.5, 0.75, 1.0, 1.25, 1.5, 2.0, 3.0], id: \.self) {
          Text(String(format: "%g ×", $0))
        }
      }
      Toggle("循环播放", isOn: $s.loop)
      Text("保持比例，仅缩小画面。").font(.caption).foregroundStyle(.secondary)
      Spacer(minLength: 0)
      Button(action: s.save) {
        Label("导出 GIF", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity)
      }
      .buttonStyle(.borderedProminent).tint(mint).controlSize(.large).keyboardShortcut("s")
      .disabled(s.frames.isEmpty)
    }.padding(18).frame(width: 236).background(
      .quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 14))
  }
  var strip: some View {
    ScrollViewReader { reader in
      ScrollView(.horizontal) {
        LazyHStack(spacing: 7) {
          ForEach(s.frames.indices, id: \.self) { i in
            if s.frames.indices.contains(i) {
              let f = s.frames[i]
              VStack(spacing: 4) {
                Picture(frame: f, limit: 180).frame(width: 90, height: 50)
                Text("\(i+1) · \(f.ms) ms").font(.caption.monospacedDigit())
              }.padding(5).background(
                s.index == i ? mint.opacity(0.2) : Color.secondary.opacity(0.08),
                in: RoundedRectangle(cornerRadius: 8)
              )
              .overlay(
                RoundedRectangle(cornerRadius: 8).stroke(s.index == i ? mint : .clear, lineWidth: 2)
              )
              .onTapGesture {
                s.stopPlay()
                s.go(i)
              }.id(i)
            }
          }
        }.padding(3)
      }.frame(height: 98).onChange(of: s.index) { _, i in reader.scrollTo(i) }
    }
  }
  var timeline: some View {
    VStack(spacing: 10) {
      HStack {
        Button {
          s.stopPlay()
          s.go(s.index - 1)
        } label: {
          Image(systemName: "backward.frame.fill")
        }
        Button {
          if s.playing { s.stopPlay() } else { s.play() }
        } label: {
          Image(systemName: s.playing ? "pause.fill" : "play.fill")
        }.keyboardShortcut(.space, modifiers: [])
        Button {
          s.stopPlay()
          s.go(s.index + 1)
        } label: {
          Image(systemName: "forward.frame.fill")
        }
        Text("\(s.index+1) / \(s.frames.count) 帧").monospacedDigit()
        Text(
          String(
            format: "%.2f 秒",
            s.frames.reduce(0.0) { $0 + max(0.02, Double($1.ms) / 1000 / s.speed) })
        ).foregroundStyle(.secondary)
        Spacer()
        Text("当前帧")
        TextField("时长", text: $s.delay).frame(width: 62).onSubmit(s.setDelay)
        Text("ms")
        Button("应用", action: s.setDelay)
        Button("撤销", action: s.undo).disabled(s.history.isEmpty).keyboardShortcut("z")
      }
      strip
      HStack {
        Button("删除此帧") {
          var list = s.frames
          list.remove(at: s.index)
          s.edit(list, s.index)
        }.disabled(s.frames.count < 2)
        Button("删除之前") { s.edit(Array(s.frames.dropFirst(s.index))) }.disabled(s.index == 0)
        Button("删除之后") { s.edit(Array(s.frames.prefix(s.index + 1)), s.index) }.disabled(
          s.index == s.frames.count - 1)
        Spacer()
        Button("隔帧精简") { s.edit(s.frames.reduced()) }.help("每两帧保留第一帧，合并时长")
        Button("倒序") { s.edit(s.frames.reversed()) }
        Button("往返") { s.edit(s.frames.yoyo()) }.disabled(s.frames.count > 30000)
      }
    }
  }
  var body: some View {
    VStack(spacing: 16) {
      header
      HStack(spacing: 16) {
        stage
        settings
      }
      if !s.frames.isEmpty { timeline }
      HStack {
        if !s.message.isEmpty {
          Text(s.message).foregroundStyle(.orange).textSelection(.enabled)
        } else if let url = s.saved {
          Button("在访达中显示 " + url.lastPathComponent) {
            NSWorkspace.shared.activateFileViewerSelecting([url])
          }
        } else {
          Text("本机处理   ·   支持导入 GIF、PNG 和 JPEG 序列").foregroundStyle(.secondary)
        }
        Spacer()
      }.font(.callout)
    }.padding(20).frame(minWidth: 860, minHeight: s.frames.isEmpty ? 540 : 720)
      .disabled(!s.busy.isEmpty)
      .overlay {
        if !s.busy.isEmpty {
          ProgressView(s.busy).padding(24).background(
            .regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        }
      }
  }
}
