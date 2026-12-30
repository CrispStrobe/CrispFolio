#!/bin/bash
# Stream both checks so a stalled browser cannot hide the last running test
# or the outcome of the other check when the runner reaches its time limit.
#   tool/side_by_side.sh 'Name' 'command' 'Other name' 'other command' …
set -u
[ $# -ge 2 ] && [ $(($# % 2)) -eq 0 ] || { echo 'Expected pairs of a name and a command' >&2; exit 2; }
names=() pids=()
while [ $# -gt 0 ]; do
  n=${#names[@]}
  names+=("$1")
  (
    start=$SECONDS
    set -o pipefail
    bash -eo pipefail -c "$2" </dev/null 2>&1 | awk -v label="$1" '{print "[" label "] " $0; fflush()}'
    code=$?
    echo "$1 finished in $((SECONDS - start)) s with exit code $code"
    exit "$code"
  ) &
  pids+=($!)
  shift 2
done
failed=()
for n in "${!names[@]}"; do
  wait "${pids[$n]}" || failed+=("${names[$n]}")
done
[ ${#failed[@]} -eq 0 ] && exit 0
printf '::error::%s failed\n' "${failed[@]}"
exit 1
