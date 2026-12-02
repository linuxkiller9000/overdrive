#!/usr/bin/env bash
set -euo pipefail

PHASE="${1:-phase0}"
TOOLS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${TOOLS_DIR}/.." && pwd)"
GODOT_HEADLESS="${GODOT_HEADLESS:-${TOOLS_DIR}/bin/Godot_v3.6.3-stable_linux_headless.64}"
BUILD_DIR="${PROJECT_DIR}/build"
DIST_DIR="${PROJECT_DIR}/dist"

if [ ! -x "${GODOT_HEADLESS}" ]; then
    echo "[build_all] ERROR: Godot 3.6.3 headless binary not found at ${GODOT_HEADLESS}."
    echo "[build_all] Run tools/setup_env.sh first."
    exit 1
fi

rm -rf "${BUILD_DIR}" "${DIST_DIR}"
mkdir -p "${BUILD_DIR}/linux" "${BUILD_DIR}/windows" "${DIST_DIR}"

cd "${PROJECT_DIR}"
echo "[build_all] Importing project resources..."
"${GODOT_HEADLESS}" --editor --quit --path "${PROJECT_DIR}" || true

echo "[build_all] Exporting Linux x86_64..."
"${GODOT_HEADLESS}" --no-window --export "Linux/X11" "${BUILD_DIR}/linux/overdrive.x86_64"
chmod +x "${BUILD_DIR}/linux/overdrive.x86_64"
cp "${PROJECT_DIR}/HOW-TO-PLAY.txt" "${BUILD_DIR}/linux/"

echo "[build_all] Exporting Windows x86_64..."
"${GODOT_HEADLESS}" --no-window --export "Windows Desktop" "${BUILD_DIR}/windows/OVERDRIVE.exe"
cp "${PROJECT_DIR}/HOW-TO-PLAY.txt" "${BUILD_DIR}/windows/"

echo "[build_all] Packaging ZIPs..."
python3 - << PY
import zipfile, pathlib
dist = pathlib.Path("${DIST_DIR}")
build = pathlib.Path("${BUILD_DIR}")
proj = pathlib.Path("${PROJECT_DIR}")
phase = "${PHASE}"

def zip_dir(src_dir, out_zip, exclude=()):
    with zipfile.ZipFile(out_zip, "w", zipfile.ZIP_DEFLATED) as zf:
        for p in sorted(src_dir.rglob("*")):
            if p.is_file() and not any(ex in p.parts for ex in exclude):
                zf.write(p, p.relative_to(src_dir))

zip_dir(build / "linux", dist / f"OVERDRIVE-{phase}-linux-x86_64.zip")
zip_dir(build / "windows", dist / f"OVERDRIVE-{phase}-windows-x86_64.zip")
zip_dir(proj, dist / f"OVERDRIVE-{phase}-source.zip", exclude=(".git", "build", "dist", "bin"))
PY

echo "[build_all] Built archives in ${DIST_DIR}:"
ls -lh "${DIST_DIR}"
