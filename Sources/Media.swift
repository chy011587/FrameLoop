// SPDX-License-Identifier: MS-PL
// Portions adapted from ScreenToGif. Copyright © N-Tech + Nicke Manarin 2026.
// See NOTICE.txt for the source revision and adapted methods.

import AppKit
import ImageIO
import UniformTypeIdentifiers

struct Problem: LocalizedError {
  let errorDescription: String?
  init(_ text: String) { errorDescription = text }
}
struct Frame {
  let file: URL
  var ms: Int
  func read(_ limit: Int = 0) throws -> CGImage {
    guard let src = CGImageSourceCreateWithURL(file as CFURL, nil) else { throw Problem("无法读取帧") }
    let img =
      limit > 0
      ? CGImageSourceCreateThumbnailAtIndex(
        src, 0,
        [
          kCGImageSourceCreateThumbnailFromImageAlways: true,
          kCGImageSourceThumbnailMaxPixelSize: limit,
        ] as CFDictionary) : CGImageSourceCreateImageAtIndex(src, 0, nil)
    guard let img else { throw Problem("帧解码失败") }
    return img
  }
}
// Port of Other.Yoyo and Editor.ReduceFrameCount (1:1, Previous), ScreenToGif contributors.
extension Array where Element == Frame {
  func yoyo() -> [Frame] { self + reversed() }
  func reduced() -> [Frame] {
    var out = [Frame]()
    for (i, f) in enumerated() {
      if i % 2 == 0 { out.append(f) } else { out[out.count - 1].ms += f.ms }
    }
    return out
  }
}
func writePNG(_ image: CGImage, _ url: URL) throws {
  guard
    let dst = CGImageDestinationCreateWithURL(
      url as CFURL, UTType.png.identifier as CFString, 1, nil)
  else { throw Problem("无法创建 PNG") }
  CGImageDestinationAddImage(dst, image, nil)
  guard CGImageDestinationFinalize(dst) else { throw Problem("写入失败，请检查磁盘空间") }
}
func loadFrames(_ urls: [URL], _ dir: URL) throws -> [Frame] {
  var frames = [Frame]()
  var size: CGSize?
  for url in urls.sorted(by: {
    $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending
  }) {
    guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else { throw Problem("无法打开图片") }
    for i in 0..<CGImageSourceGetCount(src) {
      try autoreleasepool {
        guard let img = CGImageSourceCreateImageAtIndex(src, i, nil) else {
          throw Problem("图片解码失败")
        }
        let wh = CGSize(width: img.width, height: img.height)
        guard size == nil || wh == size else { throw Problem("请选择尺寸一致的图片") }
        size = wh
        let props = CGImageSourceCopyPropertiesAtIndex(src, i, nil) as? [CFString: Any]
        let gif = props?[kCGImagePropertyGIFDictionary] as? [CFString: Any]
        let seconds =
          (gif?[kCGImagePropertyGIFUnclampedDelayTime] ?? gif?[kCGImagePropertyGIFDelayTime])
          as? Double ?? 0.1
        let file = dir.appendingPathComponent(UUID().uuidString + ".png")
        try writePNG(img, file)
        frames.append(Frame(file: file, ms: max(20, Int((seconds * 1000).rounded()))))
      }
    }
  }
  guard !frames.isEmpty else { throw Problem("没有可用的帧") }
  return frames
}
func exportGIF(
  _ frames: [Frame], _ url: URL, _ width: Int, _ speed: Double, _ loop: Bool,
  progress: (Int) -> Void
) throws {
  let tmp = url.deletingLastPathComponent().appendingPathComponent("." + UUID().uuidString + ".gif")
  defer { try? FileManager.default.removeItem(at: tmp) }
  guard
    let dst = CGImageDestinationCreateWithURL(
      tmp as CFURL, UTType.gif.identifier as CFString, frames.count, nil)
  else { throw Problem("无法创建 GIF") }
  if loop {
    CGImageDestinationSetProperties(
      dst, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
  }
  var remainder = 0.0
  for (i, f) in frames.enumerated() {
    try autoreleasepool {
      var img = try f.read()
      if width > 0 && width < img.width {
        let h = max(1, Int((Double(width) * Double(img.height) / Double(img.width)).rounded()))
        guard
          let c = CGContext(
            data: nil, width: width, height: h, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { throw Problem("缩放失败") }
        c.interpolationQuality = .high
        c.draw(img, in: CGRect(x: 0, y: 0, width: width, height: h))
        guard let scaled = c.makeImage() else { throw Problem("缩放失败") }
        img = scaled
      }
      let ticks = Double(f.ms) / speed / 10 + remainder
      let n = max(2, ticks.rounded())
      guard n <= 65535 else { throw Problem("单帧时长超出 GIF 限制，请提高倍速") }
      remainder = max(-0.5, ticks - n)
      CGImageDestinationAddImage(
        dst, img,
        [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: n / 100]] as CFDictionary)
      progress(i + 1)
    }
  }
  guard CGImageDestinationFinalize(dst) else { throw Problem("编码失败，请检查可用空间") }
  if FileManager.default.fileExists(atPath: url.path) {
    _ = try FileManager.default.replaceItemAt(url, withItemAt: tmp)
  } else {
    try FileManager.default.moveItem(at: tmp, to: url)
  }
}
