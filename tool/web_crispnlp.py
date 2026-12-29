"""Install the checksum-pinned CrispEmbed browser and Linux runtimes, without model weights."""
import hashlib
import io
from pathlib import Path
import subprocess
import sys
import tarfile

BASE = "https://github.com/CrispStrobe/CrispEmbed/releases/download/crispnlp-wasm-v3-hebrew-pointed/"
FILES = {
    "crispnlp.mjs": "d28c73d7d63c2028150eb1cd096df29ca1d0d188c7999080e18ddc6a97dba727",
    "crispnlp.wasm": "bd4296aee1c3f401016c6e49f777294237012387bc8e01d7cb96c3a902530640",
}


LINUX = "5b7a617f5322801736728589670d2058797c6a7f646e7c297f522ebb04377080"
LICENSE = Path("native/crispnlp-web.LICENSE")


def fetch(name, digest):
    cached = Path("build/crispnlp") / name
    data = cached.read_bytes() if cached.is_file() else b""
    if hashlib.sha256(data).hexdigest() != digest:
        data = subprocess.check_output(
            ["curl", "-fsSL", "--retry", "3", "--max-time", "120", BASE + name])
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
    data = fetch("crisp-ar-linux-x64.tar.gz", LINUX)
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
