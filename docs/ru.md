# PathGrab · Русский

[English](../README.md) · [🌐](../README.md#languages) · [MIT](../LICENSE)

Перетаскивайте файлы и папки прямо из текста с путём к ним.

1. На Mac разрешите доступ для PathGrab в разделе «Системные настройки → Конфиденциальность и безопасность → Универсальный доступ». В Windows установите .NET 10 Desktop Runtime и запустите PathGrab.exe.
2. Наведите указатель на существующий путь и удерживайте ⌥ на Mac или Ctrl в Windows. Проверьте имя и перетащите объект в папку или область вложений.
3. В меню на Mac можно выбрать клавишу, действие по щелчку и режим копирования или перемещения. По умолчанию щелчок показывает объект в Finder. В Windows включите Allow moves в области уведомлений и отпустите Ctrl после начала перетаскивания, чтобы разрешить перемещение.

> При перемещении меняется расположение оригинала. Для проверки используйте копию. Если ⚠ не исчезает, заново добавьте программу в «Универсальный доступ». Путь должен существовать, а приложение должно предоставлять текст средствам универсального доступа.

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
