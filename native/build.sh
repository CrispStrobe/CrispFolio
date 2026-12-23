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

source_of() { # name, version, given folder
  if [ -n "$3" ]; then echo "$3"; return; fi
  folder=$work/source/$1-$2
  if [ ! -d "$folder" ]; then
    git clone -q --depth 1 --branch "$2" --recurse-submodules --shallow-submodules \
      "https://github.com/CrispStrobe/$1.git" "$folder.part" >&2
    mv "$folder.part" "$folder"
  fi
  echo "$folder"
}

build() { # engine, source, target name, folder for the result, options for CMake
  engine=$1 source=$2 out=$work/$3-$1 result=$4
  shift 4
  cmake -G Ninja -S "$source" -B "$out" -DCMAKE_BUILD_TYPE=Release -DFOLIO_ENGINE="$engine" \
    -DCMAKE_PROJECT_INCLUDE="$here/engine.cmake" "$@" > "$out.log" 2>&1 ||
    { tail -30 "$out.log"; exit 1; }
  ninja -C "$out" -j "$jobs" folio >> "$out.log" 2>&1 || { tail -30 "$out.log"; exit 1; }
  mkdir -p "$result"
  cp "$out"/libfolio_"$engine".* "$result"/
  ls -l "$result"/libfolio_"$engine".*
}

both() {
  build crispembed "$embed" "$@"
  build crispasr "$asr" "$@"
}

mkdir -p "$work"
asr=$(source_of CrispASR v0.8.61 "${CRISPASR_SOURCE:-}")
embed=$(source_of CrispEmbed v0.17.21 "${CRISPEMBED_SOURCE:-}")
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
      build crispembed "$embed" "android-$abi" "$app/android/app/src/main/jniLibs/$abi" \
        -DANDROID_ABI="$abi" \
        -DCMAKE_TOOLCHAIN_FILE="$ndk/build/cmake/android.toolchain.cmake" \
        -DANDROID_PLATFORM=android-24 -DANDROID_STL=c++_static
    done
    ;;
  *) echo "Unknown platform $platform" >&2; exit 1 ;;
esac
