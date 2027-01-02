#!/bin/sh
# Builds CrispASR (translation) and CrispEmbed (search by meaning) for the app:
#   native/build.sh linux
#   native/build.sh android [arm64-v8a armeabi-v7a x86_64]    needs $ANDROID_HOME
#   native/build.sh macos
#   native/build.sh nlp macos      optional helper only, also linux or windows
#   native/build.sh ios [iphoneos iphonesimulator]            needs Xcode
#   native/build.sh windows                                   needs MSVC or MinGW + Ninja
# The app works without them, with its engines in Dart. The sources are taken from
# $CRISPASR_SOURCE and $CRISPEMBED_SOURCE, or else downloaded.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
app=$here/../app
work=${FOLIO_NATIVE_BUILD:-$here/build}
platform=${1:?linux, android, macos, ios or windows}
shift
jobs=${JOBS:-$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4)}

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
  copied=0
  for lib in "$out"/libfolio_"$engine".so "$out"/libfolio_"$engine".dylib "$out"/folio_"$engine".dll; do
    if [ -f "$lib" ]; then
      cp "$lib" "$result"/
      ls -l "$result"/"$(basename "$lib")"
      copied=1
    fi
  done
  if [ "$copied" -eq 0 ]; then
    echo "No built library found in $out for $engine" >&2
    exit 1
  fi
}

both() {
  build crispembed "$@"
  build crispasr "$@"
}

mkdir -p "$work"

# The v3 runtime has a separate source pin. Build it on request, without
# pulling in ASR or the OCR engines or changing the mobile build.
if [ "$platform" = nlp ]; then
  desktop=${1:?expected macos, linux or windows}
  shift
  case $desktop in
    linux|macos) helper=crisp-ar ;;
    windows) helper=crisp-ar.exe ;;
    *) echo "Unsupported desktop: $desktop" >&2; exit 1 ;;
  esac
  source=$(source_of CrispEmbed e0eb15305ab2d337369ade35aa10ccdab5c6111b "${CRISPNLP_SOURCE:-}")
  out=${FOLIO_NLP_BUILD:-$work/$desktop-nlp}
  cmake -G Ninja -S "$source/tools/arabic_nlp" -B "$out" -DCMAKE_BUILD_TYPE=Release \
    -DGGML_METAL=OFF -DGGML_BLAS=OFF -DGGML_OPENMP=OFF -DBUILD_TESTING=OFF "$@"
  cmake --build "$out" --parallel "$jobs" --target crisp-ar
  mkdir -p "$app/$desktop/engines"
  cp "$out/$helper" "$app/$desktop/engines/$helper"
  exit 0
fi

asr=$(source_of CrispASR cd2f78105ee9827ca272aa4cca5dd2d010f4d02f "${CRISPASR_SOURCE:-}")
embed=$(source_of CrispEmbed 85e8781090f471f21cc1245b279557ceacdaa587 "${CRISPEMBED_SOURCE:-}")
# The App Store takes libraries only as frameworks, not as single files.
framework() { # engine, SDK, folder of the library
  name=folio_$1
  bundle=$3/$name.framework
  case $2 in iphoneos) system=iPhoneOS ;; *) system=iPhoneSimulator ;; esac
  rm -rf "$bundle"
  mkdir -p "$bundle"
  mv "$3/lib$name.dylib" "$bundle/$name"
  cat > "$bundle/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleExecutable</key><string>$name</string>
  <key>CFBundleIdentifier</key><string>folio.engine.$1</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleName</key><string>$name</string>
  <key>CFBundlePackageType</key><string>FMWK</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>CFBundleSupportedPlatforms</key><array><string>$system</string></array>
  <key>MinimumOSVersion</key><string>$ios</string>
</dict>
</plist>
EOF
}
ios=15.0
case $platform in
  linux) both linux "$app/linux/engines" ;;
  macos)
    both macos "$app/macos/engines" -DCMAKE_OSX_ARCHITECTURES="arm64;x86_64" \
      -DCMAKE_OSX_DEPLOYMENT_TARGET=12.0
    ;;
  ios)
    [ $# -gt 0 ] || set -- iphoneos
    for sdk in "$@"; do
      case $sdk in
        iphoneos|iphonesimulator) ;;
        *) echo "Unknown iOS SDK $sdk (expected iphoneos or iphonesimulator)" >&2; exit 1 ;;
      esac
      # The models for CrispASR are too large for phones.
      build crispembed "ios-$sdk" "$app/ios/engines/$sdk" \
        -DCMAKE_SYSTEM_NAME=iOS \
        -DCMAKE_OSX_SYSROOT="$sdk" \
        -DCMAKE_OSX_ARCHITECTURES=arm64 \
        -DCMAKE_OSX_DEPLOYMENT_TARGET=$ios
      framework crispembed "$sdk" "$app/ios/engines/$sdk"
    done
    ;;
  windows)
    both windows "$app/windows/engines"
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
