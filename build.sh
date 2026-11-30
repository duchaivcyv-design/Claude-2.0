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

# Init the Polyfills dependency. The repository may expose this dependency
# as the GitHub submodule named "mini"; Xcode expects it under "Polyfills".
POLYFILLS_DIR="${PROJECT_DIR}/Polyfills"
POLYFILLS_SUBMODULE="${PROJECT_DIR}/mini"
POLYFILLS_ENTRY="${POLYFILLS_DIR}/layout/Library/Application Support/Polyfills/polyfills.js"

if [ ! -d "${POLYFILLS_DIR}" ] && [ -d "${POLYFILLS_SUBMODULE}" ]; then
    ln -s "${POLYFILLS_SUBMODULE}" "${POLYFILLS_DIR}"
fi

if [ ! -f "${POLYFILLS_ENTRY}" ]; then
    echo ">> Preparing Polyfills dependency..."
    if git -C "${PROJECT_DIR}" rev-parse --show-toplevel >/dev/null 2>&1; then
        git -C "${PROJECT_DIR}" submodule update --init --recursive
    elif [ ! -d "${POLYFILLS_DIR}" ]; then
        git clone --depth 1 https://github.com/PoomSmart/Polyfills.git "${POLYFILLS_DIR}"
    fi
fi

# If a source archive or checkout uses "mini", link it to the project path
# referenced by the Xcode project.
if [ ! -d "${POLYFILLS_DIR}" ] && [ -d "${POLYFILLS_SUBMODULE}" ]; then
    ln -s "${POLYFILLS_SUBMODULE}" "${POLYFILLS_DIR}"
fi

if [ ! -f "${POLYFILLS_ENTRY}" ]; then
    echo "ERROR: Polyfills dependency is missing: ${POLYFILLS_ENTRY}" >&2
    echo "Expected submodule folder: ${POLYFILLS_SUBMODULE}" >&2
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
