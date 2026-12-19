# PathGrab · Türkçe

[English](../README.md) · [🌐](../README.md#languages) · [MIT](../LICENSE)

Dosya ve klasörleri metindeki yollarından doğrudan sürükleyin.

**[macOS 13+ · Intel & Apple Silicon (.pkg)](https://github.com/tigu77/PathGrab/releases/download/v1.0.1/PathGrab-1.0.1-macOS-universal.pkg)**　 · 　**[Windows x64 (Setup.exe)](https://github.com/tigu77/PathGrab/releases/download/v1.0.1/PathGrab-1.0.1-Windows-x64-Setup.exe)**

![PathGrab demo showing the parent folder, copying the full file path and dragging a PDF into a message](media/pathgrab.gif)

Üstte dosya adı, altta üst klasör görünür. Sağdaki düğme dosya adıyla birlikte tam yolu kopyalar. ✓ kopyalandığını gösterir.

Pencere genişliği nedeniyle alt satıra taşan yollar tek parça olarak okunur. Gerçek satır sonları korunur.

1. Mac’te Sistem Ayarları → Gizlilik ve Güvenlik → Erişilebilirlik bölümünde PathGrab’e izin verin. Windows’ta .NET içeren Setup.exe dosyasını çalıştırın.
2. İşaretçiyi mevcut bir yolun üzerine getirin ve Mac’te ⌥, Windows’ta Ctrl tuşunu basılı tutun. Adı kontrol edin ve öğeyi bir klasöre veya ek alanına sürükleyin.
3. Mac menüsünden tuşu, tıklama eylemini ve kopyalama veya taşıma seçeneğini belirleyin. Tıklama varsayılan olarak öğeyi Finder’da gösterir. Windows’ta taşımaya izin vermek için sistem tepsisinden Allow moves seçeneğini açın ve sürüklemeye başladıktan sonra Ctrl tuşunu bırakın.

> Taşıma, asıl dosyanın konumunu değiştirir. Önce bir kopyayla deneyin. ⚠ kalırsa uygulamayı Erişilebilirlik bölümüne yeniden ekleyin. Yol mevcut olmalı ve uygulama metni erişilebilirlik araçlarına sunmalıdır.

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
