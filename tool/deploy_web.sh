#!/bin/sh
# Builds the web app and publishes it on the branch gh-pages, which GitHub
# Pages serves at https://<owner>.github.io/<repository>/.
#
#   tool/deploy_web.sh            builds and pushes
#   tool/deploy_web.sh --build    only builds, into app/build/web
set -eu
cd "$(dirname "$0")/.."

(cd app && flutter build web --no-web-resources-cdn \
  --dart-define=GIT_HASH="$(git rev-parse --short HEAD)")

site=app/build/web
# The worker for long work beside the page.
(cd app && dart compile js -O2 --no-source-maps -DGIT_HASH="$(git rev-parse --short HEAD)" \
  lib/worker.dart -o build/web/worker.js && rm -f build/web/worker.js.deps)
# Addresses relative to the page, so that the site works in any folder.
sed -i.bak 's|<base href="/">|<base href="./">|' "$site/index.html"
rm "$site/index.html.bak"
grep -q '<base href="./">' "$site/index.html"
# Debug symbols, and engines that only builds with --wasm load.
find "$site/canvaskit" \( -name '*.symbols' -o -name 'skwasm*' -o -name 'wimp*' \) -delete
# Public domain sources whose own servers refuse web pages. Copies are kept, so
# that they are downloaded only once.
root=$PWD
sources=$root/.dart_tool/sources
mkdir -p "$sources"
if [ -z "$(ls "$sources" 2>/dev/null)" ] && git fetch -q origin gh-pages 2>/dev/null; then
  git archive FETCH_HEAD sources 2>/dev/null | tar -x -C "$sources" --strip-components=1 || true
fi
(cd packages/folio_tools && dart run tool/mirror.dart "$root/$site/sources" "$sources")
# Dictionaries made beforehand. Those already published are used again; delete
# one from the cache and pass its id to make it anew from its present source.
packs=$root/.dart_tool/packs
mkdir -p "$packs"
if [ -z "$(ls "$packs"/*.folio.gz 2>/dev/null)" ] && git fetch -q origin gh-pages 2>/dev/null; then
  git archive FETCH_HEAD packs 2>/dev/null | tar -x -C "$packs" --strip-components=1 || true
fi
(cd packages/folio_tools && dart run tool/dictionaries.dart "$packs")
mkdir -p "$site/packs"
cp "$packs"/*.folio.gz "$site/packs/"
# Models that their own servers do not give to web pages. tool/grecy.sh made them.
models=$root/.dart_tool/models
mkdir -p "$models"
if [ -z "$(ls "$models")" ] && git fetch -q origin gh-pages 2>/dev/null; then
  git archive FETCH_HEAD models 2>/dev/null | tar -x -C "$models" --strip-components=1 || true
fi
mkdir -p "$site/models"
cp "$models"/* "$site/models/"
# Directions for the search by meaning. tool/meanings.dart made them.
meaning=$root/.dart_tool/meaning
mkdir -p "$meaning"
if [ -z "$(ls "$meaning")" ] && git fetch -q origin gh-pages 2>/dev/null; then
  git archive FETCH_HEAD meaning 2>/dev/null | tar -x -C "$meaning" --strip-components=1 || true
fi
mkdir -p "$site/meaning"
[ -z "$(ls "$meaning")" ] || cp "$meaning"/* "$site/meaning/"
touch "$site/.nojekyll"   # serve the files as they are
[ "${1:-}" = --build ] && exit

if [ -n "$(git status --porcelain)" ]; then
  echo 'Commit your changes first: the site names the commit it was built from.' >&2
  exit 1
fi
parent=
if git fetch -q origin gh-pages 2>/dev/null; then parent=$(git rev-parse FETCH_HEAD); fi
# A build that waited long must not replace the site of a newer commit.
published=
[ -z "$parent" ] || published=$(git log -1 --format=%s "$parent" | sed -n 's/^Web app from //p')
if [ -n "$published" ]; then
  if [ "$(git rev-parse --is-shallow-repository)" = true ]; then
    git fetch -q --unshallow --filter=tree:0 origin main || true
  fi
  if newer=$(git rev-parse -q --verify "$published^{commit}") &&
    [ "$newer" != "$(git rev-parse HEAD)" ] && git merge-base --is-ancestor HEAD "$newer"; then
    echo "The site is already from $published, which is newer."
    exit 0
  fi
fi
index=$(mktemp -u)
trap 'rm -f "$index"' EXIT
GIT_INDEX_FILE=$index git --work-tree="$site" add --all --force .
tree=$(GIT_INDEX_FILE=$index git write-tree)
commit=$(git commit-tree "$tree" ${parent:+-p "$parent"} -m "Web app from $(git rev-parse --short HEAD)")
git push origin "$commit:refs/heads/gh-pages"
