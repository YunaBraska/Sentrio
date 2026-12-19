.PHONY: build test run check package

build:
	swift build --product Sentrio

test:
	swift test

run:
	swift run Sentrio

check:
	sh scripts/check.sh

package:
	SENTRIO_DISTRIBUTION=direct MACOS_DIST_DIR=dist MACOS_SIGNING_IDENTITY=- MACOS_NOTARY_PROFILE= MACOS_UPDATE_PRIVATE_KEY= MACOS_UPDATE_PUBLIC_KEY= \
		sh scripts/package.sh "$$(date -u +%Y.%m.%d | sed 's/\.0/./g')"
