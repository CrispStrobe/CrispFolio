#!/bin/sh
# Builds the web app and publishes it on the branch gh-pages, which GitHub
# Pages serves at https://<owner>.github.io/<repository>/.
#
#   tool/deploy_web.sh            builds and pushes
#   tool/deploy_web.sh --build    only builds, into app/build/web
set -eu
cd "$(dirname "$0")/.."

./tool/build_web.sh
site=app/build/web
rm -f "$site/pages-revision.txt"
dart tool/model_inventory.dart > "$site/model-inventory.json"
python3 tool/web_release.py "$site"
python3 tool/web_release.py "$site" --check "$(git rev-parse HEAD)"
# Public domain sources whose own servers refuse web pages. Copies are kept, so
# that they are downloaded only once.
root=$PWD
sources=$root/.dart_tool/sources
mkdir -p "$sources"
if [ -z "$(ls "$sources" 2>/dev/null)" ] && git fetch -q origin gh-pages 2>/dev/null; then
  git archive FETCH_HEAD sources 2>/dev/null | tar -x -C "$sources" --strip-components=1 || true
fi
(cd packages/folio_tools && dart run tool/mirror.dart "$root/$site/sources" "$sources")
# Finished packs, models and directions for the search by meaning are not part of the
# site: see tool/publish_assets.py. A folder of an older build may still have them.
rm -rf "$site/packs" "$site/models" "$site/meaning"
# Reader downloads are separate from the Flutter app. Preserve the versioned
# editions across subsequent Pages deployments without source credentials.
if git fetch -q origin gh-pages; then
  if git cat-file -e FETCH_HEAD:readings 2>/dev/null; then
    # Keep the new recovery page. The old worker bypasses this network path.
    git archive FETCH_HEAD -- readings ':(exclude)readings/update' | tar -x -C "$site"
  fi
fi
for name in index.html recover.mjs standby.js; do
  cmp "app/web/readings/update/$name" "$site/readings/update/$name"
done
if [ -f build/arabic/publish/manifest.json ]; then
  mkdir -p "$site/readings/v1"
  for id in munqidh arabic-chainbank arabic-wordnet arabic-verb-tables lane-ar lisan-ar; do
    cp "build/arabic/publish/$id.folio.gz" "$site/readings/v1/"
  done
  cp build/arabic/publish/manifest.json "$site/readings/v1/"
fi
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
if [ -n "$parent" ]; then
  # Reading-only commits may have followed the last app build.
  published=$(git show "$parent:version.json" 2>/dev/null |
    python3 -c 'import json,sys; print(json.load(sys.stdin)["commit"])' 2>/dev/null || true)
  case "$published" in
    ''|*[!0-9a-f]*) published=$(git log -1 --format=%s "$parent" | sed -n 's/^Web app from //p') ;;
  esac
fi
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
# Keep the single-job GitHub Pages workflow on gh-pages so pushes trigger it
# directly. Inside GitHub Actions, GITHUB_TOKEN lacks workflows write scope, so
# reuse the existing blob from gh-pages unchanged (release.yml deploys Pages
# directly in the same job).
if [ -n "${GITHUB_ACTIONS:-}" ]; then
  if [ -n "$parent" ]; then
    git archive "$parent" .github/workflows/pages.yml 2>/dev/null | tar -x -C "$site" || true
  fi
elif [ -f "$root/.github/workflows/pages.yml" ]; then
  mkdir -p "$site/.github/workflows"
  cp "$root/.github/workflows/pages.yml" "$site/.github/workflows/pages.yml"
fi
index=$(mktemp -u)
trap 'rm -f "$index"' EXIT
GIT_INDEX_FILE=$index git --work-tree="$site" add --all --force .
tree=$(GIT_INDEX_FILE=$index git write-tree)
commit=$(git commit-tree "$tree" ${parent:+-p "$parent"} -m "Web app from $(git rev-parse --short HEAD)")
git push origin "$commit:refs/heads/gh-pages"

# Only the job that actually pushed this commit can upload its build.
# Write the marker after committing so it can name the exact artifact.
printf '%s\n' "$commit" > "$site/pages-revision.txt"
if [ -n "${GITHUB_OUTPUT:-}" ]; then
  printf 'published=true\nprevious=%s\n' "$parent" >> "$GITHUB_OUTPUT"
fi
