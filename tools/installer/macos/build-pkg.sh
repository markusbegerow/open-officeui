#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
SITE="$ROOT/site"
OUTPUT="$ROOT/dist/installers"

cd "$ROOT"

VERSION="$(node -p "require('./package.json').version")"

if [[ "$(uname -s)" != "Darwin" ]]; then
    echo "This script must run on macOS."
    exit 1
fi

if [[ ! -d "$SITE/manifests" ]]; then
    echo "Production manifests not found."
    echo "Run npm run build:site first."
    exit 1
fi

STAGING="$(mktemp -d)"
trap 'rm -rf "$STAGING"' EXIT

mkdir -p "$STAGING/manifests"
mkdir -p "$STAGING/licenses"
mkdir -p "$OUTPUT"

# Production Office add-in manifests
for APP in word excel outlook powerpoint; do
    install -m 644 \
        "$SITE/manifests/${APP}.manifest.xml" \
        "$STAGING/manifests/${APP}.manifest.xml"
done

# Project license and third-party notices
install -m 644 \
    "$SITE/LICENSE" \
    "$STAGING/licenses/LICENSE"

install -m 644 \
    "$SITE/THIRD_PARTY_NOTICES.md" \
    "$STAGING/licenses/THIRD_PARTY_NOTICES.md"

# Installation and security guide
install -m 644 \
    "$ROOT/tools/installer/INSTALL.txt" \
    "$STAGING/INSTALL.txt"

# Build native macOS installer
pkgbuild \
    --root "$STAGING" \
    --identifier de.markus-begerow.open-officeui \
    --version "$VERSION" \
    --install-location "/Library/Application Support/Open OfficeUI" \
    --ownership recommended \
    "$OUTPUT/Open-OfficeUI-${VERSION}-macos.pkg"

echo "Installer successfully created:"
echo "$OUTPUT/Open-OfficeUI-${VERSION}-macos.pkg"
