#!/bin/sh
# Line coverage of every package: ./tool/coverage.sh
set -e
cd "$(dirname "$0")/.."
dart pub get >/dev/null
for package in packages/*/; do
  name=$(basename "$package")
  dart test "$package" --coverage="coverage/$name" >/dev/null
  dart run coverage:format_coverage --lcov --in="coverage/$name" --out="coverage/$name.lcov" \
    --report-on="$package/lib" --packages=.dart_tool/package_config.json
  awk -F: -v n="$name" '/^LF:/{lf+=$2} /^LH:/{lh+=$2} END{printf "%-22s %5d/%5d lines %5.1f%%\n", n, lh, lf, 100*lh/lf}' "coverage/$name.lcov"
done
rm -rf coverage
