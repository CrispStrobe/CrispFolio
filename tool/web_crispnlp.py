"""Install the checksum-pinned CrispEmbed browser and Linux runtimes, without model weights."""
import hashlib
import io
from pathlib import Path
import subprocess
import sys
import tarfile

BASE = "https://github.com/CrispStrobe/CrispEmbed/releases/download/"
WEB_RELEASE = "crispnlp-wasm-v3-classical-arabic"
LINUX_RELEASE = "crispnlp-wasm-v3-hebrew-pointed"
FILES = {
    "crispnlp.mjs": "70f3256d88b7ebbbe2d0c4bbd211008a836d5ba432223dc9b16b89ac61c35f7e",
    "crispnlp.wasm": "a1fd78bee583b58d8d015535bee14e3a7736785431ab6e2edbec637aed292124",
}


LINUX = "5b7a617f5322801736728589670d2058797c6a7f646e7c297f522ebb04377080"
LICENSE = Path("native/crispnlp-web.LICENSE")


def fetch(name, digest, release=WEB_RELEASE):
    cached = Path("build/crispnlp") / name
    data = cached.read_bytes() if cached.is_file() else b""
    if hashlib.sha256(data).hexdigest() != digest:
        data = subprocess.check_output(
            ["curl", "-fsSL", "--retry", "3", "--max-time", "120", f"{BASE}{release}/{name}"])
        if hashlib.sha256(data).hexdigest() != digest:
            raise ValueError(f"Unexpected CrispNLP runtime digest for {name}")
        cached.parent.mkdir(parents=True, exist_ok=True)
        cached.write_bytes(data)
    return data


def stage(destination):
    destination.mkdir(parents=True, exist_ok=True)
    for name, digest in FILES.items():
        (destination / name).write_bytes(fetch(name, digest))
    (destination / "LICENSE.txt").write_bytes(LICENSE.read_bytes())


def stage_linux(destination):
    data = fetch("crisp-ar-linux-x64.tar.gz", LINUX, LINUX_RELEASE)
    destination.mkdir(parents=True, exist_ok=True)
    with tarfile.open(fileobj=io.BytesIO(data), mode="r:gz") as archive:
        member = archive.getmember("crisp-ar")
        if not member.isfile() or not member.size:
            raise ValueError("Missing Linux CrispNLP executable")
        helper = destination / "crisp-ar"
        helper.write_bytes(archive.extractfile(member).read())
        helper.chmod(0o755)
    (destination / "crispnlp.LICENSE").write_bytes(LICENSE.read_bytes())


if __name__ == "__main__":
    if sys.argv[1] == "--linux":
        stage_linux(Path(sys.argv[2]))
    else:
        stage(Path(sys.argv[1]))
