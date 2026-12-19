# PathGrab · हिन्दी

[English](../README.md) · [🌐](../README.md#languages) · [MIT](../LICENSE)

टेक्स्ट में लिखे पथ से सीधे फ़ाइल या फ़ोल्डर खींचें।

**[macOS 13+ · Intel & Apple Silicon (.pkg)](https://github.com/tigu77/PathGrab/releases/download/v1.0.1/PathGrab-1.0.1-macOS-universal.pkg)**　 · 　**[Windows x64 (Setup.exe)](https://github.com/tigu77/PathGrab/releases/download/v1.0.1/PathGrab-1.0.1-Windows-x64-Setup.exe)**

![PathGrab demo showing the parent folder, copying the full file path and dragging a PDF into a message](media/pathgrab.gif)

ऊपर फ़ाइल का नाम और नीचे उसका फ़ोल्डर दिखता है। दाएँ बटन से नाम सहित पूरा पथ कॉपी होता है और पुष्टि के लिए ✓ दिखता है।

विंडो की चौड़ाई के कारण अगली पंक्ति में दिखने वाला पथ एक साथ पढ़ा जाता है। अलग से डाले गए पंक्ति विराम बनाए रखे जाते हैं।

1. Mac पर System Settings → Privacy & Security → Accessibility में PathGrab को अनुमति दें। Windows पर Setup.exe चलाएँ। इसमें .NET शामिल है।
2. किसी मौजूदा पथ पर पॉइंटर रखें और Mac पर ⌥ या Windows पर Ctrl दबाए रखें। नाम जाँचें और फ़ाइल को किसी फ़ोल्डर या अटैचमेंट क्षेत्र में खींचें।
3. Mac के मेनू में कुंजी, क्लिक की क्रिया और कॉपी या स्थानांतरण का विकल्प चुनें। सामान्य रूप से क्लिक करने पर फ़ाइल Finder में दिखती है। Windows पर स्थानांतरण के लिए ट्रे में Allow moves चालू करें और खींचना शुरू करने के बाद Ctrl छोड़ें।

> स्थानांतरण से मूल फ़ाइल की जगह बदलती है। पहले एक कॉपी पर आज़माएँ। अगर ⚠ बना रहे तो Accessibility में ऐप को फिर से जोड़ें। पथ मौजूद होना चाहिए और ऐप को टेक्स्ट सुलभता सुविधाओं को उपलब्ध कराना होगा।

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
