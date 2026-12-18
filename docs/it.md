# PathGrab · Italiano

[English](../README.md) · [🌐](../README.md#languages) · [MIT](../LICENSE)

Trascina file e cartelle direttamente dal percorso scritto nel testo.

1. Sul Mac autorizza PathGrab in Impostazioni di Sistema → Privacy e sicurezza → Accessibilità. Su Windows installa .NET 10 Desktop Runtime e avvia PathGrab.exe.
2. Porta il puntatore su un percorso esistente e tieni premuto ⌥ sul Mac o Ctrl su Windows. Controlla il nome e trascina l’elemento in una cartella o nell’area degli allegati.
3. Sul Mac scegli il tasto, l’azione del clic e se copiare o spostare. Per impostazione predefinita il clic mostra l’elemento nel Finder. Su Windows attiva Allow moves nell’area di notifica e rilascia Ctrl dopo aver iniziato a trascinare per consentire lo spostamento.

> Lo spostamento cambia la posizione dell’originale. Prova con una copia. Se ⚠ rimane, aggiungi di nuovo l’app in Accessibilità. Il percorso deve esistere e l’app deve fornire il testo agli strumenti di accessibilità.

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
