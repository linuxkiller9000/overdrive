#!/usr/bin/env bash
# The only way a patch pak gets published. Order: test gate, build the pak, boot-with-the-pak
# gate on the exact file, then upload that same file. Any failure stops here, nothing is uploaded.
#   tools/publish_patch.sh v0.7.16 "release notes"
set -euo pipefail
cd "$(dirname "$0")/.."
VER="${1:?version tag like v0.7.16}"
NOTES="${2:?release notes}"
[ -z "$(git status --porcelain --untracked-files=no | grep -v 'project.godot')" ] || { echo "[publish] FAIL: uncommitted changes, commit first"; exit 1; }
git checkout -- project.godot 2>/dev/null || true
SHA=$(git rev-parse HEAD); SS=${SHA:0:7}
bash tools/test_all.sh | tail -3 | tee /dev/stderr | grep -q 'ALL STAGES PASSED' || { echo "[publish] FAIL: test gate"; exit 1; }
python3 tools/make_patch.py --base 0cf5888 | tail -1
PCK="build/patch/overdrive-patch-$SS.pck"
[ -f "$PCK" ] || { echo "[publish] FAIL: pak not built: $PCK"; exit 1; }
bash tools/publish_gate.sh "$PCK" || { echo "[publish] FAIL: boot gate, NOT uploading"; exit 1; }
GH_TOKEN=$(cat /tmp/gh_token.txt) gh release create "$VER-jarama-$SS" --repo linuxkiller9000/overdrive --target "$SHA" --title "$VER" --notes "$NOTES" "$PCK"
ls -la "$PCK"
