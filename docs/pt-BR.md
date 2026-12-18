# PathGrab · Português (Brasil)

[English](../README.md) · [🌐](../README.md#languages) · [MIT](../LICENSE)

Arraste arquivos e pastas diretamente de um caminho escrito no texto.

**[macOS 13+ · Apple Silicon (.pkg)](https://github.com/tigu77/PathGrab/releases/download/v0.1.6/PathGrab-0.1.6-macOS-arm64.pkg)**　 · 　**[Windows x64 (Setup.exe)](https://github.com/tigu77/PathGrab/releases/download/v0.1.6/PathGrab-0.1.6-Windows-x64-Setup.exe)**

![PathGrab demo showing a PDF dragged from a file path in terminal output into a message attachment field](media/pathgrab.gif)

1. No Mac, autorize o PathGrab em Ajustes do Sistema → Privacidade e Segurança → Acessibilidade. No Windows, execute o Setup.exe com .NET incluído.
2. Posicione o ponteiro sobre um caminho existente e segure ⌥ no Mac ou Ctrl no Windows. Confira o nome e arraste o item para uma pasta ou área de anexos.
3. No Mac, escolha a tecla, a ação do clique e se deseja copiar ou mover. Por padrão, o clique mostra o item no Finder. No Windows, ative Allow moves na bandeja do sistema e solte Ctrl depois de começar a arrastar para permitir a movimentação.

> Mover altera o local do original. Teste com uma cópia. Se ⚠ persistir, adicione o app novamente em Acessibilidade. O caminho deve existir e o aplicativo precisa fornecer o texto aos recursos de acessibilidade.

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
