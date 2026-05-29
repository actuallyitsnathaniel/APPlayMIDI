APP         = APPlayMIDI
BUNDLE      = $(APP).app
SRCDIR      = APPlayMIDI
MACOSDIR    = $(BUNDLE)/Contents/MacOS
RESDIR      = $(BUNDLE)/Contents/Resources

BUNDLE_ID   = bensoft.APPlayMIDI
VERSION     = 1.15
BUILD       = 90
MIN_MACOS   = 12.0
ARCH        = arm64

SWIFTC      = swiftc
SWIFT_FLAGS = -parse-as-library \
              -target $(ARCH)-apple-macosx$(MIN_MACOS) \
              -framework Cocoa \
              -framework AVFoundation \
              -framework AVKit \
              -swift-version 5

SOURCES     = $(SRCDIR)/AppDelegate.swift \
              $(SRCDIR)/Document.swift \
              $(SRCDIR)/WindowController.swift \
              $(SRCDIR)/ViewController.swift

.PHONY: build run clean

build: $(BUNDLE)

$(BUNDLE): $(SOURCES) $(SRCDIR)/Info.plist
	@echo "→ Assembling bundle structure"
	@mkdir -p $(MACOSDIR) $(RESDIR)

	@echo "→ Compiling Swift sources"
	$(SWIFTC) $(SWIFT_FLAGS) $(SOURCES) -o $(MACOSDIR)/$(APP)

	@echo "→ Writing Info.plist"
	@sed \
		-e 's/$$(EXECUTABLE_NAME)/$(APP)/g' \
		-e 's/$$(PRODUCT_BUNDLE_IDENTIFIER)/$(BUNDLE_ID)/g' \
		-e 's/$$(PRODUCT_NAME)/$(APP)/g' \
		-e 's/$$(PRODUCT_MODULE_NAME)/$(APP)/g' \
		-e 's/$$(MARKETING_VERSION)/$(VERSION)/g' \
		-e 's/$$(CURRENT_PROJECT_VERSION)/$(BUILD)/g' \
		-e 's/$$(DEVELOPMENT_LANGUAGE)/en/g' \
		-e 's/$$(MACOSX_DEPLOYMENT_TARGET)/$(MIN_MACOS)/g' \
		$(SRCDIR)/Info.plist > $(BUNDLE)/Contents/Info.plist

	@echo "→ Ad-hoc signing"
	@codesign --sign - --force --deep $(BUNDLE)

	@echo "✓ Built $(BUNDLE)"

run: build
	@$(BUNDLE)/Contents/MacOS/$(APP) &

clean:
	@rm -rf $(BUNDLE)
	@echo "✓ Cleaned"
