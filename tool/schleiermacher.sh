#!/bin/sh
# Divides Schleiermacher's Plato like the Greek text, one pack for each work, from
# the volumes in `philosophy-translations`.
#
#   tool/schleiermacher.sh <folder>            makes all, in some 15 minutes
#   tool/schleiermacher.sh <folder> 1-2 2-3    only from these volumes
#
# The texts in $FOLIO_HOME: the volumes, and the Greek of each work
# (folio get philosophy-translations.schleiermacher-1-1, tlg0059.tlg012.plato-grc …),
# and the model (folio get meaning). The Republic is only made if `staat` is asked for. It
# is not from volume 3-1, whose scan can hardly be read, but from the edition of 1870:
#
#   curl -LO https://archive.org/download/platosstaat00plat/platosstaat00plat_abbyy.gz
#   python3 tool/platos_staat.py platosstaat00plat_abbyy.gz staat.txt
#   folio import text staat.txt --id=schleiermacher-staat --title='Der Staat' --author=Plato \
#     --language=de --licence=LicenseRef-Public-Domain
#
# What the scan has misread is corrected by the words of others who wrote German then
# (folio get idealism-edition.fichte.fsw-1 …, all of `$others` below).
#
# Titles and sources come from tool/schleiermacher_works.json,
# by way of the collection `plato`. Read what it says of each work: how far it can be
# relied on, and whether two claim the same words.
set -eu
out=$(mkdir -p "$1" && cd "$1" && pwd)
shift
cd "$(dirname "$0")/.."
bin=$(mktemp -d)
trap 'rm -rf "$bin"' EXIT
dart compile exe packages/folio_tools/tool/match_volume.dart -o "$bin/match" >/dev/null

volumes=philosophy-translations.schleiermacher
others=
for w in fichte.fsw-1 fichte.fsw-4 fichte.fsw-5 fichte.fsw-6 fichte.fsw-7 fichte.fsw-8 \
  schelling.sw-i-03 schelling.sw-i-05 schelling.sw-i-07 schelling.sw-ii-01 schelling.sw-ii-02 \
  schelling.sw-ii-03 hegel.gw-4 hegel.gw-9 hegel.gw-15 hegel.gw-18 hegel.gw-20 jacobi.jw-1 \
  jacobi.jw-3 jacobi.jw-4-3; do
  others=$others${others:+,}idealism-edition.$w
done

# The volume, what is to be left out of it if anything, and the works.
volume() {
  name=$1
  shift
  without=
  case $1 in --without=*) without=$1; shift ;; esac
  for work; do
    set -- "$@" "tlg0059.tlg$work.plato-grc"
    shift
  done
  echo "$name"
  "$bin/match" --no-page-numbers --correct="$others" --speakers=tool/schleiermacher_works.json \
    --semantic=meaning --keep="$out/.read" --out="$out" --as=schleiermacher-deu \
    $without "$name" "$@"
}

for v in ${*:-1-1 1-2 2-1 2-2 2-3}; do
  case $v in
    1-1) volume $volumes-1-1 012 020 022 019 ;;
    1-2) volume $volumes-1-2 018 001 010 002 003 027 026 015 033 014 ;;
    # Two pages were scanned twice.
    2-1) volume $volumes-2-1 --without=91869-92283 023 006 024 021 ;;
    2-2) volume $volumes-2-2 005 007 008 009 ;;
    2-3) volume $volumes-2-3 004 011 017 016 013 028 025 029 ;;
    staat) volume schleiermacher-staat 030 ;;
    *) echo "No volume $v" >&2; exit 1 ;;
  esac
done
