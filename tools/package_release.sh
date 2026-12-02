#!/usr/bin/env bash
set -euo pipefail
PHASE="${1:-phase5}"
TOOLS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${TOOLS_DIR}/.." && pwd)"
"${TOOLS_DIR}/build_all.sh" "${PHASE}"

echo "[package_release] Building Linux tar.gz archive..."
tar -czf "${PROJECT_DIR}/dist/OVERDRIVE-${PHASE}-linux-x86_64.tar.gz" -C "${PROJECT_DIR}/build/linux" .

if command -v appimagetool >/dev/null 2>&1; then
    APPDIR="${PROJECT_DIR}/build/OVERDRIVE.AppDir"
    rm -rf "${APPDIR}"
    mkdir -p "${APPDIR}/usr/bin"
    cp -r "${PROJECT_DIR}/build/linux/"* "${APPDIR}/usr/bin/"
    cp "${PROJECT_DIR}/packaging/overdrive.desktop" "${APPDIR}/"
    cp "${PROJECT_DIR}/icon.png" "${APPDIR}/overdrive.png"
    printf '#!/bin/sh\nexec "$(dirname "$0")/usr/bin/overdrive.x86_64" --video-driver GLES2 "$@"\n' > "${APPDIR}/AppRun"
    chmod +x "${APPDIR}/AppRun"
    appimagetool "${APPDIR}" "${PROJECT_DIR}/dist/OVERDRIVE-${PHASE}-x86_64.AppImage"
fi
echo "[package_release] Done."
