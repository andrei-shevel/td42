# Build distribution artifacts for the mac app.
#
#   make dmg      — Release build + Todo.dmg with /Applications shortcut
#   make release  — Release build only
#   make clean    — remove build output and the dmg

# xcode-select on this machine points at CommandLineTools; route to Xcode.
DEVELOPER_DIR ?= /Applications/Xcode.app/Contents/Developer
export DEVELOPER_DIR

APP     := build/Release/Todo.app
STAGING := build/dmg-staging

.PHONY: dmg release clean

dmg: release
	rm -rf $(STAGING) Todo.dmg
	mkdir -p $(STAGING)
	cp -R $(APP) $(STAGING)/
	ln -s /Applications $(STAGING)/Applications
	hdiutil create -volname "Todo" -srcfolder $(STAGING) -ov -format UDZO Todo.dmg
	rm -rf $(STAGING)
	@echo "✓ Todo.dmg"

release:
	xcodebuild -project Todo.xcodeproj -target TodoMac -configuration Release build

clean:
	rm -rf build Todo.dmg
