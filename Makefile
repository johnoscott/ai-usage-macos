# AI Usage — menu bar app showing coding-agent usage & limits.
#   make dev    — debug build, assemble .app, relaunch
#   make build  — debug build only
#   make test   — run the unit tests
#   make clean  — remove build artifacts
#   make docs          — build the manual site (manual/*.md → docs/, which GitHub Pages serves)
#   make docs-preview  — serve docs/ at http://127.0.0.1:8000/ai-usage-macos/ the way Pages does
#   make docs-check    — rebuild and fail if docs/ changed (a hand edit, or a forgotten make docs)
#   make docs-shots    — redraw the manual's screenshots (manual/images) from the app's real views

APP_NAME   := AI Usage
EXECUTABLE := AIUsage
BUNDLE     := build/$(APP_NAME).app

.PHONY: build test dev run bundle clean docs docs-preview docs-check docs-shots

build:
	swift build

test:
	swift test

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

docs:
	python3 tools/docs-build.py
	tools/stamp.sh

docs-shots: build
	.build/debug/$(EXECUTABLE) --doc-shots manual/images

docs-preview:
	python3 tools/docs-serve.py

docs-check: docs
	@git diff --exit-code --stat -- docs/ || { echo "docs/ is out of date: run make docs and commit it"; exit 1; }
	@test -z "$$(git ls-files --others --exclude-standard docs/)" || { echo "docs/ has new files: commit them"; exit 1; }
