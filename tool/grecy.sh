#!/bin/sh
# Makes our copies of the greCy models, which tool/deploy_web.sh publishes.
#
#   tool/grecy.sh FOLDER [PYTHON]
#
# PYTHON needs msgpack, torch and safetensors. FOLDER then holds the files for
# .dart_tool/models. This has to be done only once: later on, they are taken
# from the branch gh-pages.
set -eu
folder=$(mkdir -p "$1" && cd "$1" && pwd) python=${2:-python3}
cd "$(dirname "$0")/.."
from=https://github.com/CrispStrobe/greCy/releases/download/v1.0-models
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
curl -sSfL "$from/grc_proiel_sm-0.0.0-py3-none-any.whl" -o "$folder/grc_proiel_sm-0.0.0.whl"
for name in grc_proiel_trf-3.7.5 grc_perseus_trf-0.0.0; do
  curl -sSfL "$from/$name-py3-none-any.whl" -o "$work/$name.whl"
  "$python" -I tool/grecy_transformer.py "$work/$name.whl" "$work/$name"
  dart run tool/grecy_pack.dart "$work/$name" "$folder/$name.zip"
  rm -r "$work/$name" "$work/$name.whl"
done
