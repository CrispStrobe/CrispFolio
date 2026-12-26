#!/bin/bash
# Runs independent checks at the same time and shows the output of each when it
# is done. Fails if one of them failed, after all have finished:
#
#   tool/side_by_side.sh 'Name' 'command' 'Other name' 'other command' …
set -u
[ $# -ge 2 ] && [ $(($# % 2)) -eq 0 ] || { echo 'Expected pairs of a name and a command' >&2; exit 2; }
logs=$(mktemp -d)
trap 'rm -rf "$logs"' EXIT
names=() pids=()
while [ $# -gt 0 ]; do
  n=${#names[@]}
  names+=("$1")
  (
    start=$SECONDS
    bash -eo pipefail -c "$2" >"$logs/$n" 2>&1 </dev/null
    code=$?
    echo "$((SECONDS - start)) s" >"$logs/$n.time"
    exit $code
  ) &
  pids+=($!)
  shift 2
done
failed=()
for n in "${!names[@]}"; do
  wait "${pids[$n]}"
  code=$?
  echo "::group::${names[$n]} ($(cat "$logs/$n.time" 2>/dev/null || echo 'stopped'), $([ $code -eq 0 ] && echo passed || echo "failed with $code"))"
  cat "$logs/$n"
  echo '::endgroup::'
  [ $code -eq 0 ] || failed+=("${names[$n]}")
done
[ ${#failed[@]} -eq 0 ] && exit
printf '::error::%s failed\n' "${failed[@]}"
exit 1
