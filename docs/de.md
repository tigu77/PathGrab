# PathGrab · Deutsch

[English](../README.md) · [🌐](../README.md#languages) · [MIT](../LICENSE)

Ziehe Dateien und Ordner direkt aus einem Pfad im Text.

**[macOS 13+ · Intel & Apple Silicon (.pkg)](https://github.com/tigu77/PathGrab/releases/download/v1.0.2/PathGrab-1.0.2-macOS-universal.pkg)**　 · 　**[Windows x64 (Setup.exe)](https://github.com/tigu77/PathGrab/releases/download/v1.0.2/PathGrab-1.0.2-Windows-x64-Setup.exe)**

![PathGrab demo showing the parent folder, copying the full file path and dragging a PDF into a message](media/pathgrab.gif)

Oben steht der Dateiname, darunter der übergeordnete Ordner. Die Schaltfläche rechts kopiert den vollständigen Pfad mit Dateinamen. Ein ✓ bestätigt die Kopie.

Bei einem automatischen Zeilenumbruch bleibt der Pfad zusammen. Echte Zeilenumbrüche trennen den Text.

1. Erlaube PathGrab auf dem Mac unter Systemeinstellungen → Datenschutz & Sicherheit → Bedienungshilfen den Zugriff. Unter Windows enthält Setup.exe bereits die .NET-Laufzeit.
2. Zeige auf einen vorhandenen Pfad und halte auf dem Mac ⌥ oder unter Windows Strg gedrückt. Prüfe den Namen und ziehe das Objekt in einen Ordner oder in den Anhangbereich.
3. Im Mac-Menü kannst du Taste, Klickaktion und Kopieren oder Verschieben wählen. Ein Klick zeigt das Objekt standardmäßig im Finder. Aktiviere unter Windows im Infobereich Allow moves und lasse Strg nach Beginn des Ziehens los, um Verschieben zuzulassen.

> Beim Verschieben ändert sich der Speicherort des Originals. Teste mit einer Kopie. Falls ⚠ bleibt, füge die App unter Bedienungshilfen erneut hinzu. Der Pfad muss existieren und die App muss den Text für Bedienungshilfen bereitstellen.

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
