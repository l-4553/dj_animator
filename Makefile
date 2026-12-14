.PHONY: build app run debug test clean

build:
	swift build

app:
	./scripts/bundle.sh

run: app
	open build/DJVis.app

debug:
	CONFIG=debug ./scripts/bundle.sh && ./build/DJVis.app/Contents/MacOS/DJVis

# Command Line Tools ship the swift-testing macro plugin in a subdirectory SwiftPM doesn't search.
TESTING_PLUGINS := $(shell xcode-select -p)/usr/lib/swift/host/plugins/testing

test:
	swift test $(if $(wildcard $(TESTING_PLUGINS)),-Xswiftc -plugin-path -Xswiftc $(TESTING_PLUGINS))

clean:
	rm -rf .build build
