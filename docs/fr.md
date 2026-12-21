# PathGrab · Français

[English](../README.md) · [🌐](../README.md#languages) · [MIT](../LICENSE)

Faites glisser un fichier ou un dossier directement depuis son chemin dans un texte.

**[macOS 13+ · Intel & Apple Silicon (.pkg)](https://github.com/tigu77/PathGrab/releases/download/v1.0.2/PathGrab-1.0.2-macOS-universal.pkg)**　 · 　**[Windows x64 (Setup.exe)](https://github.com/tigu77/PathGrab/releases/download/v1.0.2/PathGrab-1.0.2-Windows-x64-Setup.exe)**

![PathGrab demo showing the parent folder, copying the full file path and dragging a PDF into a message](media/pathgrab.gif)

Le nom apparaît au-dessus du dossier parent. Le bouton à droite copie le chemin complet, nom inclus. Une coche ✓ confirme la copie.

PathGrab reconnaît les chemins renvoyés automatiquement à la ligne et respecte les sauts de ligne explicites.

1. Sur Mac, autorisez PathGrab dans Réglages Système → Confidentialité et sécurité → Accessibilité. Sous Windows, lancez Setup.exe qui inclut .NET.
2. Survolez un chemin existant et maintenez ⌥ sur Mac ou Ctrl sous Windows. Vérifiez le nom puis faites-le glisser vers un dossier ou une zone de pièces jointes.
3. Sur Mac, le menu permet de choisir la touche, l’action du clic et la copie ou le déplacement. Par défaut, un clic affiche l’élément dans le Finder. Sous Windows, activez Allow moves dans la zone de notification puis relâchez Ctrl une fois le glissement commencé pour autoriser le déplacement.

> Un déplacement change l’emplacement de l’original. Testez avec une copie. Si ⚠ persiste, ajoutez à nouveau l’application dans Accessibilité. Le chemin doit exister et le texte doit être accessible aux outils d’assistance.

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
