import Foundation

enum UI {
    // Only the first language matters, even if Korean appears later in the list.
    static func usesKorean(_ preferred: [String]) -> Bool {
        guard let first = preferred.first else { return false }
        return Locale(identifier: first).language.languageCode?.identifier == "ko"
    }
    private static let korean = usesKorean(Locale.preferredLanguages)
    private static func text(_ english: String, _ koreanText: String) -> String {
        korean ? koreanText : english
    }

    static let shortcutHint = text("Press your shortcut, then press Return to save. Modifiers alone work too. Esc cancels.", "원하는 키를 함께 누르고 Return으로 저장하세요. 보조 키만 눌러도 됩니다. Esc로 취소할 수 있습니다.")
    static let needModifier = text("Include a modifier key", "보조 키를 함께 누르세요")
    static let unsupported = text("Try another key", "다른 키를 눌러 주세요")
    static let conflict = text("Shortcut unavailable. Try another combination.", "등록할 수 없는 조합입니다. 다른 조합을 눌러 주세요.")
    static let resetShortcut = text("Restore default (Option)", "기본값으로 초기화 (Option)")
    static let save = text("Save", "저장")
    static let cancel = text("Cancel", "취소")
    static let activation = text("Activation key", "활성화 키")
    static let click = text("Click", "클릭")
    static let drag = text("Drag", "드래그")
    static let reveal = text("Show in Finder", "Finder에서 보기")
    static let open = text("Open", "바로 열기")
    static let copyPath = text("Copy path", "경로 복사")
    static let copy = text("Copy", "복사")
    static let move = text("Move", "이동")
    static let full = text("Copy full path including filename", "파일명 포함 전체 경로 복사")
    static let moving = text("Move  ·  ", "이동  ·  ")
    static let copied = text("Copied", "복사됨")
    static let login = text("Start at login", "로그인 시 자동 실행")
    static let approve = text("Start at login (Allow in System Settings…)", "로그인 시 자동 실행 (시스템 설정에서 허용…)")
    static let loginError = text("Could not change the login setting", "로그인 시 자동 실행 설정을 변경할 수 없습니다")
    static let ok = text("OK", "확인")
    static let items = text("Open Login Items", "로그인 항목 열기")
    static let access = text("Accessibility settings…", "손쉬운 사용 권한 설정…")
    static let ocr = text("Screen text recognition (OCR)", "화면 문자 인식 (OCR)")
    static let ocrTip = text(
        "When normal lookup fails, PathGrab captures a small area around the pointer. Images stay on this Mac and are never saved or sent.",
        "일반 인식 실패 시에만 포인터 주변을 캡처합니다. 이미지는 이 Mac에서만 처리하며 저장하거나 전송하지 않습니다.")
    static let quit = text("Quit PathGrab", "PathGrab 종료")
    static let why = text("Why PathGrab requests access", "PathGrab이 권한을 요청하는 이유")
    static let required = text(
        "Accessibility · Required\nWhen you hold the activation key, PathGrab reads the text under the pointer to find the corresponding file or folder.",
        "손쉬운 사용 · 필수\n활성화 키를 누르면 포인터 아래의 글자를 읽어 실제 파일이나 폴더를 찾습니다.")
    static let optional = text(
        "Screen Recording · Optional\nOnly when normal lookup fails, PathGrab captures a small area around the pointer to recognize text (OCR).",
        "화면 기록 · 선택\n일반 방식으로 경로를 찾지 못할 때만 포인터 주변의 좁은 영역을 캡처해 글자를 읽습니다(OCR).")
    static let privacy = text(
        "Images are processed in memory on this Mac. PathGrab never records video or audio, saves images or sends them anywhere.",
        "이미지는 이 Mac의 메모리에서만 처리합니다. 화면이나 소리를 녹화하거나, 이미지를 저장하거나 전송하지 않습니다.")
    static let proceed = text("Continue", "권한 설정 계속")
    static let skip = text("Continue without OCR", "OCR 없이 계속")
    static let needsOCR = text("Screen text recognition (permission required)", "화면 문자 인식 (권한 필요)")
    static let needsAccess = text(" · Accessibility access required", " · 손쉬운 사용 권한이 필요합니다")
}
