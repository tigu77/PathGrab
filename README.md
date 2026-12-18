# PathGrab

Drag a file straight from its path in text. Move the pointer over a path, hold a key and drag the filename that appears.

### Languages

[English](README.md) · [한국어](docs/ko.md) · [日本語](docs/ja.md) · [简体中文](docs/zh-CN.md) · [繁體中文](docs/zh-TW.md) · [Español](docs/es.md) · [Français](docs/fr.md) · [Deutsch](docs/de.md) · [Português (Brasil)](docs/pt-BR.md) · [Italiano](docs/it.md) · [Русский](docs/ru.md) · [हिन्दी](docs/hi.md) · [العربية](docs/ar.md) · [Bahasa Indonesia](docs/id.md) · [Tiếng Việt](docs/vi.md) · [Türkçe](docs/tr.md)

**0.1.6 · Experimental** — macOS and Windows. System-wide activation, with text recognition limited by each app's accessibility support. No plug-ins, clipboard watcher, screenshots, history or analytics.

| Platform | Hold while hovering | Example |
| --- | --- | --- |
| macOS | Option (⌥) | `~/Downloads/report.pdf` |
| Windows | Ctrl | `C:\Users\me\Downloads\report.pdf` |

By default on macOS, Option-click the preview to open a folder or reveal a file in Finder. Missing paths show no preview.

### Quick start

Run PathGrab from the menu bar or system tray. On macOS, grant Accessibility access. If ⚠ persists after an update, remove the old Accessibility entry and add the installed app again. On Windows, install the [.NET 10 Desktop Runtime](https://dotnet.microsoft.com/download/dotnet/10.0) and keep the extracted files together.

Hold the key over a path, wait for the filename, then drag from that spot to a folder or attachment field. On macOS choose your activation key (Option, Command or Shift), click action (Finder, open or copy path) and drag operation (copy or move) from the menu bar. Choices persist across launches. Move requests can relocate the original. On Windows keep holding for copy. To permit moves, enable **Allow moves** in the menu and release the key after dragging starts. The destination determines the final operation. Check the filename before dropping. Use disposable files when testing.

### Build from source

macOS 13+ with Xcode Command Line Tools, for the current CPU:

```sh
make mac test
open build/PathGrab.app
```

Windows x64 with the .NET 10 SDK:

```powershell
dotnet publish windows -c Release -r win-x64 --self-contained false -p:DebugType=None -o build/win
```

### Keeping Accessibility access across Mac builds

The default build uses an ad hoc signature. Its identity can change whenever the executable changes. For repeated installs, use a consistent signing identity in your own keychain and keep the bundle identifier and installation path stable.

1. Find a code signing identity with `security find-identity -p codesigning`.
2. Create the ignored file `Signing.local.mk` in the repository root with one line, `SIGN_IDENTITY := YOUR_CERTIFICATE_SHA1`. Substitute the fingerprint for your signing identity. Keep private keys in the keychain.
3. Run `make mac test`. Before replacing a previously signed copy, run `sh tools/check-update.sh ~/Applications/PathGrab.app build/PathGrab.app`. The check rejects ad hoc builds. When switching from ad hoc signing for the first time, expect a new Accessibility prompt.
4. Keep using the same signing identity. The check compares signing requirements. A live Accessibility test still requires granting permission and installing the next build.

Local signing does not provide Developer ID distribution or notarization. See [Apple’s code signing guidance](https://developer.apple.com/library/archive/technotes/tn2206/).

### Scope and privacy

- While the key is held, PathGrab asks macOS Accessibility or Windows UI Automation for text under the pointer. On macOS, PathGrab requests the Chrome accessibility tree when hovering in Chrome. It checks candidate paths for existence and offers a native file drag. The receiving app handles the drop.
- macOS recognizes absolute paths, home paths and local file URLs. Windows recognizes drive-letter paths with backslashes. Relative paths, UNC paths and text inside images are outside this version's scope. Mounted drives can trigger filesystem access.
- Single-line paths work best. Some terminals, browser views, elevated windows and custom text surfaces expose insufficient data. A standalone static label may work even when character positions are unavailable. For single-line cd commands without character bounds, PathGrab estimates positions from the label width and height. Long lines and ambiguous punctuation can prevent detection or change the match.
- Manual check: paste the full path of a disposable file into TextEdit or Notepad. Drag to a second folder, verify the original remains, then repeat with a folder. Check cancellation with Escape and a nonexistent path. Test moves separately with duplicates only.

[MIT License](LICENSE)
