# 参与 FrameLoop 开发 / Contributing

欢迎用中文或英文提交 Issue 和 Pull Request。报告问题时请附 macOS 版本、芯片、复现步骤、预期与实际表现。录屏问题请注明显示器数量及缩放设置。优先用 [示例素材](docs/sample.gif) 复现，避免上传私人或公司内容。

Issues and pull requests are welcome in Chinese or English. Include your macOS version, chip, steps, expected and actual behavior, and display setup for capture bugs. Use synthetic examples and remove private or company information.

## 项目结构 / Project layout

| Path | Responsibility |
| --- | --- |
| Sources/main.swift, Studio.swift | App lifecycle, editing state and recording controls |
| Sources/Recorder.swift | ScreenCaptureKit, region selection, border and timing |
| Sources/Media.swift | Frame model, editing operations, image import and GIF export |
| Sources/Views.swift | SwiftUI controls and timeline |
| Resources/ | Bundle metadata and icon |
| Tools/Icon.swift | Generator for the icon's PNG variants |
| Tests/ | Standalone Swift regression tests |

## 提交前检查 / Before submitting

```bash
bash build.sh
bash test.sh
bash test.sh --ui
```

基础测试使用合成像素，覆盖缓存、暂停计时、抽帧、往返、倍速、缩放和 GIF 回读。加上 `--ui` 会重跑基础测试并短暂显示边框，需要已登录的 Mac 图形桌面。两种测试都不会采集桌面。测试产物放在 `.build/`。

The default tests use synthetic frames for storage, timing, editing and GIF round trips. The optional UI run repeats them and briefly displays test borders in a logged-in Mac desktop session. Neither captures your desktop. Outputs go in `.build/`.

For capture changes, manually record a short non-sensitive region, pause, resume, stop and inspect the exported GIF for cropping, timing and unwanted overlays. State which checks you ran in the pull request.

提交改动时保留上游署名和许可证，注明新增第三方代码的来源及许可。请只提交你有权按本项目许可分发的内容。

Preserve [LICENSE.txt](LICENSE.txt) and [NOTICE.txt](NOTICE.txt). Identify the origin and license of third-party additions. Only contribute material you have the right to distribute under Ms-PL.
