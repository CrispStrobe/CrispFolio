#!/usr/bin/env python3
"""Mirror selected source-marked classical Tashkeela documents under GPL-2.0-only."""
import argparse
import json
from pathlib import Path
import re
import tempfile
from urllib.request import urlopen
from zipfile import ZipFile

from mirror_arabic_vocalized import WORD, edition, publish, sha

URL = "https://downloads.sourceforge.net/project/tashkeela/Tashkeela-arabic-diacritized-text-utf8-0.3.zip"
SOURCE = "https://sourceforge.net/projects/tashkeela/"
ZIP_SHA = "bfa2353cabaf4f1e8962f411201e4a4f936a70fa4981758d8994b35d7cf37b33"
COPYING_SHA = "8a8a53252b926e61acfb4fd7dbb63b15ddd56fd169544d74892051c40d066fca"
REGISTRY = Path(__file__).with_name("tashkeela_works.json")
# Separate file preparation from automatic vocalization. Shamela exports
# often have the former notice even when the marks are source-supplied.
AUTO = re.compile(r"(?:مشكول|تشكيل).{0,80}(?:آلي|الي|حاسوبي)", re.S)
MARKS = re.compile(r"[\u064b-\u0652\u0670]")


def automatic_notice(raw):
    header = MARKS.sub("", raw[:15000].decode("utf-8-sig", errors="ignore"))
    return bool(AUTO.search(header[:2500]))


def lines(raw):
    """Stable line/segment references; preserve marks, fold whitespace only."""
    for line_no, line in enumerate(raw.decode("utf-8-sig").splitlines(), 1):
        if "\x00" in line:
            raise ValueError("NUL in source")
        chunk, segment = [], 1
        length = 0
        for word in line.split():
            if length + len(word) > 1600 and chunk:
                text = " ".join(chunk)
                if WORD.search(text):
                    yield f"{line_no}.{segment}", text
                chunk, length, segment = [], 0, segment + 1
            chunk.append(word)
            length += len(word) + 1
        if chunk and WORD.search(" ".join(chunk)):
            yield f"{line_no}.{segment}", " ".join(chunk)


def acquire(path):
    if sha(path.read_bytes()) != ZIP_SHA:
        raise ValueError("Tashkeela archive digest mismatch")
    registry = json.loads(REGISTRY.read_text())
    payloads, records = {}, []
    with ZipFile(path) as archive:
        root = "Tashkeela-arabic-diacritized-text-utf8-0.3/"
        copying = archive.read(root + "doc/COPYING.txt")
        if sha(copying) != COPYING_SHA or b"Version 2" not in copying:
            raise ValueError("GPL licence digest mismatch")
        auxiliary = {"licenses/tashkeela-0.3/COPYING.txt": copying}
        for name in ("AUTHORS", "readme.txt", "reference"):
            auxiliary["licenses/tashkeela-0.3/" + name] = archive.read(root + "doc/" + name)
        for item in registry:
            member = root + "texts.txt/" + item["filename"]
            raw = archive.read(member)
            if sha(raw) != item["sha256"]:
                raise ValueError("member digest mismatch")
            if automatic_notice(raw):
                raise ValueError("explicit upstream automatic vocalization; not admitted to this batch")
            rows = list(lines(raw))
            credit = ("Taha Zerrouki and Amar Balla, Tashkeela v0.3, GPL-2.0-only, "
                      "doi:10.1016/j.dib.2017.01.011; Shamela 2011 source; "
                      "licence and attribution documents in licenses/tashkeela-0.3/. "
                      "Whitespace folded and numbered source segments; no added marks.")
            note = (item["scope"] + " Edition/editor not independently identified; the release "
                    "declares manual vocalization, but this witness is not verified gold. "
                    "Unassigned split; not for commercial training without separate review.")
            data, record = edition(item, "tashkeela", "ar-vocalized", rows, SOURCE, credit,
                                   "GPL-2.0-only", note, dict(
                                       source_revision="0.3", source_sha256=item["sha256"],
                                       source_archive_sha256=ZIP_SHA, source_file=item["filename"],
                                       source_archive_url=URL, rights_evidence=SOURCE,
                                       vocalization_origin="source-supplied-unverified",
                                       split="unassigned"), tier_b=True)
            v = record["variants"]
            auxiliary[v["path"].rsplit("/", 1)[0] + "/source.txt"] = raw
            payloads[v["path"]] = data
            records.append(record)
            print(v["id"], v["passages"], v["coverage"], flush=True)
    audit = json.dumps(dict(registry=registry, records=records), ensure_ascii=False, indent=2).encode()+b"\n"
    return payloads, records, audit, auxiliary


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--archive", type=Path)
    parser.add_argument("--output", type=Path)
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as temp:
        path = args.archive or Path(temp) / "tashkeela.zip"
        if not args.archive:
            with urlopen(URL, timeout=180) as response, path.open("wb") as out:
                while chunk := response.read(1024 * 1024):
                    out.write(chunk)
        payloads, records, audit, auxiliary = acquire(path)
        if args.output:
            for name, raw in {**payloads, **auxiliary, "audit/arabic-vocalized.json": audit}.items():
                dest = args.output / name
                dest.parent.mkdir(parents=True, exist_ok=True)
                dest.write_bytes(raw)
        if args.publish:
            publish(payloads, records, audit, tier_metadata=True, auxiliary=auxiliary)


if __name__ == "__main__":
    main()
