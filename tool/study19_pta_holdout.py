"""Frozen Greek patristic retrieval panel. Never reads citation labels as gold."""
import argparse
from collections import Counter, defaultdict
from hashlib import sha256
import json
import math
from pathlib import Path
import re
import subprocess
import unicodedata
import xml.etree.ElementTree as ET

from study19_blind_review import PROTOCOL as REVIEW_PROTOCOL, canonical_digest, template, score_panel

PROTOCOL = "study19-pta-holdout-v1"
DATASET = "PatristicTextArchive/pta_data"
REVISION = "524eb9763b1181bc9f14edf52943bfe2f7a43aed"
WINDOW = 36
AUTHORS_PER_ROLE = 6
SOURCES_PER_AUTHOR = 60
QUERIES_PER_AUTHOR = 4
BUDGET = 10
GREEK_PRESET = 'ὁ ἡ τό τοῦ τῆς τῷ τῇ τόν τήν οἱ αἱ τά τῶν τοῖς ταῖς τούς τάς καί δέ τε μέν γάρ ἐν εἰς ἐκ ἐξ ἀπό πρός διά'.split()
METHODS = ("no_exclusions", "legacy_top10", "greek_preset", "source_df_10pct", "bm25")
TEI = "{http://www.tei-c.org/ns/1.0}"
LANG = "{http://www.w3.org/XML/1998/namespace}lang"
LICENCES = {
    f"https://creativecommons.org/licenses/{kind}/{version}/": f"CC-{kind.upper()}-{version}"
    for kind in ("by", "by-sa") for version in ("3.0", "4.0")
} | {"https://creativecommons.org/publicdomain/zero/1.0/": "CC0-1.0"}
SKIP = {"note", "rdg", "fw", "ref", "bibl", "gap", "del", "figure", "head"}
BLOCKS = {"p", "div", "l", "ab", "lg"}


def priority(*parts):
    return canonical_digest([PROTOCOL, REVISION, *parts])


def dump(path, obj):
    path.write_text(json.dumps(obj, ensure_ascii=False, sort_keys=True, indent=2) + "\n", encoding="utf-8")


def read(path):
    return json.loads(path.read_text(encoding="utf-8"))


def tag(node):
    return node.tag.split("}")[-1]


def reading(node):
    """Visible editorial reading only; no attributes, apparatus or catalogued references."""
    name = tag(node)
    if name in SKIP:
        return ""
    if name in {"app", "choice"}:
        preferred = ("lem",) if name == "app" else ("orig", "sic", "corr", "reg")
        for choice in preferred:
            found = node.find(TEI + choice)
            if found is not None:
                return reading(found)
        return ""
    parts = [" " if name in BLOCKS else "", node.text or ""]
    for child in node:
        parts.extend((reading(child), child.tail or ""))
    parts.append(" " if name in BLOCKS else "")
    return "".join(parts)


def tokens(text):
    result, current = [], []
    for c in unicodedata.normalize("NFC", text):
        cat = unicodedata.category(c)
        if cat.startswith("L") or (cat.startswith("M") and current):
            current.append(c)
        elif current:
            result.append("".join(current))
            current = []
    if current:
        result.append("".join(current))
    return result


def eligible_work(path, root):
    rel = path.relative_to(root).as_posix()
    match = re.fullmatch(r"data/(pta\d+)/(pta\d+)/(pta\d+\.pta\d+)\.pta-grc1\.xml", rel)
    if match is None:
        return None
    author, work_dir, work = match.groups()
    if work != f"{author}.{work_dir}":
        return None
    raw = path.read_bytes()
    doc = ET.fromstring(raw)
    header = doc.find(TEI + "teiHeader")
    if header is None:
        return None
    keys = {el.get("key") for el in header.findall(f".//{TEI}titleStmt/{TEI}author/{TEI}persName")}
    if keys != {author}:
        return None
    urls = {el.get("target", "").replace("http://", "https://", 1).rstrip("/") + "/"
            for el in header.findall(f".//{TEI}publicationStmt/{TEI}availability/{TEI}licence")}
    if len(urls) != 1 or next(iter(urls)) not in LICENCES:
        return None
    licence_url = next(iter(urls))
    editions = [el for el in doc.findall(f"./{TEI}text/{TEI}body/{TEI}div")
                if el.get("type") == "edition" and el.get(LANG) == "grc"]
    if len(editions) != 1:
        return None
    words = tokens(reading(editions[0]))
    windows = [words[i:i + WINDOW] for i in range(0, len(words) - WINDOW + 1, WINDOW)]
    if len(windows) < SOURCES_PER_AUTHOR:
        return None
    credit = header.find(f".//{TEI}titleStmt")
    attribution = " ".join(" ".join(credit.itertext()).split()) if credit is not None else work
    return {"author": author, "work": work, "path": rel, "sha256": sha256(raw).hexdigest(),
            "attribution": attribution,
            "licence": LICENCES[licence_url], "licence_url": licence_url,
            "token_count": len(words), "windows": windows}


def prepare(root, out):
    revision = subprocess.check_output(["git", "-C", str(root), "rev-parse", "HEAD"], text=True).strip()
    if revision != REVISION or subprocess.check_output(
            ["git", "-C", str(root), "status", "--porcelain"], text=True).strip():
        raise ValueError("Checkout must match the clean frozen PTA revision")
    works = defaultdict(list)
    for path in sorted((root / "data").glob("pta*/pta*/*.pta-grc1.xml")):
        work = eligible_work(path, root)
        if work is not None:
            works[work["author"]].append(work)
    if len(works) < AUTHORS_PER_ROLE * 2:
        raise ValueError(f"Only {len(works)} eligible attributed authors; do not reduce the preregistered panel")
    authors = sorted(works, key=lambda a: priority("author", a))[:AUTHORS_PER_ROLE * 2]
    selected, rows = [], []
    for i, author in enumerate(authors):
        role = "source" if i < AUTHORS_PER_ROLE else "query"
        count = SOURCES_PER_AUTHOR if role == "source" else QUERIES_PER_AUTHOR
        work = min(works[author], key=lambda w: priority("work", w["work"]))
        windows = work.pop("windows")
        selected.append(work | {"role": role, "total_windows": len(windows)})
        chosen = sorted(sorted(range(len(windows)), key=lambda j: priority("window", work["work"], j))[:count])
        for number in chosen:
            words = windows[number]
            rows.append({"role": role, "author": author, "work": work["work"],
                         "id": f'{work["work"]}#{number:06d}', "token_start": number * WINDOW,
                         "token_end": (number + 1) * WINDOW, "tokens": words,
                         "licence": work["licence"], "token_sha256": canonical_digest(words)})
    meta = {"protocol": PROTOCOL, "dataset": DATASET, "revision": REVISION,
            "window_tokens": WINDOW, "budget": BUDGET, "eligible_authors": len(works),
            "works": selected, "windows": [{k: v for k, v in row.items() if k != "tokens"} for row in rows]}
    meta["manifest_sha256"] = canonical_digest(meta)
    out.mkdir(parents=True, exist_ok=True)
    dump(out / "manifest.json", meta)
    dump(out / "private-input.json", rows)
    print(f"{len(works)} eligible authors; froze {sum(r['role']=='source' for r in rows)} source and "
          f"{sum(r['role']=='query' for r in rows)} query windows")
    return meta, rows


def folded(word):
    return "".join(c for c in unicodedata.normalize("NFD", word.casefold())
                   if not unicodedata.category(c).startswith("M"))


def bm25(rows):
    sources = {r["id"]: Counter(map(folded, r["tokens"])) for r in rows if r["role"] == "source"}
    queries = {r["id"]: set(map(folded, r["tokens"])) for r in rows if r["role"] == "query"}
    n = len(sources)
    df = Counter(term for counts in sources.values() for term in counts)
    mean_len = sum(sum(c.values()) for c in sources.values()) / n
    rankings, candidates = {}, {}
    for q, terms in queries.items():
        scores = {}
        for src, counts in sources.items():
            norm = 1.2 * (0.25 + 0.75 * sum(counts.values()) / mean_len)
            score = sum(math.log1p((n - df[t] + 0.5) / (df[t] + 0.5)) *
                        counts[t] * 2.2 / (counts[t] + norm)
                        for t in sorted(terms & counts.keys()))
            if score > 0:
                scores[src] = score
        rankings[q] = sorted(scores, key=lambda src: (-scores[src], src))[:BUDGET]
        candidates[q] = len(scores)
    return {"rankings": rankings, "candidate_counts": candidates,
            "config": {"k1": 1.2, "b": 0.75, "query_tf": "binary", "normalization": "NFD-casefold-strip-marks"}}


def validated_panel(receipt):
    manifest = receipt["manifest"]
    digest = manifest["manifest_sha256"]
    if (manifest["protocol"] != PROTOCOL or manifest["revision"] != REVISION or
            manifest["dataset"] != DATASET or manifest["window_tokens"] != WINDOW or
            manifest["budget"] != BUDGET or
            canonical_digest({k: v for k, v in manifest.items() if k != "manifest_sha256"}) != digest):
        raise ValueError("Unexpected or changed frozen manifest")
    sources = {r["id"]: r for r in manifest["windows"] if r["role"] == "source"}
    queries = {r["id"]: r for r in manifest["windows"] if r["role"] == "query"}
    if (len(sources) != AUTHORS_PER_ROLE * SOURCES_PER_AUTHOR or
            len(queries) != AUTHORS_PER_ROLE * QUERIES_PER_AUTHOR or
            len(manifest["windows"]) != len(sources) + len(queries) or sources.keys() & queries.keys() or
            {w["author"] for w in sources.values()} & {w["author"] for w in queries.values()}):
        raise ValueError("Incomplete panel or author leakage")
    runs = receipt["methods"]
    if set(runs) != set(METHODS):
        raise ValueError("Missing or unexpected method")
    rankings = {}
    for method, run in runs.items():
        expected = ({"k1": 1.2, "b": 0.75, "query_tf": "binary", "normalization": "NFD-casefold-strip-marks"}
                    if method == "bm25" else
                    {"legacy_top_n": 10 if method == "legacy_top10" else 0,
                     "exclude_terms": GREEK_PRESET if method == "greek_preset" else [],
                     "max_source_df_ratio": 0.1 if method == "source_df_10pct" else None,
                     "min_shared_terms": 2, "sound_weight": 0, "concept_bridge": False})
        if run.get("config") != expected:
            raise ValueError(f"Changed fixed method configuration: {method}")
        ranks, counts = run["rankings"], run["candidate_counts"]
        if set(ranks) != set(queries) or set(counts) != set(queries):
            raise ValueError("Different query universe")
        for q, returned in ranks.items():
            if (not isinstance(returned, list) or len(returned) > BUDGET or
                    len(set(returned)) != len(returned) or not set(returned) <= sources.keys() or
                    type(counts[q]) is not int or not len(returned) <= counts[q] <= len(sources)):
                raise ValueError("Invalid ranking or candidate count")
        rankings[method] = ranks
    pairs = {(q, s) for ranks in rankings.values() for q, returned in ranks.items() for s in returned}
    lookup = {(q, s): priority("pair", digest, q, s) for q, s in pairs}
    panel_id = canonical_digest({"protocol": PROTOCOL, "manifest_sha256": digest, "methods": runs})
    panel = {"protocol": REVIEW_PROTOCOL, "panel_id": panel_id, "dataset": DATASET,
             "revision": REVISION, "review_budget_per_query": BUDGET, "manifest_sha256": digest,
             "pairs": sorted(({"pair_id": pid, "query_id": q, "source_id": s}
                              for (q, s), pid in lookup.items()), key=lambda x: x["pair_id"])}
    return panel, rankings, lookup


def pool(out):
    manifest, rows = read(out / "manifest.json"), read(out / "private-input.json")
    private = {r["id"]: r for r in rows}
    if len(private) != len(rows) or set(private) != {w["id"] for w in manifest["windows"]}:
        raise ValueError("Private input and manifest disagree")
    for item in manifest["windows"]:
        row = private[item["id"]]
        if ({k: v for k, v in row.items() if k != "tokens"} != item or
                canonical_digest(row["tokens"]) != item["token_sha256"] or len(row["tokens"]) != WINDOW):
            raise ValueError("Private text does not match frozen window")
    methods = read(out / "anchors.json")
    if set(methods) != set(METHODS) - {"bm25"}:
        raise ValueError("Unexpected anchor methods")
    methods["bm25"] = bm25(rows)
    receipt = {"manifest": manifest, "methods": methods}
    panel, _, _ = validated_panel(receipt)
    dump(out / "ranking-receipt.json", receipt)
    dump(out / "blind-panel.json", panel)
    dump(out / "reviewer-template.json", template(panel))
    print(f"{len(panel['pairs'])} distinct pairs require two independent human judgments")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    prep = commands.add_parser("prepare")
    prep.add_argument("checkout", type=Path)
    prep.add_argument("out", type=Path)
    pooling = commands.add_parser("pool")
    pooling.add_argument("out", type=Path)
    evidence = commands.add_parser("evidence")
    evidence.add_argument("out", type=Path)
    evidence.add_argument("packet", type=Path)
    score = commands.add_parser("score")
    score.add_argument("out", type=Path)
    score.add_argument("reviewer_one", type=Path)
    score.add_argument("reviewer_two", type=Path)
    score.add_argument("--adjudicator", type=Path)
    args = parser.parse_args()
    if args.command == "prepare":
        prepare(args.checkout, args.out)
    elif args.command == "pool":
        pool(args.out)
    elif args.command == "evidence":
        receipt = read(args.out / "ranking-receipt.json")
        panel, _, _ = validated_panel(receipt)
        manifest = read(args.out / "manifest.json")
        if manifest != receipt["manifest"]:
            raise ValueError("Evidence manifest does not match panel")
        raw_rows = read(args.out / "private-input.json")
        rows = {r["id"]: r for r in raw_rows}
        expected = {r["id"]: r for r in manifest["windows"]}
        if len(rows) != len(raw_rows) or set(rows) != set(expected):
            raise ValueError("Evidence window universe mismatch")
        for rid, row in rows.items():
            if ({k: v for k, v in row.items() if k != "tokens"} != expected[rid] or
                    canonical_digest(row["tokens"]) != expected[rid]["token_sha256"]):
                raise ValueError("Evidence digest mismatch")
        works = {w["work"]: w for w in manifest["works"]}
        def evidence_for(rid):
            row = rows[rid]
            work = works[expected[rid]["work"]]
            return {"text": " ".join(row["tokens"]), "work": work["work"],
                    "licence": work["licence"], "attribution": work["attribution"],
                    "source": f"https://github.com/{DATASET}/blob/{REVISION}/{work['path']}"}
        dump(args.packet, panel | {"pairs": [p | {"query": evidence_for(p["query_id"]),
                                                   "source": evidence_for(p["source_id"])}
                                             for p in panel["pairs"]]})
    else:
        panel, rankings, lookup = validated_panel(read(args.out / "ranking-receipt.json"))
        result, needs_adjudication = score_panel(
            panel, rankings, lookup, read(args.reviewer_one), read(args.reviewer_two),
            read(args.adjudicator) if args.adjudicator else None)
        dump(args.out / "adjudication-receipt.json", result)
        dump(args.out / "adjudicator-template.json", template(panel, only=needs_adjudication))


if __name__ == "__main__":
    main()
