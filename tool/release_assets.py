"""Validate the release payloads before upload and again before promotion."""

import argparse
from pathlib import Path
import subprocess
import tarfile
import zipfile


# Check the payload inside each archive, not just the presence of the archive.
NOTICE = ("LICENSE", "NOTICE", "README.md")
LINUX_NLP = ("crisp-ar", "crispnlp.LICENSE")
MAC_APP = "CrispFolio.app/Contents/MacOS/CrispFolio"
SPEECH_CREDITS = ("LICENSE", "THIRD_PARTY_NOTICES.txt", "c2pa.LICENSE", "mms-grc.LICENSE")
SPEECH_PROGRAMS = ("crispasr", "crispasr-grc")
MAC_SPEECH = (
    *(f"CrispFolio.app/Contents/Helpers/{name}" for name in (*SPEECH_PROGRAMS, "libc2pa_c.dylib")),
    *(f"CrispFolio.app/Contents/Resources/CrispASR/{name}" for name in SPEECH_CREDITS),
)
LINUX_SPEECH = tuple(
    f"crispasr-tools/{name}"
    for name in (*SPEECH_PROGRAMS, "libc2pa_c.so", "libopenblas.so.0", *SPEECH_CREDITS)
)
PAYLOADS = {
    "source": {"crispfolio-source.tar.gz": ("crispfolio/LICENSE", "crispfolio/app/pubspec.yaml")},
    "linux-x64": {
        "crispfolio-cli-linux-x64.tar.gz": ("folio", *NOTICE, *LINUX_NLP),
        "crispfolio-linux-x64.tar.gz": ("crispfolio", "lib/libapp.so", *LINUX_NLP, *LINUX_SPEECH),
    },
    "windows-x64": {
        "crispfolio-cli-windows-x64.zip": ("folio.exe", *NOTICE),
        "crispfolio-windows-x64.zip": ("crispfolio.exe", "flutter_windows.dll"),
    },
    "macos-arm64": {
        "crispfolio-cli-macos-arm64.tar.gz": ("folio", *NOTICE),
    },
    "macos-x64": {
        "crispfolio-cli-macos-x64.tar.gz": ("folio", *NOTICE),
        "crispfolio-macos-universal.zip": (MAC_APP, *MAC_SPEECH),
        "crispfolio-macos-universal-appstore.zip": (MAC_APP,),
        "crispfolio-ios-appstore-unsigned.ipa": ("Payload/Runner.app/Runner",),
    },
    "android": {
        "crispfolio-android.apk": ("AndroidManifest.xml", "classes.dex"),
        "crispfolio-android.aab": ("base/manifest/AndroidManifest.xml", "base/dex/classes.dex"),
    },
}


def check(path, expected):
    if path.name.endswith(".tar.gz"):
        with tarfile.open(path, "r:gz") as archive:
            members = {
                entry.name.removeprefix("./")
                for entry in archive
                if entry.isfile() and entry.size
            }
    else:
        with zipfile.ZipFile(path) as archive:
            members = {
                entry.filename.replace("\\", "/")
                for entry in archive.infolist()
                if not entry.is_dir() and entry.file_size
            }
            if path.name == "crispfolio-macos-universal-appstore.zip":
                unwanted = set(MAC_SPEECH).intersection(
                    name.replace("\\", "/") for name in archive.namelist()
                )
                if unwanted:
                    raise ValueError(f"{path.name} includes direct speech files: {sorted(unwanted)}")
    missing = set(expected) - members
    if missing:
        raise ValueError(f"{path.name} lacks {sorted(missing)}")


def validate(folder, target, tag=None):
    """Retain usable builds on a partial rerun, but never report it as complete."""
    ready = []
    errors = []
    for group, files in PAYLOADS.items():
        if target != "all" and group != target:
            continue
        for name, expected in files.items():
            path = folder / name
            try:
                check(path, expected)
                ready.append(path)
            except (OSError, EOFError, ValueError, tarfile.TarError, zipfile.BadZipFile) as exc:
                errors.append(f"{name}: {exc}")
    if tag and ready:
        subprocess.run(["gh", "release", "upload", tag, *ready, "--clobber"], check=True)
    if errors:
        raise ValueError("\n".join(errors))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("target", choices=["all", *PAYLOADS])
    parser.add_argument("--upload", metavar="TAG")
    args = parser.parse_args()
    validate(Path("dist"), args.target, args.upload)
