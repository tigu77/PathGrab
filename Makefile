SIGN_IDENTITY ?= -
-include Signing.local.mk
APP = build/PathGrab.app
SWIFT = swiftc -module-cache-path build/cache
.PHONY: mac test
mac: build/PathGrab.icns
	mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Resources
	cp build/PathGrab.icns build/MenuTemplate*.png $(APP)/Contents/Resources/
	cp mac/Info.plist $(APP)/Contents/
	$(SWIFT) -target arm64-apple-macosx13.0 -O mac/*.swift -o build/PathGrab-arm64
	$(SWIFT) -target x86_64-apple-macosx13.0 -O mac/*.swift -o build/PathGrab-x86_64
	lipo -create build/PathGrab-arm64 build/PathGrab-x86_64 -output $(APP)/Contents/MacOS/PathGrab
	sh tools/sign-mac.sh "$(APP)" "$(SIGN_IDENTITY)"
	sh tools/check-mac.sh "$(APP)"
test:
	mkdir -p build
	$(SWIFT) mac/Path.swift tests/main.swift -o build/tests
	build/tests

build/PathGrab.icns: tools/Icons.swift
	mkdir -p build/PathGrab.iconset
	swift -module-cache-path build/cache tools/Icons.swift
	iconutil -c icns build/PathGrab.iconset

.PHONY: test-ocr
test-ocr:
	mkdir -p build
	$(SWIFT) mac/Path.swift mac/ScreenText.swift tests/ocr/main.swift -o build/ocrtest
	build/ocrtest

.PHONY: test-ui
test-ui:
	mkdir -p build
	$(SWIFT) mac/UI.swift mac/GrabView.swift mac/Preferences.swift mac/Shortcut.swift mac/Path.swift tests/popup/main.swift -o build/uitest
	build/uitest -AppleLanguages '(ko-KR,en)' --expect-ko
	build/uitest -AppleLanguages '(en-US,ko)'
	build/uitest -AppleLanguages '(ja-JP,ko)'

.PHONY: update-signer
update-signer:
	mkdir -p build
	$(SWIFT) tools/SignUpdates.swift -o build/SignUpdates
	codesign --force --sign "$(SIGN_IDENTITY)" --identifier org.pathgrab.update-signer build/SignUpdates

.PHONY: test-update
test-update:
	mkdir -p build
	$(SWIFT) mac/UI.swift mac/Updates.swift tests/update/main.swift -o build/update-test
	build/update-test

.PHONY: sign-updates
sign-updates: update-signer
	test -n "$(RELEASE_DIR)"
	(cd "$(RELEASE_DIR)" && shasum -a 256 -c SHA256SUMS.txt)
	@pub=$$(build/SignUpdates "$(RELEASE_DIR)/SHA256SUMS.txt") && test -n "$$pub" && grep -Fq "$$pub" mac/Updates.swift && grep -Fq "$$pub" windows/Updates.cs
