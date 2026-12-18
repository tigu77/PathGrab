using System.Globalization;

internal static class Language
{
    // Read the UI language, independent of the region used for dates and numbers.
    internal static string Text(string english, string korean) =>
        CultureInfo.CurrentUICulture.TwoLetterISOLanguageName == "ko" ? korean : english;

    internal static string StartAtLogin => Text("Start at login", "로그인 시 자동 실행");
    internal static string Ocr => Text("Screen text recognition (OCR)", "화면 문자 인식 (OCR)");
    internal static string CopyPath => Text("Copy full path", "전체 경로 복사");
}
