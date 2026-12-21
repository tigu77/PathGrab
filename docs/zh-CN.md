# PathGrab · 简体中文

[English](../README.md) · [🌐](../README.md#languages) · [MIT](../LICENSE)

从文本中的路径直接拖动文件或文件夹。

**[macOS 13+ · Intel & Apple Silicon (.pkg)](https://github.com/tigu77/PathGrab/releases/download/v1.0.2/PathGrab-1.0.2-macOS-universal.pkg)**　 · 　**[Windows x64 (Setup.exe)](https://github.com/tigu77/PathGrab/releases/download/v1.0.2/PathGrab-1.0.2-Windows-x64-Setup.exe)**

![PathGrab demo showing the parent folder, copying the full file path and dragging a PDF into a message](media/pathgrab.gif)

弹窗第一行显示文件名，第二行显示上级文件夹。点击右侧按钮可复制包含文件名的完整路径，成功后会短暂显示 ✓。

路径因窗口宽度自动换行时仍可识别。真正的换行符会分隔文本。

1. 在 Mac 的“系统设置 → 隐私与安全性 → 辅助功能”中允许 PathGrab。 Windows 用户请运行已包含 .NET 的 Setup.exe。
2. 将指针放在现有路径上，在 Mac 上按住 ⌥，在 Windows 上按住 Ctrl。确认名称后，拖到文件夹或附件区域。
3. Mac 菜单可设置激活键、点击操作以及复制或移动。默认点击会在访达中显示项目。Windows 用户可在托盘菜单中启用 Allow moves，开始拖动后松开 Ctrl。

> 移动会改变原文件的位置，请先用副本测试。如果仍显示 ⚠，请在辅助功能中重新添加应用。无法识别不存在的路径或应用未向辅助功能提供的文本。

### macOS 13+ · Xcode Command Line Tools

```sh
make mac test
open build/PathGrab.app
```

`~/Downloads/report.pdf`

### Windows x64 · [.NET 10 SDK](https://dotnet.microsoft.com/download/dotnet/10.0)

```powershell
dotnet publish windows -c Release -r win-x64 --self-contained false -p:DebugType=None -o build/win
```

`C:\Users\me\Downloads\report.pdf`
