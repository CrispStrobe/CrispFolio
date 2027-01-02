"""Reproduce the model's 17 Hebrew/English passage decisions against pinned sources.

Run from the repository root with a local copy of the four published payloads:
  python tool/audit_judaica_passages.py PAYLOAD_ROOT
Rebuild the JSON after an explicit review with --write. No texts are emitted.
The source paths are typed, with one-based array positions. Blank object keys
are significant even though the Sefaria reader omits them from display refs.
"""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import re

TOOL = Path(__file__).resolve().parent
REVISION = "e0f17ffb30d3973de8d2925b1138ec380753521b"
REGISTRY_SHA = "a46ae70dcb9407a927242e984bc142e39662b4b376209d956558298686fc5545"
# Each decision follows comparison of the two complete source leaves. A
# candidate concerns passage boundaries and sense, without word-level claims.
MENORAT = {
    ("i; On Charity", 76): ("candidate", "The order for redeeming family and teacher, the exception for a learned father and the closing rabbinic example correspond."),
    ("i; On Charity", 77): ("heading", "Both leaves contain only the heading introducing the order of redemption."),
    ("i; On Charity", 78): ("partial", "English ends after the sequence of people to redeem. Hebrew continues through rules of precedence and provision for the poor."),
    ("ii; On Prayer", "Birkat Kohanim", 10): ("editorial", "The sequence of congregational responses agrees. English extends the Psalm 57 response beyond the Hebrew quotation and adds verse references."),
    ("ii; On Prayer", "Pesach", "ii", 7): ("abridged", "The search, storage and nullification sequence agrees. The English blessing abbreviates the Hebrew formula and compresses the closing declaration."),
    ("iii; On Repentance", "Laws of Teshuvah", 16): ("candidate", "Both follow the same penitential sequence after apostasy, through immersion, reflection and the closing response to an insult."),
    ("iv; On Humility", "Great is Humility", 20): ("citation", "The narrative about Abraham agrees broadly. Several proof-text references differ, including the final Psalm in Hebrew versus Isaiah in English."),
    ("v; On Fixed Hours of Study", "Seeking Torah", 3): ("citation", "Both include the sale of property for study and the threefold ethical interpretation. The opening reference is Proverbs 3:15 in Hebrew and 3:5 in English."),
    ("vi; On the Commandments", "Laws of mezuzah", 2): ("candidate", "The placement rules, tenant obligations, examples and closing contrast between royal and divine protection follow the same sequence."),
    ("vi; On the Commandments", "Laws of mezuzah", 3): ("unit", "The final dimensional rule uses cubits in Hebrew and handbreadths in English. The unit change affects the substance of the claim."),
    ("Addendum", 7): ("candidate", "The warning about reliance on strength, lion comparison and concluding Goliath example correspond."),
    ("Addendum", 8): ("lexical", "Both discuss the limits of strength. The object David takes from Goliath is a sword in Hebrew and a spear in English."),
    ("x; On Marriage", "The severity of sexual immorality", 10): ("candidate", "The same sequence links personal restraint, the juxtaposition of biblical passages, rabbinic teaching and the closing Hosea quotation."),
    ("xi; On the Education of Children", "Chastisement of love", 1): ("partial", "English ends with the list of three gifts. Hebrew continues through supporting verses and several generations of patriarchal examples."),
}
PARASHAT = {
    ("", 8, 3): ("abridged", "Both discuss the merit of the land and Joshua. English shortens the final question about suppressing the inclination to idolatry and shifts a plural verb to singular."),
    ("", 8, 4): ("citation", "The argument about Moses and the Jordan corresponds. The Deuteronomy citation spans 4:22–23 in Hebrew and 4:22–24 in English."),
    ("", 17, 13): ("candidate", "The discussion follows the same legal interpretation of the midwives narrative, competing pre-Sinai views, sources and final application."),
}
REVIEWS = (
    ("sefaria-tc-c232ae9fac71-he", "sefaria-tc-198be0dfbaaf-en", MENORAT),
    ("sefaria-tc-98a2eaae2792-he", "sefaria-tc-d21e0fd7cda5-en", PARASHAT),
)


def digest(data):
    return hashlib.sha256(data).hexdigest()


def leaves(node, path=()):
    if isinstance(node, str):
        if re.sub(r"<[^>]*>", "", node).strip():
            yield path, node
    elif isinstance(node, list):
        for i, sub in enumerate(node, 1):
            yield from leaves(sub, path + (i,))
    elif isinstance(node, dict):
        for key, sub in node.items():
            yield from leaves(sub, path + (key,))
    else:
        raise ValueError("unexpected source tree node")


def reader_ref(path):
    return ".".join(str(key).strip() for key in path if str(key).strip())


def checked_leaves(payload_root, row):
    data = (payload_root / row["path"]).read_bytes()
    if digest(data) != row["sha256"] or len(data) != row["bytes"]:
        raise ValueError("unreviewed payload for " + row["id"])
    payload = json.loads(data)
    if any(payload.get(k) != row[f] for k, f in (
            ("title", "title"), ("versionTitle", "version"), ("language", "language"),
            ("license", "source_license"))):
        raise ValueError("edition metadata mismatch")
    result = dict(leaves(payload["text"]))
    if len(result) != row["nonempty_segments"]:
        raise ValueError("unexpected nonempty source count")
    return result


def compare(he, en, decisions):
    if set(en) != set(decisions) or not set(en).issubset(he):
        raise ValueError("unreviewed or missing source paths")
    counts = [Counter(map(reader_ref, corpus)) for corpus in (he, en)]
    rows = []
    for path, (classification, reason) in decisions.items():
        ref = reader_ref(path)
        if not ref or any(c[ref] != 1 for c in counts):
            raise ValueError("ambiguous reader reference")
        rows.append({
            "source_path": list(path),
            "reader_ref": ref,
            "he_segment_sha256": digest(he[path].encode("utf-8")),
            "en_segment_sha256": digest(en[path].encode("utf-8")),
            "decision": "candidate" if classification == "candidate" else "abstain",
            "classification": classification,
            "reason": reason,
        })
    return rows


def report(payload_root, tool=TOOL):
    receipt = json.loads((tool / "judaica_witnesses_revision.json").read_bytes())
    registry = (tool / "judaica_witnesses.json").read_bytes()
    if (receipt.get("revision") != REVISION or receipt.get("registry_sha256") != REGISTRY_SHA
            or digest(registry) != REGISTRY_SHA):
        raise ValueError("witness registry or revision has changed, review required")
    editions = {r["id"]: r for r in json.loads(registry)["works"]}
    pairs = []
    for he_id, en_id, decisions in REVIEWS:
        h, e = editions[he_id], editions[en_id]
        he = checked_leaves(payload_root, h)
        en = checked_leaves(payload_root, e)
        rows = compare(he, en, decisions)
        pairs.append({
            "title": h["title"],
            "editions": {
                r["language"]: {k: r[k] for k in ("id", "tier", "licence", "path", "sha256", "version")}
                for r in (h, e)
            },
            "unpaired_hebrew_segments": len(he) - len(rows),
            "passages": rows,
        })
    return {
        "schema": 1,
        "review": "model-assisted passage comparison",
        "scope": "All nonempty English leaves of these two partial editions. Candidates support passage-level comparison only. No human validation, gold labels or word alignments.",
        "path_convention": "Keys preserve exact spelling including the empty key. Arrays use one-based positions. Segment digests cover the UTF-8 bytes of the decoded JSON string, including markup.",
        "revision": REVISION,
        "registry_sha256": REGISTRY_SHA,
        "summary": dict(Counter(r["decision"] for pair in pairs for r in pair["passages"])),
        "pairs": pairs,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("payload_root", type=Path)
    parser.add_argument("--tool", type=Path, default=TOOL, help="directory with the pinned witness registry and receipt")
    parser.add_argument("--output", type=Path, default=TOOL / "judaica_passage_review.json")
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args()
    result = report(args.payload_root, args.tool)
    data = (json.dumps(result, ensure_ascii=False, indent=2) + "\n").encode()
    if args.write:
        args.output.write_bytes(data)
    elif data != args.output.read_bytes():
        raise ValueError("passage review differs from the checked sources or decisions")
    print(json.dumps(result["summary"]))


if __name__ == "__main__":
    main()
