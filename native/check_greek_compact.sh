#!/usr/bin/env bash
# Linux CPU worker only. Run from a fresh recursive checkout of the pinned
# CrispEmbed source. Requires torch, gguf, safetensors, Pillow and DejaVu Serif.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
repo=$PWD
pin=$(awk '/^embed=\$\(source_of CrispEmbed /{print $3}' "$here/build.sh")
if [[ -d .git || -f .git ]]; then
    revision=$(git rev-parse HEAD)
else
    revision=$(cat SOURCE_REVISION)
fi
test -n "$pin" && test "$revision" = "$pin" || { echo "Expected CrispEmbed $pin" >&2; exit 1; }
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
build=$scratch/build
cmake -G Ninja -B "$build" -DCMAKE_BUILD_TYPE=Release -DCMAKE_PROJECT_INCLUDE="$here/crispembed.cmake"
cmake --build "$build" --target folio crispembed-quantize -j "${JOBS:-2}"
lib=$build/libfolio_crispembed.so
python3 - "$lib" <<'PY'
import ctypes, sys
lib = ctypes.CDLL(sys.argv[1])
for group, names in {
    "eynollah_seg": "init lines last_error free",
    "eynollah_ocr": "init set_page line baseline_path last_error free",
    "greek_compact_ocr": "init recognize_raw_with_confidence free",
}.items():
    for name in names.split():
        getattr(lib, f"{group}_{name}")
print("All 13 Eynollah and Greek Compact symbols resolved")
PY
cd "$scratch"
if [[ -n ${GREEK_COMPACT_INPUTS:-} ]]; then
    cp -R "$GREEK_COMPACT_INPUTS"/{greekocr,assets} .
else
    mkdir -p assets greekocr/train
    source_url=https://raw.githubusercontent.com/fffoivos/greek-ocr-toolkit/4716dd244c7f05deb22b220beab3cb15ee079ec2
    for f in model.py cer.py; do
        curl -fsSL --retry 3 "$source_url/greekocr/train/$f" -o "greekocr/train/$f"
    done
    weights=https://huggingface.co/fffoivos/greek-ocr/resolve/a5cc9f56388d19d460a5004c9febcb0009b98937/x1
    for f in model.safetensors codec.json; do
        curl -fsSL --retry 3 "$weights/$f" -o "assets/$f"
    done
fi
BUILD_DIR="$build" bash "$repo/models/greek_compact_replay.sh"
python3 "$repo/models/greek_compact_abi.py" "$lib" out
