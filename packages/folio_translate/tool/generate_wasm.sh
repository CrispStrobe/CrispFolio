#!/bin/sh
# Writes lib/src/kernel_code.dart from tool/kernel.c. Needs clang and lld for wasm32,
# for example those of Emscripten: CLANG=<emsdk>/upstream/bin/clang tool/generate_wasm.sh
set -eu
cd "$(dirname "$0")"
module=$(mktemp)
"${CLANG:-clang}" --target=wasm32 -O3 -msimd128 -ffreestanding -nostdlib -Wall -Wextra \
  -Wl,--no-entry -Wl,--initial-memory=65536 -Wl,-z,stack-size=8192 -Wl,--stack-first \
  -Wl,--strip-all kernel.c -o "$module"
{
  echo '/// kernel.c as a WebAssembly module, made by tool/generate_wasm.sh.'
  echo 'const kernelCode ='
  base64 -w 92 "$module" | sed "s/.*/    '&'/; \$s/\$/;/"
} > ../lib/src/kernel_code.dart
rm "$module"
