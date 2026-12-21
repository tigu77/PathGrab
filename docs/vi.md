# PathGrab · Tiếng Việt

[English](../README.md) · [🌐](../README.md#languages) · [MIT](../LICENSE)

Kéo tệp và thư mục trực tiếp từ đường dẫn trong văn bản.

**[macOS 13+ · Intel & Apple Silicon (.pkg)](https://github.com/tigu77/PathGrab/releases/download/v1.0.2/PathGrab-1.0.2-macOS-universal.pkg)**　 · 　**[Windows x64 (Setup.exe)](https://github.com/tigu77/PathGrab/releases/download/v1.0.2/PathGrab-1.0.2-Windows-x64-Setup.exe)**

![PathGrab demo showing the parent folder, copying the full file path and dragging a PDF into a message](media/pathgrab.gif)

Tên tệp nằm trên thư mục cha. Nút bên phải sao chép đường dẫn đầy đủ gồm cả tên tệp. Dấu ✓ xác nhận đã sao chép.

Đường dẫn tự động xuống dòng theo chiều rộng cửa sổ vẫn được đọc liền mạch. Các dòng được ngắt bằng Enter vẫn tách biệt.

1. Trên Mac, cấp quyền cho PathGrab trong Cài đặt hệ thống → Quyền riêng tư & Bảo mật → Trợ năng. Trên Windows, chạy Setup.exe đã tích hợp .NET.
2. Đặt con trỏ lên đường dẫn có thật và giữ ⌥ trên Mac hoặc Ctrl trên Windows. Kiểm tra tên rồi kéo mục đó vào thư mục hoặc vùng đính kèm.
3. Trên Mac, chọn phím, thao tác khi bấm và chế độ sao chép hoặc di chuyển trong menu. Theo mặc định, thao tác bấm sẽ hiển thị mục trong Finder. Trên Windows, bật Allow moves ở khay hệ thống rồi thả Ctrl sau khi bắt đầu kéo để cho phép di chuyển.

> Di chuyển sẽ thay đổi vị trí của bản gốc. Hãy thử bằng một bản sao. Nếu vẫn thấy ⚠, hãy thêm lại ứng dụng trong Trợ năng. Đường dẫn phải tồn tại và ứng dụng phải cung cấp văn bản cho công cụ trợ năng.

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
