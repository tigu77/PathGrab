APP = build/PathGrab.app
SWIFT = swiftc -module-cache-path build/cache
.PHONY: mac test
mac:
	mkdir -p $(APP)/Contents/MacOS
	cp mac/Info.plist $(APP)/Contents/
	MACOSX_DEPLOYMENT_TARGET=13.0 $(SWIFT) -O mac/*.swift -o $(APP)/Contents/MacOS/PathGrab
	codesign --force --sign - $(APP)
	codesign --verify --strict $(APP)
test:
	mkdir -p build
	$(SWIFT) mac/Path.swift tests/main.swift -o build/tests
	build/tests
