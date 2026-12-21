# PathGrab · Bahasa Indonesia

[English](../README.md) · [🌐](../README.md#languages) · [MIT](../LICENSE)

Seret berkas dan folder langsung dari jalur yang tertulis di dalam teks.

**[macOS 13+ · Intel & Apple Silicon (.pkg)](https://github.com/tigu77/PathGrab/releases/download/v1.0.2/PathGrab-1.0.2-macOS-universal.pkg)**　 · 　**[Windows x64 (Setup.exe)](https://github.com/tigu77/PathGrab/releases/download/v1.0.2/PathGrab-1.0.2-Windows-x64-Setup.exe)**

![PathGrab demo showing the parent folder, copying the full file path and dragging a PDF into a message](media/pathgrab.gif)

Nama berkas tampil di atas folder induk. Tombol di kanan menyalin jalur lengkap beserta nama berkas. Tanda ✓ mengonfirmasi penyalinan.

Jalur yang terbungkus otomatis karena lebar jendela dibaca sebagai satu kesatuan. Baris yang dipisahkan dengan Enter tetap terpisah.

1. Di Mac, izinkan PathGrab di Pengaturan Sistem → Privasi & Keamanan → Aksesibilitas. Di Windows, jalankan Setup.exe yang sudah menyertakan .NET.
2. Arahkan penunjuk ke jalur yang ada lalu tahan ⌥ di Mac atau Ctrl di Windows. Periksa namanya dan seret ke folder atau area lampiran.
3. Di menu Mac, pilih tombol, tindakan klik, serta opsi salin atau pindah. Secara bawaan, klik menampilkan item di Finder. Di Windows, aktifkan Allow moves di area notifikasi dan lepaskan Ctrl setelah mulai menyeret untuk mengizinkan pemindahan.

> Pemindahan mengubah lokasi berkas asli. Uji dengan salinan. Jika ⚠ tetap muncul, tambahkan kembali aplikasi di Aksesibilitas. Jalur harus ada dan aplikasi harus menyediakan teks untuk alat aksesibilitas.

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
