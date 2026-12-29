"""Generate separate Tier A/B reader entries only from a verified HF receipt."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import runpy

from tc_rights import effective

ROOT = Path(__file__).resolve().parent.parent


def _verified_rows(root, registry_name, receipt_name):
    registry_path = root / "tool" / registry_name
    receipt_path = root / "tool" / receipt_name
    if not receipt_path.exists():
        return  # do not activate unverified additions; existing pins are independent
    registry = registry_path.read_bytes()
    pin = json.loads(receipt_path.read_text())
    if (pin.get("registry_sha256") != hashlib.sha256(registry).hexdigest()
            or not re.fullmatch(r"[a-f0-9]{40}", pin.get("revision", ""))):
        raise ValueError("unverified Judaica registry receipt: " + registry_name)
    data = json.loads(registry)
    if registry_name in {"tc_supplement.json", "chabadtext_witnesses.json"}:
        expected = len(data["works"]) + len(data.get("attachments", [])) + 6
        if pin.get("verified_files") != expected:
            raise ValueError("incomplete verified publication: " + registry_name)
    for r in data["works"]:
        yield effective(r) if registry_name == "torahcloud_editions.json" else r, pin["revision"]


def rows(collection, root=ROOT):
    if collection not in ("judaica-etext-a", "judaica-etext-b"):
        raise ValueError("unknown Judaica tier")
    tier = collection[-1].upper()
    rights = runpy.run_path(str(ROOT / "tool" / "judaica_rights_holds.py"))
    held = rights["holds"](root / "tool")
    receipts = (("torahcloud_editions.json", "torahcloud_revision.json"),
                ("judaica_witnesses.json", "judaica_witnesses_revision.json"),
                ("chabadtext_witnesses.json", "chabadtext_witnesses_revision.json"),
                ("tc_supplement.json", "tc_supplement_revision.json"))
    seen = set()
    for registry_name, receipt_name in receipts:
        for r, revision in _verified_rows(root, registry_name, receipt_name):
            if r["tier"] != tier:
                continue
            if r["id"] in seen:
                raise ValueError("duplicate Judaica reader id")
            seen.add(r["id"])
            if rights["pinned_held"](held, collection + "." + r["id"], r):
                continue
            provider = {"kaufmann-docx": "independent original DOCX-derived witness",
                        "wikisource-he": "revision-pinned Hebrew Wikisource witness",
                        "sefaria-exact": ("independent unreviewed Sefaria community translation" if r.get("quality") == "unreviewed-community-translation" else "independent Sefaria edition")}.get(r.get("kind"), "independent Sefaria edition")
            description = (r["scope"] + "; " + provider + ". "
                           f'{r["nonempty_segments"]} nonempty source segments; '
                           f'{r["empty_segments"]} empty segments.')
            fields = [collection + "." + r["id"], r["language"], max(1, round(r["bytes"]/1000)),
                      r["author_name"], r.get("display_title", r["title"]), r["version"],
                      "|".join((r["path"], r["sha256"], revision)), r["licence"], r["credit"],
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
