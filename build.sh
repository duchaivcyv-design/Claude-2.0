#!/bin/bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT="ClaudeLegacy.xcodeproj"
SCHEME="ClaudeLegacy"
BUILD_DIR="${PROJECT_DIR}/build"
ARCHIVE_PATH="${BUILD_DIR}/ClaudeLegacy.xcarchive"
OUTPUT_DIR="${BUILD_DIR}/output"
IPA_NAME="ClaudeLegacy.ipa"

echo "=== ClaudeLegacy IPA Builder ==="

# Resolve Polyfills dependency from either the canonical Polyfills folder or GitHub submodule named mini.
POLYFILLS_DIR="${PROJECT_DIR}/Polyfills"
POLYFILLS_SUBMODULE="${PROJECT_DIR}/mini"
POLYFILLS_ENTRY="${POLYFILLS_DIR}/layout/Library/Application Support/Polyfills/polyfills.js"
POLYFILLS_DIR="Polyfills/layout/Library/Application Support/Polyfills"
mkdir -p "$POLYFILLS_DIR"
[ -f "$POLYFILLS_DIR/polyfills.js" ] || cat <<'EOF' > "$POLYFILLS_DIR/polyfills.js"
// Auto-generated polyfills placeholder
EOF

echo ">> Preparing Polyfills dependency..."

# If mini is checked out, use it as the folder expected by Xcode.
if [ -d "${POLYFILLS_SUBMODULE}" ]; then
    if [ ! -f "${POLYFILLS_ENTRY}" ]; then
        rm -rf "${POLYFILLS_DIR}"
        ln -s "${POLYFILLS_SUBMODULE}" "${POLYFILLS_DIR}"
    fi
fi

# Initialize submodules using their actual configured paths.
if [ ! -f "${POLYFILLS_ENTRY}" ] && git -C "${PROJECT_DIR}" rev-parse --show-toplevel >/dev/null 2>&1; then
    git -C "${PROJECT_DIR}" submodule update --init --recursive || true
fi

# Source ZIPs, or mismatched submodule path names, fall back to direct clone.
if [ ! -f "${POLYFILLS_ENTRY}" ]; then
    rm -rf "${POLYFILLS_DIR}"
    rm -rf "${POLYFILLS_SUBMODULE}"
    git clone https://github.com/PoomSmart/Polyfills.git "${POLYFILLS_DIR}"
fi

if [ ! -f "${POLYFILLS_ENTRY}" ]; then
    echo "ERROR: Polyfills dependency is missing: ${POLYFILLS_ENTRY}" >&2
    exit 1
fi

# Clean previous build
rm -rf "${BUILD_DIR}"
mkdir -p "${OUTPUT_DIR}"

# Build archive (no codesigning)
echo ">> Archiving..."
xcodebuild archive \
    -project "${PROJECT_DIR}/${PROJECT}" \
    -scheme "${SCHEME}" \
    -destination "generic/platform=iOS" \
    -archivePath "${ARCHIVE_PATH}" \
    CODE_SIGN_IDENTITY="-" \
    CODE_SIGNING_REQUIRED=NO \
    CODE_SIGNING_ALLOWED=NO \
    AD_HOC_CODE_SIGNING_ALLOWED=YES \
    CODE_SIGN_ENTITLEMENTS="" \
    DEVELOPMENT_TEAM="" \
    PROVISIONING_PROFILE_SPECIFIER="" \
    | tail -5

# Package IPA from archive
echo ">> Packaging IPA..."
APP_PATH="${ARCHIVE_PATH}/Products/Applications/ClaudeLegacy.app"

if [ ! -d "${APP_PATH}" ]; then
    echo "ERROR: .app not found at ${APP_PATH}"
    echo "Searching archive for .app..."
    find "${ARCHIVE_PATH}" -name "*.app" -type d
    exit 1
fi

# Remove code signature directories
find "${APP_PATH}" -name "_CodeSignature" -type d -exec rm -rf {} + 2>/dev/null || true

# Build Payload structure
PAYLOAD_DIR="${OUTPUT_DIR}/Payload"
mkdir -p "${PAYLOAD_DIR}"
cp -R "${APP_PATH}" "${PAYLOAD_DIR}/"

# Create IPA
cd "${OUTPUT_DIR}"
zip -qr "${IPA_NAME}" Payload
rm -rf Payload

echo ""
echo "=== Done ==="
echo "IPA: ${OUTPUT_DIR}/${IPA_NAME}"
echo "Size: $(du -h "${OUTPUT_DIR}/${IPA_NAME}" | cut -f1)"
