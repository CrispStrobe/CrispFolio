#!/bin/sh
# Divides Schleiermacher's Plato like the Greek text, one pack for each work, from
# the volumes in `philosophy-translations`.
#
#   tool/schleiermacher.sh <folder>            makes all, in some 15 minutes
#   tool/schleiermacher.sh <folder> 1-2 2-3    only from these volumes
#
# The texts in $FOLIO_HOME: the six volumes, and the Greek of each work
# (folio get philosophy-translations.schleiermacher-1-1, tlg0059.tlg012.plato-grc …),
# and the model (folio get meaning). Read what it says of each work: how far it can
# be relied on, and whether two claim the same words.
set -eu
out=$(mkdir -p "$1" && cd "$1" && pwd)
shift
cd "$(dirname "$0")/.."
bin=$(mktemp -d)
trap 'rm -rf "$bin"' EXIT
dart compile exe packages/folio_tools/tool/match_volume.dart -o "$bin/match" >/dev/null

volume() {
  name=$1
  shift
  # The texts are given as number=title.
  for work; do
    set -- "$@" "tlg0059.tlg${work%%=*}.plato-grc=${work#*=}"
    shift
  done
  echo "Volume $name"
  "$bin/match" --semantic=meaning --keep="$out/.read" --out="$out" --as=schleiermacher-deu \
    "philosophy-translations.schleiermacher-$name" "$@"
}

for v in ${*:-1-1 1-2 2-1 2-2 2-3 3-1}; do
  case $v in
    1-1) volume 1-1 012=Phaidros 020=Lysis 022=Protagoras 019=Laches ;;
    1-2) volume 1-2 018=Charmides 001=Euthyphron 010=Parmenides \
      '002=Des Sokrates Verteidigung' 003=Kriton 027=Ion '026=Hippias, das kleinere Gespräch' \
      015=Hipparchos 033=Minos '014=Alkibiades, der sogenannte zweite' ;;
    2-1) volume 2-1 023=Gorgias 006=Theaitetos 024=Menon 021=Euthydemos ;;
    2-2) volume 2-2 005=Kratylos '007=Der Sophist' '008=Der Staatsmann' '009=Das Gastmahl' ;;
    2-3) volume 2-3 004=Phaidon 011=Philebos 017=Theages '016=Die Nebenbuhler' \
      '013=Alkibiades, der sogenannte erste' 028=Menexenos \
      '025=Hippias, das größere Gespräch' 029=Kleitophon ;;
    3-1) volume 3-1 '030=Der Staat' ;;
    *) echo "No volume $v" >&2; exit 1 ;;
  esac
done
