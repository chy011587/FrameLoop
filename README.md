# FrameLoop

**录一段屏幕操作，逐帧剪辑，导出 GIF。** FrameLoop 是一款中文界面的 macOS 原生工具，适合制作产品演示、操作教程和问题复现动图。

[English](README.en.md) · [示例 GIF](docs/sample.gif) · [参与开发](CONTRIBUTING.md) · [Ms-PL](LICENSE.txt)

![FrameLoop 编辑器显示示例动画、时间轴、录制设置和 GIF 导出选项](docs/editor.png)

## 在 Mac 上运行

当前版本 **0.1.1**，适用于 Apple Silicon 和 macOS 14 或更高版本。使用 Swift、SwiftUI、AppKit、ScreenCaptureKit 和 ImageIO，无需第三方依赖。开发时使用 Apple Swift 6.3.3，编译采用 Swift 5 语言模式。

1. 在 GitHub 选择 **Code → Download ZIP**，解压并在项目根目录打开终端。
2. 如未安装 Apple 开发工具，先运行 `xcode-select --install`，等待安装完成。
3. 构建并启动应用。

```bash
bash build.sh
open build/FrameLoop.app
```

构建脚本使用本地临时签名，未通过 Apple 公证。建议在首次授予录屏权限前，将应用放到你准备长期使用的位置。重新构建后可能需要重新授权。

## 先试一次剪辑

点击「导入图片 / GIF」，选择 [docs/sample.gif](docs/sample.gif)。这一步无需录屏权限。

- 按空格预览，再点「隔帧精简」。24 帧会变成 12 帧，播放时长仍是 1.50 秒。按 ⌘Z 撤销。
- 点选某一帧，将时长改成 1000 ms，点「应用」，这帧就会停留一秒。也可以删除当前帧、删除前后片段、倒序或生成往返动画。
- 选择导出宽度、倍速和循环方式，按 ⌘S 保存 GIF。宽度只会缩小，画面比例保持不变。

## 录制自己的屏幕

1. 选择帧率（5–30 fps）、最大宽度及是否显示鼠标。第一次可以从 10 fps 开始。
2. 点击「框选录制」（⌘R）或「录制全屏」。首次使用时，按系统提示在「系统设置 → 隐私与安全性 → 屏幕与系统音频录制」中允许 FrameLoop。不同系统版本的名称可能略有差异。按提示退出并重新打开。
3. 拖出选区后松手开始录制，选区阶段按 Esc 取消。全屏模式录制主窗口所在的显示器。
4. 红框表示正在录制，暂停时变为橙色。边框允许鼠标穿透，控制浮窗优先放在选区外。点击「停止录制」进入编辑器。

## 隐私与限制

- 画面在本机处理，应用不录音、不上传素材。静止画面可能只产生一帧，帧率设置是采集上限。
- 帧缓存位于系统临时目录下的 `FrameLoop-*` 文件夹。正常退出或替换素材时清理，异常退出可能残留。录制前请隐藏敏感内容。
- 适合短片段。支持导入 GIF 及尺寸一致的 PNG、JPEG 序列。仅导出 GIF，暂不支持保存可编辑工程、视频导出、摄像头和标注。退出前请导出。

## 来源与许可

FrameLoop 是独立开发的非官方 macOS 适配项目，与 [ScreenToGif](https://github.com/NickeManarin/ScreenToGif) 无隶属关系，亦未获其官方背书。感谢 Nicke Manarin 和 ScreenToGif 贡献者。帧数据模型、往返播放和部分抽帧逻辑参考或移植自[该版本](https://github.com/NickeManarin/ScreenToGif/tree/03d1829a59d0e90cb5a2c41f7659d70ffd2a5ea4)。

**ScreenToGif — Copyright © N-Tech + Nicke Manarin 2026**

本项目采用 [Microsoft Public License (Ms-PL)](LICENSE.txt)。[NOTICE.txt](NOTICE.txt) 列出了上游来源及改编范围。再分发时请保留相关声明，按许可证第 3 条处理源码和编译版本。构建脚本将这两份文件放入应用的 `Contents/Resources`。
