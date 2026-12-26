#!/bin/sh
# Reads the Greek of the Patrologia Graeca on a Mac (or Linux computer); docs/GREEK_OCR.md. All arguments go to
# tool/read_greek.py:
#     sh tool/greek/mac.sh --out ~/greek --check
set -e
cd "$(dirname "$0")/../.."
place="${GREEK_ENV:-$HOME/.cache/crispfolio-greek}"
if [ ! -e "$place/ready" ]; then
  for p in python3.13 python3.12 python3.11 python3.14 python3; do
    if command -v $p >/dev/null && $p -c 'import sys; sys.exit(not (3, 11) <= sys.version_info < (3, 15))'; then
      python=$p
      break
    fi
  done
  if [ -z "$python" ]; then
    echo 'Python 3.11 or newer is needed: brew install python@3.13' >&2
    exit 1
  fi
  echo "Installing what the program needs in $place …"
  $python -m venv "$place"
  "$place/bin/python" -m pip install -q torch numpy pillow safetensors openvino onnx huggingface_hub
  # Only the shape of the network, without what training needs.
  "$place/bin/python" -m pip install -q --no-deps kraken
  touch "$place/ready"
fi
# What the graphics card cannot do, the processor does.
export PYTORCH_ENABLE_MPS_FALLBACK=1
# A Mac that sleeps does not read.
if command -v caffeinate >/dev/null; then
  exec caffeinate -is "$place/bin/python" -u tool/read_greek.py "$@"
fi
exec "$place/bin/python" -u tool/read_greek.py "$@"
