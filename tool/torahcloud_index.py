"""Generate separate Tier A/B reader entries only from a verified HF receipt."""
import argparse
import hashlib
import json
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parent.parent


def rows(collection, root=ROOT):
    if collection not in ("judaica-etext-a", "judaica-etext-b"):
        raise ValueError("unknown Judaica tier")
    registry = (root / "tool/torahcloud_editions.json").read_bytes()
    receipt_path = root / "tool/torahcloud_revision.json"
    if not receipt_path.exists():
        return  # no unverified download rows
    pin = json.loads(receipt_path.read_text())
    if (pin.get("registry_sha256") != hashlib.sha256(registry).hexdigest()
            or not re.fullmatch(r"[a-f0-9]{40}", pin.get("revision", ""))):
        raise ValueError("unverified Judaica registry receipt")
    tier = collection[-1].upper()
    for r in json.loads(registry)["works"]:
        if r["tier"] != tier:
            continue
        description = (r["scope"] + "; independent Sefaria edition. "
                       f'{r["nonempty_segments"]} nonempty source segments; '
                       f'{r["empty_segments"]} empty segments.')
        fields = [collection + "." + r["id"], r["language"], max(1, round(r["bytes"]/1000)),
                  r["author_name"], r.get("display_title", r["title"]), r["version"],
                  "|".join((r["path"], r["sha256"], pin["revision"])), r["licence"], r["credit"],
                  "plain", "", "", r["categories"][0], description, r["source_url"]]
        cells = [re.sub(r"[\s\x00-\x1f\x7f-\x9f\u202a-\u202e]+", " ", str(c)).strip() for c in fields]
        if "'''" in "\t".join(cells):
            raise ValueError("unsafe Dart index row")
        yield cells


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--root", type=Path, default=ROOT)
    a = p.parse_args()
    out = a.root / "packages/folio_import/lib/src/works"
    for name in ("judaica-etext-a", "judaica-etext-b"):
        data = "\n".join("\t".join(r) for r in rows(name, a.root))
        (out / (name.replace("-", "_") + ".g.dart")).write_text(
            "// Made by tool/generate_works.py. Do not change by hand.\n\nconst rows = r'''\n"
            + (data + "\n" if data else "") + "''';\n", encoding="utf-8")
        print(name, len(data.splitlines()), "reader entries")


if __name__ == "__main__":
    main()
