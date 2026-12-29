"""Install the checksum-pinned CrispEmbed browser runtime, without model weights."""
import hashlib
from pathlib import Path
import subprocess
import sys

BASE = "https://github.com/CrispStrobe/CrispEmbed/releases/download/crispnlp-wasm-v3/"
FILES = {
    "crispnlp.mjs": "a6be03895b7dbadddc82963b99e18f22f1615e7fd0814e5e4e85e6a654a68c7d",
    "crispnlp.wasm": "fb43b7f6145036c60c25e6a4237012337b2258f86ef32ac38edf2c44f988b323",
}


def stage(destination):
    destination.mkdir(parents=True, exist_ok=True)
    for name, digest in FILES.items():
        cached = Path("build/crispnlp") / name
        data = cached.read_bytes() if cached.is_file() else b""
        if hashlib.sha256(data).hexdigest() != digest:
            data = subprocess.check_output(
                ["curl", "-fsSL", "--retry", "3", "--max-time", "120", BASE + name])
            if hashlib.sha256(data).hexdigest() != digest:
                raise ValueError(f"Unexpected CrispNLP runtime digest for {name}")
            cached.parent.mkdir(parents=True, exist_ok=True)
            cached.write_bytes(data)
        (destination / name).write_bytes(data)
    (destination / "LICENSE.txt").write_bytes(Path("native/crispnlp-web.LICENSE").read_bytes())


if __name__ == "__main__":
    stage(Path(sys.argv[1]))
