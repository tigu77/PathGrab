# PathGrab · 日本語

[English](../README.md) · [🌐](../README.md#languages) · [MIT](../LICENSE)

テキストに書かれたパスから、ファイルやフォルダを直接ドラッグできます。

1. Mac では「システム設定」→「プライバシーとセキュリティ」→「アクセシビリティ」で PathGrab を許可します。Windows では .NET 10 Desktop Runtime をインストールし、PathGrab.exe を起動します。
2. 実在するパスにポインタを合わせ、Mac では ⌥、Windows では Ctrl を押し続けます。名前を確認し、フォルダや添付欄にドラッグします。
3. Mac のメニューでキー、クリック時の動作、コピーまたは移動を設定できます。既定ではクリックすると Finder に表示されます。Windows で移動を許可するには、トレイで Allow moves を有効にしてドラッグ開始後に Ctrl を離します。

> 移動すると元の場所からファイルがなくなるため、複製で試してください。⚠ が残る場合はアクセス許可にアプリを再登録してください。存在しないパスやアプリが公開しないテキストは認識できません。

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
