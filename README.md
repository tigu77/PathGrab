# PathGrab

Drag a file straight from its path in text. 경로 위에 마우스를 올리고 키를 누른 뒤, 파일명이 뜨면 그대로 끌어 놓으세요.

**0.1.5 · Experimental** — macOS and Windows. System-wide activation, with text recognition limited by each app's accessibility support. No plug-ins, clipboard watcher, screenshots, history or analytics.

| Platform | Hold while hovering | Example |
| --- | --- | --- |
| macOS | Option (⌥) | `~/Downloads/report.pdf` |
| Windows | Ctrl | `C:\Users\me\Downloads\report.pdf` |

By default on macOS, Option-click the preview to open a folder or reveal a file in Finder. Missing paths show no preview.

### 사용법

Mac 메뉴 막대의 폴더와 화살표 아이콘에서 활성화 키(⌥, ⌘, ⇧), 클릭 동작(Finder에서 보기, 바로 열기, 경로 복사), 드래그 동작(복사, 이동)을 선택합니다. 설정은 자동 저장됩니다. 기본 설정에서는 ⌥를 누른 채 표시된 이름을 클릭하면 Finder에서 폴더가 열리거나 파일이 선택됩니다. 경로가 없으면 표시되지 않습니다.

1. Mac은 PathGrab.app을 응용 프로그램 폴더로 옮겨 실행합니다. 시스템 설정 → 개인정보 보호 및 보안 → 손쉬운 사용에서 PathGrab을 허용합니다. 메뉴 막대에 ⚠가 남으면 기존 PathGrab 항목을 제거하고 현재 실행 중인 앱을 다시 추가합니다. Windows는 .NET 10 Desktop Runtime 설치 후 압축을 모두 풀고 PathGrab.exe를 실행합니다.
2. 실제로 존재하는 파일이나 폴더의 경로 위에서 위 표의 키를 누릅니다. 작은 파일명 표시가 뜨면 이름을 확인하고 그 자리에서 드래그합니다.
3. Mac은 메뉴에서 선택한 드래그 동작을 요청합니다. 이동은 원본 위치를 바꾸며 다음 실행에도 유지됩니다. Windows에서 복사하려면 키를 누른 채 놓습니다. 이동하려면 트레이에서 **Allow moves**를 체크한 뒤 드래그가 시작되면 키를 놓습니다. Windows에서는 Shift로 이동을 요청할 수 있습니다. 최종 동작은 대상 앱과 볼륨에 따라 달라집니다. Windows의 이동 허용 설정은 앱을 종료하면 초기화됩니다.

표시가 안 뜨면 해당 앱이 접근성 API에 텍스트를 노출하지 않거나 경로를 찾을 수 없는 경우입니다. 처음에는 임시 파일로 시험해 보세요.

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

The Mac build is ad hoc signed. Neither build has a distribution certificate. Rebuilding may require granting Accessibility access again.

### Scope and privacy

- While the key is held, PathGrab asks macOS Accessibility or Windows UI Automation for text under the pointer. On macOS, PathGrab requests the Chrome accessibility tree when hovering in Chrome. It checks candidate paths for existence and offers a native file drag. The receiving app handles the drop.
- macOS recognizes absolute paths, home paths and local file URLs. Windows recognizes drive-letter paths with backslashes. Relative paths, UNC paths and text inside images are outside this version's scope. Mounted drives can trigger filesystem access.
- Single-line paths work best. Some terminals, browser views, elevated windows and custom text surfaces expose insufficient data. A standalone static label may work even when character positions are unavailable. For single-line cd commands without character bounds, PathGrab estimates positions from the label width and height. Long lines and ambiguous punctuation can prevent detection or change the match.
- Manual check: paste the full path of a disposable file into TextEdit or Notepad. Drag to a second folder, verify the original remains, then repeat with a folder. Check cancellation with Escape and a nonexistent path. Test moves separately with duplicates only.

[MIT License](LICENSE)
