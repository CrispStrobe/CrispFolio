#!/usr/bin/env python3
"""Compare independently mapped titles to local reader registries, no TorahCloud requests."""
import argparse
import json
from pathlib import Path
import re
from collections import Counter

ROOT = Path(__file__).resolve().parent
ALIASES = {
    "Tanya": ["Tanya, Parts 1 and 3"],
    "Ben Ish Hai": ["Ben Ish Hai, Laws"],
    "Ben Ish Hai, Derashot": ["Ben Ish Hai, Sermons"],
    "Sha'arei Orah": [],  # Gikatilla and the Mitteler Rebbe are distinct works
}
AMBIGUOUS = {"Sha'arei Orah", "Aderet Eliyahu", "Menorat HaMaor", "Torat Chaim"}
SPLIT = {"Ben Ish Hai": "Ben Ish Hai, Laws", "Ben Ish Hai Drashot": "Ben Ish Hai, Sermons"}
SOURCES = ("sefaria_library_works.json", "sefaria_hebrew_works.json", "sefaria_vocalized_works.json",
           "sefaria_bible_works.json", "hq_hebrew_works.json", "hebrew_wikisource.json")


def reconcile(root=ROOT, hf_works=None):
    targets = json.loads((root / "torahcloud_targets.json").read_text())
    registry = json.loads((root / "torahcloud_editions.json").read_text())
    current = {}
    for filename in SOURCES:
        for row in json.loads((root / filename).read_text())["works"]:
            current.setdefault(row["title"], []).append({
                "registry": filename, "id": row.get("id") or row.get("work_id"),
                "title": row["title"], "licence": row.get("licence"),
                "edition": row.get("edition_title") or row.get("edition") or row.get("source", {}).get("versionTitle"),
            })
    base = (root.parent / "packages/folio_import/lib/src/works/sefaria.g.dart").read_text()
    result = []
    for shelf, pairs in targets.items():
        for label, canonical in pairs:
            row = dict(shelf=shelf, label=label, candidate_title=canonical)
            if shelf in ("Mishnah", "Talmud Bavli"):
                prefix = "sefaria.mishnah." if shelf == "Mishnah" else "sefaria.bavli."
                entries = [line.split("\t") for line in base.splitlines()
                           if line.startswith(prefix) and f"/Seder%20{canonical}/" in line]
                row.update(status="tractate_inventory", registered_tractates=[e[0] for e in entries],
                           reader_licences=sorted({e[7] or "unresolved" for e in entries}),
                           note="Registered rows only, not a complete or rights-verified seder claim.")
            elif label in AMBIGUOUS:
                row.update(status="identity_review", note="Homonymous works; confirm author/edition first.")
            else:
                titles = [canonical] + ALIASES.get(canonical, [])
                if label in SPLIT:
                    titles = [SPLIT[label]]
                existing = [v for title in titles for v in current.get(title, [])]
                additions = [r["id"] for r in registry["works"] if
                             r.get("display_title", r["title"]) in titles or r["title"] == canonical and label not in SPLIT]
                hf = [r["id"] for r in (hf_works or []) if r.get("title") in titles]
                row.update(reader_matches=existing, hf_work_matches=hf, verified_new_editions=additions,
                           status="new_verified" if additions else "reader_candidate" if existing or hf else "unresolved")
            result.append(row)
    if len(result) != 81 or len({(r["shelf"], r["label"]) for r in result}) != 81:
        raise ValueError("catalogue scope drift")
    return {"scope": "title-level discovery; source editions individually verified in torahcloud_editions.json",
            "checked": registry["checked"], "counts": dict(Counter(r["status"] for r in result)), "entries": result}


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--hf-works", type=Path)
    p.add_argument("--output", type=Path)
    a = p.parse_args()
    hf = [json.loads(l) for l in a.hf_works.read_text().splitlines()] if a.hf_works else []
    report = reconcile(hf_works=hf)
    text = json.dumps(report, ensure_ascii=False, indent=2) + "\n"
    if a.output:
        a.output.write_text(text)
    else:
        print(text)
