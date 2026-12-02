#!/usr/bin/env bash
set -euo pipefail

TOOLS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${TOOLS_DIR}/.." && pwd)"
LINUX_BIN="${1:-${PROJECT_DIR}/build/linux/overdrive.x86_64}"
LOG_FILE="${PROJECT_DIR}/build/gl21_smoke.log"

if [ ! -x "${LINUX_BIN}" ]; then
    echo "[run_gl21] ERROR: Exported Linux binary not found at ${LINUX_BIN}."
    exit 1
fi

if ! command -v xvfb-run >/dev/null 2>&1; then
    echo "[run_gl21] ERROR: xvfb-run is required for headless GL 2.1 testing."
    exit 1
fi

mkdir -p "$(dirname "${LOG_FILE}")"
echo "[run_gl21] Launching under Xvfb + Mesa OpenGL 2.1 override..."
xvfb-run -a env \
    MESA_GL_VERSION_OVERRIDE=2.1 \
    MESA_GLSL_VERSION_OVERRIDE=120 \
    LIBGL_ALWAYS_SOFTWARE=1 \
    "${LINUX_BIN}" --video-driver GLES2 --auto-smoke-test 2>&1 | tee "${LOG_FILE}"

grep -q "OS.get_current_video_driver() == OS.VIDEO_DRIVER_GLES2: True" "${LOG_FILE}"
if grep -Eqi "shader error|gl error|ERROR:.*gl|failed to compile shader" "${LOG_FILE}"; then
    echo "[run_gl21] FAILED: Detected shader or GL errors in ${LOG_FILE}"
    exit 1
fi

echo "[run_gl21] PASSED: GLES2 / OpenGL 2.1 verified with zero shader or GL errors."
