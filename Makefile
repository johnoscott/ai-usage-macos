# AI Usage — menu bar app showing coding-agent usage & limits.
#   make dev    — debug build, assemble .app, relaunch
#   make build  — debug build only
#   make clean  — remove build artifacts

APP_NAME   := AI Usage
EXECUTABLE := AIUsage
BUNDLE     := build/$(APP_NAME).app

.PHONY: build dev run bundle clean

build:
	swift build

bundle: build
	rm -rf "$(BUNDLE)"
	mkdir -p "$(BUNDLE)/Contents/MacOS" "$(BUNDLE)/Contents/Resources"
	cp .build/debug/$(EXECUTABLE) "$(BUNDLE)/Contents/MacOS/$(EXECUTABLE)"
	cp Resources/Info.plist "$(BUNDLE)/Contents/Info.plist"
	codesign --force --sign - "$(BUNDLE)"

dev: bundle
	-pkill -x $(EXECUTABLE)
	@while pgrep -x $(EXECUTABLE) >/dev/null; do sleep 0.1; done
	open "$(BUNDLE)"

run: dev

clean:
	rm -rf .build build
