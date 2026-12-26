# 番茄钟 FocusTimer

一个用 SwiftUI 写的示例 iOS 应用：专注 25 分钟 / 短休息 5 分钟 / 长休息 15 分钟，带环形进度、完成计数和触感反馈。

## 云端编译 .ipa

推送到 GitHub 的 `main` 分支（或在 Actions 页面手动触发 `Build IPA`）后，GitHub Actions 会用 macOS 构建未签名 IPA：

- workflow 的 Artifacts 里可下载 `FocusTimer-unsigned-ipa`
- 每次构建还会自动创建一个 Release，直接附带 `FocusTimer-unsigned.ipa`

## 本地编译（Mac）

```bash
brew install xcodegen
python3 scripts/make_icon.py
xcodegen generate
open FocusTimer.xcodeproj
```

## 安装说明

产物是**未签名**的 `.ipa`，不能直接安装。需要用 AltStore、Sideloadly、爱思助手等自签工具，用你自己的 Apple ID 签名后安装（免费账号签名的应用 7 天后需重签）。
