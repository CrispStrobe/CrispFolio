#!/bin/sh
# Builds the web app and its worker with the release version and commit hash
# embedded, ready for tool/deploy_web.sh or CI:
#
#   tool/build_web.sh
set -eu
cd "$(dirname "$0")/.."
hash=${GIT_HASH:-$(git rev-parse --short HEAD)}
full=${GIT_HASH_FULL:-$(git rev-parse HEAD)}
built=$(date -u '+%Y-%m-%dT%H:%M:%SZ')
dataset=${DATASET_REVISION:-$(python3 tool/build_dataset_index.py --revision-only)}
version=$(sed -n 's/^version:[[:space:]]*//p' app/pubspec.yaml | head -1)
[ -n "$version" ] || { echo 'No version in app/pubspec.yaml' >&2; exit 1; }

# Keep optional screens and tools out of the initial Wasm module.
set -- --wasm --enable-wasm-deferred-loading --no-web-resources-cdn --dart-define=FOLIO_DEFER_ITALIC=true --dart-define=FOLIO_DEFER_SCRIPTS=true --dart-define=FOLIO_WEB_LANGUAGES=true --dart-define=GIT_HASH="$hash" --dart-define=GIT_HASH_FULL="$full" --dart-define=BUILD_UTC="$built" --dart-define=DATASET_REVISION="$dataset"
store=""
if [ "${FOLIO_STORE_BUILD:-}" = true ]; then
  set -- "$@" --dart-define=FOLIO_STORE_BUILD=true
  store="-DFOLIO_STORE_BUILD=true"
fi
(cd app && flutter build web "$@")
site=app/build/web
python3 tool/build_dataset_index.py --site "$site" --commit "$full" --revision "$dataset"
if [ -n "${FOLIO_PREVIOUS_CATALOG:-}" ]; then
  python3 tool/reader_quality.py "$site" "$FOLIO_PREVIOUS_CATALOG"
else
  python3 tool/reader_quality.py "$site"
fi
(cd app && dart $store tool/web_languages.dart build/web/assets)
python3 tool/web_scan_codecs.py "$site/scan-codecs"
python3 tool/web_ocr_codecs.py "$site/ocr-codecs"
python3 tool/web_crispnlp.py "$site/crispnlp"
python3 tool/web_startup.py
# The worker starts on the first job. Match the renderer's runtime, retaining
# the JS worker for older browsers and failed Wasm initialization. Both compile
# side by side.
(cd app && dart compile wasm -O2 --enable-deferred-loading --no-source-maps \
  -DGIT_HASH="$hash" -DGIT_HASH_FULL="$full" $store \
  lib/worker.dart -o build/web/worker.wasm) &
wasm=$!
(cd app && dart compile js -O2 --no-source-maps \
  -DGIT_HASH="$hash" -DGIT_HASH_FULL="$full" $store \
  lib/worker.dart -o build/web/worker.js && rm -f build/web/worker.js.deps)
wait "$wasm"
# Addresses relative to the page, so that the site works in any folder.
sed -i.bak 's|<base href="/">|<base href="./">|' "$site/index.html"
rm "$site/index.html.bak"
grep -q '<base href="./">' "$site/index.html"
# Debug symbols are not needed by either renderer.
find "$site/canvaskit" -name '*.symbols' -delete
# Rebuilding the same commit must never overwrite a live cache before activation.
cache="$version-$hash-$dataset-$built"
# Version and GitHub commit of this build, also available to static checks.
printf '{\n  "name": "CrispFolio",\n  "version": "%s",\n  "gitHash": "%s",\n  "commit": "%s",\n  "buildUtc": "%s",\n  "datasetRevision": "%s",\n  "cacheVersion": "%s"\n}\n' \
  "$version" "$hash" "$full" "$built" "$dataset" "$cache" > "$site/version.json"
# Stamp the offline PWA service worker with this build's cache key and shell files.
python3 tool/web_startup.py --sw "$cache"
# Verify initial JS/Wasm shell bundles stay within size budgets.
python3 tool/web_release.py --check-sizes "$site"
