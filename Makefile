APP := .build/MacSweep.app
CONTENTS := $(APP)/Contents
TARGET := -target $(shell uname -m)-apple-macosx13.0
.PHONY: build run test
build:
	mkdir -p $(CONTENTS)/MacOS $(CONTENTS)/Resources
	cp Resources/Info.plist $(CONTENTS)/
	xcrun swiftc $(TARGET) Sources/*.swift -o $(CONTENTS)/MacOS/MacSweep
	xcrun swift Resources/icon.swift
	codesign --force --sign - $(APP)
run: build
	open $(APP)
test:
	mkdir -p .build
	xcrun swiftc $(TARGET) Sources/Scanner.swift Tests/main.swift -o .build/check
	.build/check

.PHONY: package
package: build test
	codesign --verify --deep --strict $(APP)
	cd .build && zip -X -r -q -FS MacSweep-0.1.0-$$(uname -m).zip MacSweep.app
	cd .build && shasum -a 256 MacSweep-0.1.0-$$(uname -m).zip
