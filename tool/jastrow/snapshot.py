"""Recover only the audited Jastrow export from a local Sefaria small dump."""

import argparse
import hashlib
import json
from pathlib import Path
import tarfile

from convert import EDITION, PARENT

DIGEST = "c5279f64eda1f7fd6bf68c6d4f75a3a193b06dea34f403d4e3872913e4cc2622"


def extract(source, output):
    from bson import decode_file_iter

    versions = []
    entries = []
    needed = {"lexicon.bson", "lexicon_entry.bson"}
    with tarfile.open(source, "r|gz", bufsize=1024 * 1024) as archive:
        for member in archive:
            name = Path(member.name)
            if (
                not member.isfile()
                or name.parent != Path("dump/sefaria")
                or name.name not in needed
            ):
                continue
            with archive.extractfile(member) as stream:
                for row in decode_file_iter(stream):
                    if name.name == "lexicon.bson":
                        if row.get("name") == PARENT:
                            versions.append((row.get("index_title"), row.get("version_title")))
                    elif row.get("parent_lexicon") == PARENT:
                        row.pop("_id", None)
                        entries.append(row)
            needed.remove(name.name)
            if not needed:
                break
    if versions != [("Jastrow", EDITION)] or len(entries) != 32512:
        raise ValueError("Unexpected edition or number of entries")
    entries.sort(key=lambda r: r["rid"])
    data = "".join(
        json.dumps(r, sort_keys=True, ensure_ascii=False) + "\n" for r in entries
    ).encode()
    if hashlib.sha256(data).hexdigest() != DIGEST:
        raise ValueError("Different text from the audited snapshot")
    with output.open("xb") as target:
        target.write(data)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    extract(**vars(parser.parse_args()))
