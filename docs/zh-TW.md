# PathGrab · 繁體中文

[English](../README.md) · [🌐](../README.md#languages) · [MIT](../LICENSE)

直接從文字中的路徑拖曳檔案或檔案夾。

**[macOS 13+ · Intel & Apple Silicon (.pkg)](https://github.com/tigu77/PathGrab/releases/download/v1.0.1/PathGrab-1.0.1-macOS-universal.pkg)**　 · 　**[Windows x64 (Setup.exe)](https://github.com/tigu77/PathGrab/releases/download/v1.0.1/PathGrab-1.0.1-Windows-x64-Setup.exe)**

![PathGrab demo showing the parent folder, copying the full file path and dragging a PDF into a message](media/pathgrab.gif)

彈出視窗第一行顯示檔名，第二行顯示上層檔案夾。按右側按鈕可複製含檔名的完整路徑，成功後會短暫顯示 ✓。

路徑因視窗寬度自動換行時仍可辨識。遇到實際的換行符號時不會合併兩行。

1. 在 Mac 的「系統設定 → 隱私權與安全性 → 輔助使用」允許 PathGrab。 Windows 使用者請執行內含 .NET 的 Setup.exe。
2. 將游標放在現有路徑上，Mac 按住 ⌥，Windows 按住 Ctrl。確認名稱後，拖曳至檔案夾或附件區。
3. Mac 選單可設定啟用鍵、點按動作，以及複製或移動。預設點按會在 Finder 顯示項目。Windows 可在系統匣選單開啟 Allow moves，開始拖曳後放開 Ctrl。

> 移動會改變原始檔案的位置，請先用副本測試。若仍顯示 ⚠，請在輔助使用中重新加入程式。不存在的路徑或應用程式未提供給輔助使用的文字無法辨識。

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
