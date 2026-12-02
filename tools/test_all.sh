#!/usr/bin/env bash
set -euo pipefail

TOOLS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${TOOLS_DIR}/.." && pwd)"
GODOT_HEADLESS="${GODOT_HEADLESS:-${TOOLS_DIR}/bin/Godot_v3.6.3-stable_linux_headless.64}"

if [ ! -x "${GODOT_HEADLESS}" ]; then
    echo "[test_all] ERROR: Godot 3.6.3 headless binary not found at ${GODOT_HEADLESS}."
    echo "[test_all] Run tools/setup_env.sh first."
    exit 1
fi

echo "[test_all] Running GUT 7.4.2 test suite..."
cd "${PROJECT_DIR}"
"${GODOT_HEADLESS}" --no-window -s addons/gut/gut_cmdln.gd -gconfig=res://.gutconfig.json
