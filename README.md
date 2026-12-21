# <img src="docs/media/pathgrab-icon.png" alt="" width="48" height="48" align="center"> PathGrab

**Drag and drop files directly from paths in text.** PathGrab is an open-source menu bar app for macOS and system tray utility for Windows. Hover over a local file or folder path in a chat, browser or terminal, hold **⌥ Option** on Mac or **Ctrl** on Windows, then drag the file to a folder, email or upload field.

**[macOS 13+ · Intel & Apple Silicon (.pkg)](https://github.com/tigu77/PathGrab/releases/download/v1.0.2/PathGrab-1.0.2-macOS-universal.pkg)**　 · 　**[Windows x64 (Setup.exe)](https://github.com/tigu77/PathGrab/releases/download/v1.0.2/PathGrab-1.0.2-Windows-x64-Setup.exe)**

![PathGrab demo showing the parent folder, copying the full file path and dragging a PDF into a message](docs/media/pathgrab.gif)

*Illustrated macOS demo. Detection depends on the source app’s accessibility support.*

**Copy the full path** — The popup shows the name above its parent folder. Click the copy button on the right to copy the full path, including the filename. A checkmark appears for one second. Long paths are shortened only on screen.

### Install

The app and Windows installer use Korean when the OS display language is Korean and English otherwise. Windows Setup skips the language picker.

- **Mac** — Quit any running copy. Run the PKG. PathGrab opens automatically in the menu bar. If needed, open it from `~/Applications`. Allow PathGrab in System Settings → Privacy & Security → Accessibility. The app is self-signed and the installer is unsigned. Apple has not notarized the app. macOS may block it.
- **Windows** — Run Setup and launch PathGrab from Start. The installer includes the .NET runtime and installs for the current user. Windows may warn about the unsigned installer.

[v1.0.2 release notes](https://github.com/tigu77/PathGrab/releases/tag/v1.0.2) · [SHA-256 checksums](https://github.com/tigu77/PathGrab/releases/download/v1.0.2/SHA256SUMS.txt)

### Languages

[English](README.md) · [한국어](docs/ko.md) · [日本語](docs/ja.md) · [简体中文](docs/zh-CN.md) · [繁體中文](docs/zh-TW.md) · [Español](docs/es.md) · [Français](docs/fr.md) · [Deutsch](docs/de.md) · [Português (Brasil)](docs/pt-BR.md) · [Italiano](docs/it.md) · [Русский](docs/ru.md) · [हिन्दी](docs/hi.md) · [العربية](docs/ar.md) · [Bahasa Indonesia](docs/id.md) · [Tiếng Việt](docs/vi.md) · [Türkçe](docs/tr.md)

| Platform | Hold while hovering | Example |
| --- | --- | --- |
| macOS | Option (⌥) | `~/Downloads/report.pdf` |
| Windows | Ctrl | `C:\Users\me\Downloads\report.pdf` |

Click the preview to open a folder or reveal a file in Finder or File Explorer. On macOS you can change this default. Missing paths show no preview.

### Browsers on macOS

Chrome and Safari passed tests for plain text, inline code, input fields, two paths on one line, wrapped paths and filenames with spaces or Korean text. PathGrab can also read a local file link or a tooltip containing an existing absolute path when the browser exposes it. Check the preview before dragging, especially when the link label hides the destination.

### Terminal compatibility on macOS

Allow PathGrab in **System Settings → Privacy & Security → Accessibility**. The accessibility checks below require no extension or Screen Recording permission. These results cover local paths on macOS. Windows terminals have not been tested in this comparison.

| Terminal | Test result | Setup |
| --- | --- | --- |
| Terminal.app | Works since v0.1.9, including wrapped paths | No extra settings |
| iTerm2 | Works since v0.1.9, including wrapped paths | No extra settings |
| VS Code integrated terminal | Works since v0.1.10, including wrapped paths | [Turn on accessibility support](#vs-code-setup) |
| Ghostty | Could read text but could not locate the path under the pointer | No verified workaround |
| kitty | Could not identify the path under the pointer | No verified workaround |
| WezTerm | Could not identify the path under the pointer | No verified workaround |

#### VS Code setup

1. Install PathGrab v1.0.2 and allow Accessibility access.
2. Open VS Code Settings (⌘,) and search for `editor.accessibilitySupport`. Set **Editor: Accessibility Support** to **on**. [Screen reader mode](https://code.visualstudio.com/docs/configure/accessibility/accessibility) can disable code folding and the minimap. Choose **auto** to restore the default.
3. In the integrated terminal, run `echo /System/Applications/Calculator.app`. Hold ⌥ over the output. The preview should show **Calculator.app**.

Use local absolute paths for the most reliable results. Relative paths require the terminal to expose its working directory.

### Wrapped paths

Hover over any visible part of a long path that wraps across lines. PathGrab reads surrounding text through the system accessibility API and respects actual line breaks. For example, narrowing a terminal window should still let you drag the complete file from the last line. Apps that expose only one row or insert newline characters at every wrap can limit recognition.

### Quick start

**How do I attach a file when I only have its path?** If a terminal prints `~/Downloads/report.pdf`, hover over the path, hold Option and drag the preview to an attachment field. The receiving app must support file drops.

**Does PathGrab read the clipboard or take screenshots?** There is no clipboard watcher. PathGrab uses accessibility first and may capture a small area for local OCR only when lookup fails.

### Start at login

PathGrab registers for the current user on first launch. Clear **Start at login** in the Mac menu bar or Windows tray to turn it off. Your choice survives updates. If macOS asks for approval, use System Settings → General → Login Items.

### Manual updates

Choose **Check for Updates…** in the Mac menu bar or Windows tray. PathGrab contacts GitHub only when you choose this command. It checks the latest stable release, asks before downloading the installer, verifies it and restarts after installation. No paths, screen contents or shortcut settings are sent. GitHub receives normal request information including your IP address and the app version. The Mac installer targets `~/Applications`, including when you started from a ZIP.

The updater requires a [signed checksum file](docs/release-updates.md) and a matching SHA-256 digest. OS security prompts may still appear. Versions through 1.0.2 require a manual download to get this menu.

### Optional OCR

OCR starts **on** and remembers your choice. Turn it off in the Mac menu bar or Windows tray under **Screen text recognition (OCR)**.

- Hold the activation key still over a path. If normal lookup fails and the pointer pauses, PathGrab reads a narrow strip around the pointer once. Release and press the key again to retry.
- On Mac, Accessibility lets PathGrab read text under the pointer. On macOS 15.2 or later the first launch also explains Screen Recording for local OCR. You can skip it and still use normal lookup. On Windows, the built-in OCR engine and a supported recognition language must be available.
- Images are processed in memory on the device. PathGrab does not save or upload them. Use complete single-line paths and check the preview before dragging. OCR can misread similar characters.

**Why is there no preview?** Check that the path exists locally and the source app exposes its text. On macOS, if ⚠ persists after an update, remove the old Accessibility entry and add the installed app again.

### Copy or move

Hold the key over a path, wait for the filename, then drag from that spot to a folder or attachment field. Open **Activation key** in the Mac menu bar or Windows tray. Press the combination you want (for example, Option + Shift or Ctrl + Shift + G), release it, then press Enter to save or Esc to cancel. Choose **Restore default** and save to return to Option on Mac or Ctrl on Windows. You can include a letter, number, arrow, Space or function key. Only the exact set of modifiers matches. An extra key registers a system-wide shortcut, so avoid combinations used in other apps. If registration fails at startup, choose another shortcut from the menu. On macOS choose your click action (Finder, open or copy path) and drag operation (copy or move) from the menu bar. Choices persist across launches. Move requests can relocate the original. On Windows moves are disabled by default. If enabled, hold Ctrl to request a copy. To permit moves, enable **Allow moves** in the menu and release the key after dragging starts. The destination determines the final operation. Check the filename before dropping. Use disposable files when testing.

### Build from source

macOS 13+ with Xcode Command Line Tools, for Intel and Apple Silicon:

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
- macOS recognizes absolute paths, home paths and local file URLs. Windows accepts both `C:\Users\me` and `C:/Users/me`. On macOS, relative paths work only when the app supplies a local working directory. In older terminal output the current directory may differ from the original one. Windows requires an absolute drive-letter path. UNC paths are unsupported. OCR may recognize paths in images when accessibility lookup fails. Mounted drives can trigger filesystem access.
- Some terminals, browser views, elevated windows and custom text surfaces expose insufficient data. A standalone static label may work even when character positions are unavailable. For single-line cd commands without character bounds, PathGrab estimates positions from the label width and height. Long lines and ambiguous punctuation can prevent detection or change the match.
- Manual check: paste the full path of a disposable file into TextEdit or Notepad. Drag to a second folder, verify the original remains, then repeat with a folder. Check cancellation with Escape and a nonexistent path. Test moves separately with duplicates only.

[MIT License](LICENSE)
