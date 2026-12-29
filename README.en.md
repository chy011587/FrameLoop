# FrameLoop

Record part of your Mac screen, edit individual frames and export a GIF. FrameLoop is a native macOS app with a Simplified Chinese interface.

[简体中文](README.md) · [Sample GIF](docs/sample.gif) · [Contributing](CONTRIBUTING.md) · [Ms-PL](LICENSE.txt)

![FrameLoop editor with its timeline, recording settings and GIF export controls](docs/editor.png)

## Build and run

Version 0.1.1 targets Apple Silicon running macOS 14 or later. It uses SwiftUI, AppKit, ScreenCaptureKit and ImageIO without third-party dependencies. Development used Apple Swift 6.3.3 in Swift 5 language mode.

Download and extract the source. Install Apple's Command Line Tools with `xcode-select --install` if needed. Run these commands from the project root.

```bash
bash build.sh
open build/FrameLoop.app
```

This is an ad hoc signed local build without Apple notarization. Move the app to its intended location before granting screen recording permission. A rebuild may require a new grant.

## Try the editor

Choose **导入图片 / GIF** and open [docs/sample.gif](docs/sample.gif). No recording permission is needed. Press Space to preview. **隔帧精简** reduces 24 frames to 12 while preserving the 1.50-second duration. Press ⌘Z to undo.

Select a frame, enter its delay in milliseconds and click **应用**. Trim either side of the current frame, reverse the sequence or use **往返** for a forward-and-back loop. Set the output width, speed and looping, then press ⌘S to export. Scaling preserves aspect ratio and only reduces dimensions.

## Capture

Choose a frame rate (5–30 fps), maximum width and cursor visibility. Click **框选录制** (⌘R) for a region or **录制全屏** for the display containing the main window. Allow FrameLoop under System Settings → Privacy & Security → Screen & System Audio Recording. Restart when prompted.

Drag and release to start, or press Esc while selecting to cancel. The click-through border is red during recording and orange when paused. Use **暂停** to pause, **继续** to resume and **停止录制** to edit.

## Privacy and limits

Frames stay on the Mac. FrameLoop does not record audio or upload media. It caches frames in temporary `FrameLoop-*` directories and removes them on normal exit or project replacement. A crash can leave temporary files behind.

Designed for short clips. Capture rate is an upper bound. Import GIFs or equally sized PNG/JPEG sequences. Export GIFs before quitting, as editable projects cannot be saved. Video export, webcam capture and annotations are not included.

## Credits and license

FrameLoop is an independent, unofficial macOS adaptation. It is not affiliated with or endorsed by [ScreenToGif](https://github.com/NickeManarin/ScreenToGif). Thanks to Nicke Manarin and the ScreenToGif contributors for the frame model, Yoyo and selected frame reduction logic adapted from [this revision](https://github.com/NickeManarin/ScreenToGif/tree/03d1829a59d0e90cb5a2c41f7659d70ffd2a5ea4).

**ScreenToGif — Copyright © N-Tech + Nicke Manarin 2026**

Distributed under the [Microsoft Public License (Ms-PL)](LICENSE.txt). See [NOTICE.txt](NOTICE.txt) for provenance. Preserve applicable notices and follow section 3 when redistributing source or compiled copies. The build includes both files in the app's `Contents/Resources`.
