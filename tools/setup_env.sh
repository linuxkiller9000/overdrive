#!/usr/bin/env bash
set -euo pipefail

GODOT_VERSION="3.6.3-stable"
GUT_VERSION="v7.4.2"
TOOLS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${TOOLS_DIR}/.." && pwd)"
BIN_DIR="${TOOLS_DIR}/bin"
TEMPLATES_DIR="${HOME}/.local/share/godot/templates/3.6.3.stable"

mkdir -p "${BIN_DIR}" "${TEMPLATES_DIR}"

BASE_URL="https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}"
HEADLESS_ZIP="Godot_v${GODOT_VERSION}_linux_headless.64.zip"
X11_ZIP="Godot_v${GODOT_VERSION}_x11.64.zip"
TEMPLATES_TPZ="Godot_v${GODOT_VERSION}_export_templates.tpz"

echo "[setup_env] Downloading Godot ${GODOT_VERSION} checksums..."
curl -fL "${BASE_URL}/SHA512-SUMS.txt" -o "${BIN_DIR}/SHA512-SUMS.txt"

download_and_verify() {
    local fname="$1"
    if [ ! -f "${BIN_DIR}/${fname}" ]; then
        echo "[setup_env] Downloading ${fname}..."
        curl -fL "${BASE_URL}/${fname}" -o "${BIN_DIR}/${fname}"
    fi
    (cd "${BIN_DIR}" && grep "  ${fname}$" SHA512-SUMS.txt | sha512sum -c -)
}

download_and_verify "${HEADLESS_ZIP}"
download_and_verify "${X11_ZIP}"
download_and_verify "${TEMPLATES_TPZ}"

unzip -o "${BIN_DIR}/${HEADLESS_ZIP}" -d "${BIN_DIR}"
unzip -o "${BIN_DIR}/${X11_ZIP}" -d "${BIN_DIR}"
chmod +x "${BIN_DIR}/Godot_v${GODOT_VERSION}_linux_headless.64" "${BIN_DIR}/Godot_v${GODOT_VERSION}_x11.64"

echo "[setup_env] Installing export templates to ${TEMPLATES_DIR}..."
unzip -o "${BIN_DIR}/${TEMPLATES_TPZ}" -d "${BIN_DIR}/templates_tmp"
cp -r "${BIN_DIR}/templates_tmp/templates/"* "${TEMPLATES_DIR}/"
rm -rf "${BIN_DIR}/templates_tmp"

if [ ! -d "${PROJECT_DIR}/addons/gut" ]; then
    echo "[setup_env] Installing GUT ${GUT_VERSION}..."
    curl -fL "https://github.com/bitwes/Gut/archive/refs/tags/${GUT_VERSION}.zip" -o "${BIN_DIR}/gut.zip"
    unzip -o "${BIN_DIR}/gut.zip" -d "${BIN_DIR}/gut_tmp"
    mkdir -p "${PROJECT_DIR}/addons"
    cp -r "${BIN_DIR}/gut_tmp/Gut-"*"/addons/gut" "${PROJECT_DIR}/addons/gut"
    rm -rf "${BIN_DIR}/gut_tmp"
fi

echo "[setup_env] Checking system tools (xvfb-run, glxinfo, wine64, blender)..."
for cmd in xvfb-run glxinfo wine64 blender; do
    if command -v "${cmd}" >/dev/null 2>&1; then
        echo "  OK: ${cmd}"
    else
        echo "  MISSING: ${cmd} (install via distro package manager)"
    fi
done
echo "[setup_env] Done."
