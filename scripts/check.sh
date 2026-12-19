#!/bin/sh
set -eu

sh scripts/test-package.sh
sh scripts/test-app-store-package.sh

sh scripts/format.sh --lint
SENTRIO_APP_STORE=1 scripts/with-preserved-package-resolution.sh \
    swift build --scratch-path .build-app-store-check
swift test
