<p align="center">
  <img src="Artwork/Preview.png" alt="Icon Shadow" width="120" />
</p>

<div align="center">

# Icon Shadow

[English](README.md) · **简体中文**

*为替换用的 macOS 应用与文件夹图标添加阴影、边距与原生徽标。*

[![下载](https://img.shields.io/badge/%E4%B8%8B%E8%BD%BD-007AFF?style=for-the-badge)](https://github.com/cinmou/icon-shadow/releases/latest)
[![更新日志](https://img.shields.io/badge/%E6%9B%B4%E6%96%B0%E6%97%A5%E5%BF%97-31A24C?style=for-the-badge)](CHANGELOG.md)
[![隐私政策](https://img.shields.io/badge/%E9%9A%90%E7%A7%81%E6%94%BF%E7%AD%96-0A1317?style=for-the-badge)](https://quaint-windscreen-5b3.notion.site/Privacy-Policy-for-Icon-Shadow-428474154efe80f7a7b5cac3da7ef3bc)
[![技术支持](https://img.shields.io/badge/%E6%8A%80%E6%9C%AF%E6%94%AF%E6%8C%81-5D6C7B?style=for-the-badge)](https://quaint-windscreen-5b3.notion.site/Technical-Support-for-Icon-Shadow-428474154efe80efbc69f846f0c8ce73)

</div>

<p align="center">
  <a href="https://apps.apple.com/cn/app/id6840813791">
    <img src="https://developer.apple.com/assets/elements/badges/download-on-the-app-store.svg" alt="在 App Store 下载" height="56" />
  </a>
</p>

---

## 概述

Icon Shadow 是面向 macOS 14+（Apple 芯片与 Intel）的原生图标处理工具——所有处理都在 App Sandbox 沙盒内本地完成，不上传任何素材。

- **应用图标**：内置校准过的 macOS 26 / 27 阴影参数（1024 px 画布、824 px 主体、25% 黑色阴影、15 px 模糊、向下 8 px 偏移），支持连续圆角遮罩、自动裁切透明边距与非正方形拖动取景。
- **文件夹图标**：通过 `QLThumbnailGenerator` 原厂渲染 8 款 Finder 配色，支持自定义色轮与内衬白纸开关，提供按苹果 `47%`（`480 px`）比例校准的彩色**应用徽标**与基于 Vision 智能去背的三层**原生浮雕**。
- **实时预览与预设**：支持原图对比、16 / 32 / 64 / 128 pt 多尺寸预览、自动 / 浅色 / 深色背景切换、撤销重做（`⌘Z` / `⇧⌘Z`）以及按模式保存自定义预设。
- **导入与导出**：支持拖入常见位图（PNG、ICNS、JPEG、TIFF、HEIC、GIF、BMP、ICO、WebP）、SVG / PDF、`.app` 应用与 Icon Composer `.icon` 文件；可复制 1024 × 1024 PNG（`⇧⌘C`）、导出 PNG（`⇧⌘E`）或多分辨率 ICNS（`⌘E`），或一键**应用到文件夹…**（`⇧⌘A`）。

## 截图

<p align="center">
  <img src="docs/screenshots/comparison-zh-Hans.png" width="960" alt="应用图标模式：原始与处理后图标对比，以及实时图稿和阴影调整面板" />
</p>

<p align="center">
  <img src="docs/screenshots/folder-zh-Hans.png" width="960" alt="文件夹图标模式：原生 Finder 配色与苹果比例应用徽标定制" />
</p>

## 使用

从 [Mac App Store](https://apps.apple.com/cn/app/id6840813791) 或 [GitHub Releases](https://github.com/cinmou/icon-shadow/releases/latest)（DMG）安装。

1. 将图片、`.app` 或 `.icon` 文件拖入窗口，或按 `⌘O` 打开。
2. 在右侧面板调整图稿、阴影或文件夹外观；非正方形图片可在预览图上直接拖动调整取景。
3. 点击底部 **PNG…**（`⇧⌘E`）、**ICNS…**（`⌘E`）、**应用到文件夹…**（`⇧⌘A`），或通过 **文件 → 复制 PNG**（`⇧⌘C`）复制结果。

替换应用图标时，在 Finder 中复制导出的 ICNS，打开目标应用的**显示简介**，选中左上角小图标后粘贴即可（受系统保护的应用可能拒绝修改）。若原图已有阴影，可将**阴影**分栏下的**透明度**设为 0；若要保留完整画布，同时关闭**裁切边距**和**圆角遮罩**，**缩放**设为 100%，**水平**与**垂直**归零。若系统无法预览 `.icon` 文件，请先在 Icon Composer 中导出 PNG。

## 构建与发布

需要 Xcode 27.1 或更新版本，无第三方运行时依赖。用 Xcode 打开 `IconShadow.xcodeproj` 按 `⌘R` 运行，或在终端测试与构建 Release 版本：

```sh
swift test
./scripts/build.sh
open 'build/Icon Shadow.app'
```

- [CHANGELOG.md](CHANGELOG.md) · [发布与公证说明](docs/Releasing.md) · [可编辑图标源文件](Artwork/IconShadow.icon)

基于 Swift 6、SwiftUI、AppKit、Core Graphics、Core Animation、Core Image 与 Vision 构建，并在沙盒进程内原生生成 ICNS。内置简体中文与英文界面，跟随系统语言。

## 致谢

工作流程、打包与渲染测量参考自 [macOSicons Icon Toolkit](https://macosicons.com/editor/toolkit)、[macicon](https://github.com/DarkRader/macicon) 与 [iccir 的 macOS 图标模板](https://gist.github.com/iccir/053ebec1ad3a53fad3dbfbf76743ea94)。

## 许可协议

代码采用 [MIT](LICENSE) 协议许可。
