# PathGrab · العربية

[English](../README.md) · [🌐](../README.md#languages) · [MIT](../LICENSE)

اسحب الملفات والمجلدات مباشرة من مساراتها المكتوبة في النص.

**[macOS 13+ · Intel & Apple Silicon (.pkg)](https://github.com/tigu77/PathGrab/releases/download/v1.0.2/PathGrab-1.0.2-macOS-universal.pkg)**　 · 　**[Windows x64 (Setup.exe)](https://github.com/tigu77/PathGrab/releases/download/v1.0.2/PathGrab-1.0.2-Windows-x64-Setup.exe)**

![PathGrab demo showing the parent folder, copying the full file path and dragging a PDF into a message](media/pathgrab.gif)

يظهر اسم الملف فوق المجلد الأب. ينسخ الزر الأيمن المسار الكامل مع اسم الملف وتظهر علامة ✓ للتأكيد.

يقرأ التطبيق المسار الذي يلتف تلقائيًا بسبب عرض النافذة ويحافظ على فواصل الأسطر الفعلية.

1. على Mac، اسمح لتطبيق PathGrab بالوصول من إعدادات النظام ← الخصوصية والأمان ← تسهيلات الاستخدام. على Windows شغّل Setup.exe المتضمن بيئة .NET.
2. ضع المؤشر فوق مسار موجود واضغط باستمرار على ⌥ في Mac أو Ctrl في Windows. تحقّق من الاسم ثم اسحب العنصر إلى مجلد أو إلى منطقة المرفقات.
3. في قائمة Mac يمكنك اختيار المفتاح وإجراء النقر والنسخ أو النقل. يعرض النقر العنصر في Finder افتراضيًا. للسماح بالنقل في Windows، فعّل Allow moves من منطقة الإعلام ثم اترك Ctrl بعد بدء السحب.

> يغيّر النقل مكان الملف الأصلي، لذا جرّب باستخدام نسخة. إذا بقي الرمز ⚠ فأعد إضافة التطبيق إلى تسهيلات الاستخدام. يجب أن يكون المسار موجودًا وأن يتيح التطبيق النص لأدوات تسهيلات الاستخدام.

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
