# PathGrab · Español

[English](../README.md) · [🌐](../README.md#languages) · [MIT](../LICENSE)

Arrastra archivos y carpetas directamente desde una ruta escrita.

**[macOS 13+ · Intel & Apple Silicon (.pkg)](https://github.com/tigu77/PathGrab/releases/download/v1.0.1/PathGrab-1.0.1-macOS-universal.pkg)**　 · 　**[Windows x64 (Setup.exe)](https://github.com/tigu77/PathGrab/releases/download/v1.0.1/PathGrab-1.0.1-Windows-x64-Setup.exe)**

![PathGrab demo showing the parent folder, copying the full file path and dragging a PDF into a message](media/pathgrab.gif)

El nombre aparece encima de la carpeta principal. El botón de la derecha copia la ruta completa, incluido el nombre. Una marca ✓ confirma la copia.

PathGrab reconoce las rutas que se ajustan al ancho de la ventana y respeta los saltos de línea reales.

1. En Mac, permite el acceso de PathGrab en Ajustes del Sistema → Privacidad y seguridad → Accesibilidad. En Windows, ejecuta Setup.exe con .NET incluido.
2. Sitúa el puntero sobre una ruta existente y mantén pulsada ⌥ en Mac o Ctrl en Windows. Comprueba el nombre y arrástralo a una carpeta o al área de adjuntos.
3. En Mac, el menú permite elegir la tecla, la acción del clic y si se copia o se mueve. El clic muestra el elemento en Finder de forma predeterminada. En Windows, activa Allow moves en la bandeja y suelta Ctrl al empezar a arrastrar para permitir el traslado.

> Mover cambia la ubicación del original. Prueba con una copia. Si sigue apareciendo ⚠, vuelve a añadir la aplicación en Accesibilidad. La ruta debe existir y la aplicación debe exponer el texto a las herramientas de accesibilidad.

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
