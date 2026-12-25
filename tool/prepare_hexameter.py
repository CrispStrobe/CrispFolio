"""Convert local CC BY 4.0 Hypotactic Greek files to benchmark TSV.

David Chamberlain, https://hypotactic.com/ via Urdatorn/hypotactic.
See docs/HEXAMETER.md for the pinned revision and transformations.
"""
import hashlib
import re
import sys
import unicodedata
from pathlib import Path

FILES = {
    "iliad4": "b904ab04184b48c771f6755869d9409e4e2772a0d15cecaac0b7308383d0d503",
    "iliad22": "acd50a8584ff5dd5cf13467869e3ea40fa271ca8fa4dede8c4ded273932db306",
    "odyssey10": "6568327924b39f3fb42c2a07a26d9a235181a85693177b5fee4b3f4ae4b7f102",
    "odyssey22": "78a47602abbb017fcb3a77fa62f809dcaea96a327b883276081facb9f992bc18",
}


def prepare(folder):
    seen = set()
    for book, digest in FILES.items():
        data = (folder / (book + ".txt")).read_bytes().replace(b"\r\n", b"\n")
        if hashlib.sha256(data).hexdigest() != digest:
            raise ValueError(f"Unexpected source version for {book}")
        lines = data.decode().splitlines()
        invalid = duplicate = 0
        for index, row in enumerate(lines, 1):
            match = re.fullmatch(r"\[(.+)\], \[(.*)\]", row)
            if not match:
                invalid += 1
                continue
            text, marks = match.groups()
            weights = "".join(marks.split())
            if not re.fullmatch(r"(?:-uu|--){5}-[-ux]", weights):
                invalid += 1
                continue
            key = "".join(c for c in unicodedata.normalize("NFD", text.lower()) if c.isalpha())
            if key in seen:
                duplicate += 1
                continue
            seen.add(key)
            scheme = weights[:-2].replace("-uu", "D").replace("--", "S")
            print(f"{book}.{index}", scheme, " ".join(text.split()), sep="\t")
        print(book, len(lines), "invalid", invalid, "duplicates", duplicate, file=sys.stderr)


if __name__ == "__main__":
    prepare(Path(sys.argv[1]))
