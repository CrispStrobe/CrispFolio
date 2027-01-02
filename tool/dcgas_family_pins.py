"""Resolve reviewed DCGAS work-family members to immutable reader pins.

Filename-family identity is only discovery evidence, never passage alignment.
Alternative Greek originals and Arabic translations remain separate witnesses.
"""
import json
from pathlib import Path
from dcgas_index import rows

ROOT = Path(__file__).resolve().parents[1]
FAMILIES = ROOT / "tool/dcgas_full_work_families.json"


def resolve(families, reader_rows):
    reader = {}
    for row in reader_rows:
        if row[0] in reader:
            raise ValueError("duplicate reader edition")
        reader[row[0]] = row
    seen = set()
    result = []
    for family in families["families"]:
        members = []
        for m in family["members"]:
            ident = "dcgas." + m["source"]
            if ident in seen:
                raise ValueError("duplicate family membership")
            seen.add(ident)
            row = reader[ident]
            path, digest, revision = row[6].split("|")
            if (path != m["path"] or row[1] != m["language"]
                    or (row[1], m["role"]) not in (("grc", "orig"), ("ar", "transl"))):
                raise ValueError("family/edition mismatch: " + ident)
            members.append({**m, "reader": ident, "sha256": digest, "revision": revision,
                            "licence": row[7], "status": "immutable-reader-pin"})
        greek = [m["reader"] for m in members if m["language"] == "grc"]
        arabic = [m["reader"] for m in members if m["language"] == "ar"]
        if not greek or not arabic:
            raise ValueError("missing language")
        result.append({"family": family["family"], "relation": family["relation"],
                       "members": members,
                       "candidate_pairs": [{"greek": g, "arabic": a} for g in greek for a in arabic],
                       "reader_passage_promotion": False})
    return {"schema": 1, "licence": "CC-BY-SA-4.0", "tier": "B",
            "source": "DCGAS edition catalogue; individual grants in reader registry",
            "families": result,
            "summary": {"families": len(result), "witnesses": len(seen),
                        "candidate_pairs": sum(len(f["candidate_pairs"]) for f in result)},
            "not_passage_alignment": True}


if __name__ == "__main__":
    print(json.dumps(resolve(json.loads(FAMILIES.read_bytes()), rows()),
                     ensure_ascii=False, indent=2, sort_keys=True))
