# PathGrab · 한국어

[English](../README.md) · [🌐](../README.md#languages) · [MIT](../LICENSE)

텍스트로 적힌 경로에서 파일이나 폴더를 바로 끌어 놓습니다.

**[macOS 13+ · Intel & Apple Silicon (.pkg)](https://github.com/tigu77/PathGrab/releases/download/v1.0.2/PathGrab-1.0.2-macOS-universal.pkg)**　 · 　**[Windows x64 (Setup.exe)](https://github.com/tigu77/PathGrab/releases/download/v1.0.2/PathGrab-1.0.2-Windows-x64-Setup.exe)**

![PathGrab demo showing the parent folder, copying the full file path and dragging a PDF into a message](media/pathgrab.gif)

팝업 첫 줄에는 파일명, 둘째 줄에는 상위 폴더가 보입니다. 오른쪽 복사 버튼을 누르면 파일명까지 포함한 전체 경로가 복사되고 ✓가 잠깐 표시됩니다.

화면 너비 때문에 여러 줄로 꺾인 경로는 이어 읽습니다. Enter로 나뉜 줄은 합치지 않습니다. Windows는 드라이브 문자로 시작하는 절대 경로를 사용하세요. Windows에서는 `C:\Users\me`와 `C:/Users/me`를 모두 인식합니다. Mac에서는 앱이 현재 작업 폴더를 알려줄 때만 상대 경로가 인식됩니다.

OS 표시 언어가 한국어이면 앱과 Windows 설치 프로그램이 한국어로, 그 외에는 영어로 표시됩니다. 설치할 때 언어 선택창은 뜨지 않습니다.

1. Mac에서는 기존 PathGrab을 종료한 뒤 PKG를 실행하세요. 설치가 끝나면 메뉴 막대에 자동으로 나타납니다. 아이콘이 보이지 않으면 `~/Applications`에서 PathGrab을 여세요. 시스템 설정 → 개인정보 보호 및 보안 → 손쉬운 사용에서 허용하세요. Windows에서는 Setup.exe를 실행하면 .NET도 함께 설치됩니다. 두 설치 파일 모두 배포용 서명이 없어 실행이 차단될 수 있습니다.
2. 실제로 존재하는 경로에 포인터를 놓고 Mac은 ⌥, Windows는 Ctrl을 누릅니다. 이름이 뜨면 확인하고 폴더나 첨부 영역으로 끌어 놓으세요.
3. Mac 메뉴 막대나 Windows 트레이에서 **활성화 키**를 엽니다. 원하는 키를 함께 눌렀다가 놓고 Enter로 저장하거나 Esc로 취소하세요. **기본값으로 초기화**를 누르고 저장하면 Mac은 Option, Windows는 Ctrl로 돌아갑니다. 보조 키만 조합하거나 문자, 숫자, 방향 키, Space 또는 기능 키를 함께 누를 수 있습니다. 보조 키는 설정과 정확히 일치해야 합니다. 추가 키가 있으면 전역 단축키로 등록되므로 다른 앱에서 쓰는 조합은 피하세요. 메뉴에 ⚠ 표시가 뜨면 다른 조합을 선택하세요.
4. Mac 메뉴에서 클릭 동작, 복사 또는 이동을 선택합니다. 클릭하면 기본적으로 Finder에서 위치가 열립니다. 이동 설정은 재시작 후에도 유지됩니다. Windows는 트레이에서 **이동 허용**을 켜고 드래그 시작 후 Ctrl을 놓으면 이동을 허용합니다.

> 이동하면 원본 위치가 바뀔 수 있습니다. 처음에는 복사본으로 시험하세요. ⚠가 남아 있으면 손쉬운 사용 목록에서 이전 앱을 제거하고 현재 설치된 앱을 추가하세요. 실제로 존재하는 로컬 경로만 인식합니다.

### 로그인 시 자동 실행

처음 실행하면 현재 사용자 계정의 로그인 항목에 등록합니다. Mac 메뉴 막대나 Windows 트레이에서 **로그인 시 자동 실행**을 끄면 업데이트 후에도 꺼진 상태가 유지됩니다. Mac에서 승인이 필요하면 시스템 설정 → 일반 → 로그인 항목에서 허용하세요.

### 업데이트 확인

Mac 메뉴 막대나 Windows 트레이에서 **업데이트 확인…**을 누를 때만 GitHub에서 최신 정식 버전을 확인합니다. 설치를 선택하면 설치 파일을 내려받아 검증하고 설치 후 다시 실행합니다. Mac은 ZIP으로 실행한 경우에도 `~/Applications`에 설치됩니다. 운영체제의 보안 확인이 표시될 수 있습니다.

경로, 화면 내용, 단축키 설정은 전송하지 않습니다. GitHub에는 IP 주소와 앱 버전 등 일반적인 요청 정보가 전달됩니다. 1.0.2 이하 버전에서는 메뉴가 포함된 버전을 처음 한 번 직접 설치해야 합니다.


### 선택적 화면 문자 인식

기본값은 **켜짐**입니다. Mac 메뉴 막대나 Windows 트레이에서 **화면 문자 인식 (OCR)**을 끄면 다음 실행에도 꺼진 상태가 유지됩니다.

- 활성화 키를 누르고 경로 위에 포인터를 잠시 멈추세요. 기본 방식으로 경로를 찾지 못했을 때만 포인터 주변의 좁은 영역을 한 번 읽습니다. 다시 시도하려면 키를 놓았다가 누르세요.
- Mac에서 손쉬운 사용은 포인터 아래의 글자를 읽는 데 필요합니다. macOS 15.2 이상에서는 처음 실행할 때 OCR에 필요한 화면 기록 권한도 안내합니다. **OCR 없이 계속**을 선택해도 기본 경로 인식은 사용할 수 있습니다. Windows에서는 내장 OCR 엔진과 인식 언어가 필요합니다.
- 이미지는 기기 메모리에서만 처리하고 저장하거나 전송하지 않습니다. 한 줄에 모두 보이는 경로를 사용하고, 비슷한 문자가 잘못 인식될 수 있으니 파일명을 확인하세요.

### Mac 브라우저 호환성

Chrome과 Safari에서 일반 텍스트, 코드, 입력란, 한 줄의 여러 경로, 자동 줄바꿈, 한글과 공백이 포함된 파일명을 확인했습니다. 브라우저가 제공하는 로컬 파일 링크나 절대 경로로만 된 툴팁도 인식합니다. 링크 글자에 경로가 보이지 않으면 드래그 전에 팝업의 파일명과 상위 폴더를 확인하세요.

### macOS 터미널 호환성

**시스템 설정 → 개인정보 보호 및 보안 → 손쉬운 사용**에서 PathGrab을 허용하세요. 아래 접근성 테스트에는 확장 프로그램과 화면 기록 권한이 필요 없습니다. 아래 결과는 Mac의 로컬 경로로 확인했습니다. Windows 터미널은 이번 비교에서 테스트하지 않았습니다.

| 터미널 | 테스트 결과 | 설정 방법 |
| --- | --- | --- |
| 기본 터미널(Terminal.app) | v0.1.9부터 자동 줄바꿈 경로까지 인식 | 추가 설정 없음 |
| iTerm2 | v0.1.9부터 자동 줄바꿈 경로까지 인식 | 추가 설정 없음 |
| VS Code 통합 터미널 | v0.1.10부터 자동 줄바꿈 경로까지 인식 | [접근성 지원 켜기](#vs-code-설정) |
| Ghostty | 텍스트는 읽었지만 포인터 위치의 경로를 구분하지 못함 | 확인된 설정 없음 |
| kitty | 포인터 위치의 경로를 인식하지 못함 | 확인된 설정 없음 |
| WezTerm | 포인터 위치의 경로를 인식하지 못함 | 확인된 설정 없음 |

#### VS Code 설정

1. PathGrab v1.0.2을 설치하고 손쉬운 사용을 허용하세요.
2. VS Code 설정(⌘,)에서 `editor.accessibilitySupport`를 검색해 **on**으로 바꾸세요. [화면 읽기 모드](https://code.visualstudio.com/docs/configure/accessibility/accessibility)에서는 코드 접기와 미니맵이 비활성화될 수 있습니다. 기본값은 **auto**입니다.
3. 통합 터미널에서 `echo /System/Applications/Calculator.app`을 실행하세요. 출력된 경로 위에서 ⌥를 누르면 **Calculator.app**이 표시됩니다.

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
