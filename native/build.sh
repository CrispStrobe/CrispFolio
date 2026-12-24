#!/bin/sh
# Builds CrispASR (translation) and CrispEmbed (search by meaning) for the app:
#   native/build.sh linux
#   native/build.sh android [arm64-v8a armeabi-v7a x86_64]    needs $ANDROID_HOME
#   native/build.sh macos
# The app works without them, with its engines in Dart. The sources are taken from
# $CRISPASR_SOURCE and $CRISPEMBED_SOURCE, or else downloaded.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
app=$here/../app
work=${FOLIO_NATIVE_BUILD:-$here/build}
platform=${1:?linux, android or macos}
shift
jobs=${JOBS:-$(getconf _NPROCESSORS_ONLN)}

source_of() { # name, version or commit, given folder
  if [ -n "$3" ]; then echo "$3"; return; fi
  folder=$work/source/$1-$2
  if [ ! -d "$folder" ]; then
    rm -rf "$folder.part"
    git init -q "$folder.part"
    ( # A version or a commit
      cd "$folder.part"
      git fetch -q --depth 1 "https://github.com/CrispStrobe/$1.git" "$2"
      git checkout -q FETCH_HEAD
      git submodule -q update --init --recursive --depth 1
    ) >&2
    mv "$folder.part" "$folder"
  fi
  echo "$folder"
}

build() { # engine, target name, folder for the result, options for CMake
  engine=$1 out=$work/$2-$1 result=$3
  shift 3
  case $engine in
    crispasr) set -- -S "$here/crispasr" -DSOURCE="$asr" "$@" ;;
    crispembed) set -- -S "$embed" -DCMAKE_PROJECT_INCLUDE="$here/crispembed.cmake" "$@" ;;
  esac
  cmake -G Ninja -B "$out" -DCMAKE_BUILD_TYPE=Release "$@" > "$out.log" 2>&1 ||
    { tail -30 "$out.log"; exit 1; }
  ninja -C "$out" -j "$jobs" folio >> "$out.log" 2>&1 || { tail -30 "$out.log"; exit 1; }
  mkdir -p "$result"
  cp "$out"/libfolio_"$engine".* "$result"/
  ls -l "$result"/libfolio_"$engine".*
}

both() {
  build crispembed "$@"
  build crispasr "$@"
}

mkdir -p "$work"
asr=$(source_of CrispASR v0.8.61 "${CRISPASR_SOURCE:-}")
embed=$(source_of CrispEmbed 5e2a1e56655f3fc0b61ff0f415123cd36bc173d3 "${CRISPEMBED_SOURCE:-}")
case $platform in
  linux) both linux "$app/linux/engines" ;;
  macos)
    both macos "$app/macos/engines" -DCMAKE_OSX_ARCHITECTURES="arm64;x86_64" \
      -DCMAKE_OSX_DEPLOYMENT_TARGET=12.0
    ;;
  android)
    ndk=${ANDROID_NDK_HOME:-$(ls -d "$ANDROID_HOME"/ndk/* | tail -1)}
    [ $# -gt 0 ] || set -- arm64-v8a armeabi-v7a x86_64
    for abi in "$@"; do
      # The models for CrispASR are too large for phones.
      build crispembed "android-$abi" "$app/android/app/src/main/jniLibs/$abi" \
        -DANDROID_ABI="$abi" \
        -DCMAKE_TOOLCHAIN_FILE="$ndk/build/cmake/android.toolchain.cmake" \
        -DANDROID_PLATFORM=android-24 -DANDROID_STL=c++_static
    done
    ;;
  *) echo "Unknown platform $platform" >&2; exit 1 ;;
esac
