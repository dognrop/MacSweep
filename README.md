# MacSweep

A native macOS menu bar utility for reviewing screenshots and downloads. Built with SwiftUI, AppKit and CryptoKit. The interface is in Simplified Chinese.

MacSweep 帮你整理堆积在桌面和下载文件夹里的截图、安装包与压缩包。所有文件默认不勾选。你可以先在访达中查看原件，再决定是否移入废纸篓。

## Build and run · 编译运行

Requires macOS 13+ and recent Xcode Command Line Tools. Install the tools with `xcode-select --install` if needed.

```sh
git clone https://github.com/dognrop/MacSweep.git
cd MacSweep
make test
make run
```

`make build` creates a locally signed app at `.build/MacSweep.app`. No external packages are required.

## 使用方法

1. 打开应用，允许读取桌面。点击「桌面截图」查看按中英文文件名识别的截图。
2. 点击「扫描文件」检查桌面和下载目录顶层。使用右侧放大镜在访达中查看文件。
3. 勾选要处理的项目，核对数量和大小，点击「移入废纸篓」并确认。误选时，在清空废纸篓前尝试用访达「放回」。
4. 关闭窗口后仍可从菜单栏的星光图标重新打开或退出。

## How it works · 扫描规则

- Full scan groups files by size and compares SHA-256 hashes for equal-sized files from 1 byte to 500 MB. Detected duplicates are locked for review. Screenshot-only mode skips duplicate detection.
- 完整扫描标出至少 100 MB 的大文件和超过 30 天的旧下载。普通文档仅供查看。部分课程关键词会触发额外保护。
- 跳过隐藏文件、子目录、符号链接、带访达标签的文件和部分云端文件。无法读取的项目可能不会显示。
- Before moving a file to Trash, MacSweep rechecks its identity, size, modification time and protection status. It never empties Trash or schedules automatic cleanup.
- 文件名识别可能误判。移动同步目录中的文件可能影响其他设备，请先确认备份。

## Privacy and testing

Processing stays on your Mac. No telemetry or network requests. Tests use disposable fixtures and never move personal files to Trash.

Developed with AI assistance. Distributed under the [MIT License](LICENSE).
