"""Install the checksum-pinned CrispEmbed browser and Linux runtimes, without model weights."""
import hashlib
import io
from pathlib import Path
import subprocess
import sys
import tarfile

BASE = "https://github.com/CrispStrobe/CrispEmbed/releases/download/"
WEB_RELEASE = "crispnlp-v3-classical-frames"
LINUX_RELEASE = WEB_RELEASE
FILES = {
    "crispnlp.mjs": "0266a6f5bd043fe2211c1340829746d3adf0c6947e45a3730efe223e34991d8c",
    "crispnlp.wasm": "d83649ad2a764ebe1ebe1124ae378e4472d98f59da6dbaa878a8cc6d7cb6ea1f",
}


LINUX = "3c32b75a9f732f4854afa72341306674b7dd659a7eb334108a8ea422e125d925"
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
