# AI Usage — menu bar app showing coding-agent usage & limits.
#   make dev    — debug build, assemble .app, relaunch
#   make build  — debug build only
#   make test   — run the unit tests
#   make clean  — remove build artifacts
#   make docs          — build the manual site (manual/*.md → docs/, which GitHub Pages serves)
#   make docs-preview  — serve docs/ at http://127.0.0.1:8000/ai-usage-macos/ the way Pages does
#   make docs-check    — rebuild and fail if docs/ changed (a hand edit, or a forgotten make docs)
#   make docs-shots    — redraw the manual's screenshots (manual/images) from the app's real views
#   make release       — universal release build, Developer ID signed (hardened runtime), notarized,
#                        stapled, and packaged as a signed, notarized, stapled DMG in build/release/
#
# Notarizing needs a notarytool credentials profile in the login Keychain (made once, never in the repo):
#   xcrun notarytool store-credentials "<profile>" --apple-id <id> --team-id <team> --password <app-specific>
# then `make release NOTARY_PROFILE=<profile>` (the default is below).

APP_NAME   := AI Usage
EXECUTABLE := AIUsage
BUNDLE     := build/$(APP_NAME).app

.PHONY: build test dev run bundle clean docs docs-preview docs-check docs-shots \
        release release-build release-bundle release-sign release-notarize release-dmg release-verify

VERSION        := $(shell /usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Resources/Info.plist)
DEVELOPER_ID   ?= Developer ID Application: ROUNDRECT PTY LTD
NOTARY_PROFILE ?= Deckosaurus
REL_DIR        := build/release
REL_BUNDLE     := $(REL_DIR)/$(APP_NAME).app
REL_DMG        := $(REL_DIR)/AI-Usage-$(VERSION).dmg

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

# ── Release: universal build → sign → notarize → staple → DMG ──────────────────────────────────────

release: release-dmg release-verify
	@echo "Release ready: $(REL_DMG)"

release-build:
	swift build -c release --arch arm64 --arch x86_64

release-bundle: release-build
	rm -rf "$(REL_DIR)"
	mkdir -p "$(REL_BUNDLE)/Contents/MacOS" "$(REL_BUNDLE)/Contents/Resources"
	cp "$$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/$(EXECUTABLE)" "$(REL_BUNDLE)/Contents/MacOS/$(EXECUTABLE)"
	cp Resources/Info.plist "$(REL_BUNDLE)/Contents/Info.plist"

release-sign: release-bundle
	codesign --force --options runtime --timestamp --sign "$(DEVELOPER_ID)" "$(REL_BUNDLE)"
	codesign --verify --strict --verbose=2 "$(REL_BUNDLE)"

release-notarize: release-sign
	ditto -c -k --keepParent "$(REL_BUNDLE)" "$(REL_DIR)/notarize.zip"
	xcrun notarytool submit "$(REL_DIR)/notarize.zip" --keychain-profile "$(NOTARY_PROFILE)" --wait
	rm -f "$(REL_DIR)/notarize.zip"
	xcrun stapler staple "$(REL_BUNDLE)"

release-dmg: release-notarize
	rm -rf "$(REL_DIR)/dmg" "$(REL_DMG)"
	mkdir -p "$(REL_DIR)/dmg"
	ditto "$(REL_BUNDLE)" "$(REL_DIR)/dmg/$(APP_NAME).app"
	ln -s /Applications "$(REL_DIR)/dmg/Applications"
	hdiutil create -volname "$(APP_NAME) $(VERSION)" -srcfolder "$(REL_DIR)/dmg" -ov -format UDZO "$(REL_DMG)"
	rm -rf "$(REL_DIR)/dmg"
	codesign --force --timestamp --sign "$(DEVELOPER_ID)" "$(REL_DMG)"
	xcrun notarytool submit "$(REL_DMG)" --keychain-profile "$(NOTARY_PROFILE)" --wait
	xcrun stapler staple "$(REL_DMG)"

release-verify:
	lipo -archs "$(REL_BUNDLE)/Contents/MacOS/$(EXECUTABLE)"
	xcrun stapler validate "$(REL_BUNDLE)"
	xcrun stapler validate "$(REL_DMG)"
	spctl --assess --type execute --verbose=2 "$(REL_BUNDLE)"
	spctl --assess --type open --context context:primary-signature --verbose=2 "$(REL_DMG)"
	shasum -a 256 "$(REL_DMG)"
