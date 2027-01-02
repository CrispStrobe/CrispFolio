#!/usr/bin/env python3
"""Replay a frozen same-print Dux pilot and export review candidates."""

import argparse
from collections import Counter, defaultdict
from difflib import SequenceMatcher
import gzip
from hashlib import sha256
import json
from pathlib import Path
import re
from statistics import median
import struct
import unicodedata

from align_copies import provider_pages
from collate import body_rows_of, paired
from consensus import line_consensus
from salamanca_score import edit_distance

FAMILIES = {
    "munich": "ppocrv6",
    "bamberg": "ppocrv6",
    "regensburg": "ppocrv6",
    "paris": "gallica-alto",
}
ABBREVIATION = re.compile(r"[ꝑꝓꝗꝙꝛꝝꝟꝫꝬꝭꝯ⁊ꝰ\u0303\u0304\u0305]")


def read(path):
    return json.loads(path.read_bytes())


def write(path, value):
    path.write_text(
        json.dumps(value, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )


def canonical(text):
    return " ".join(unicodedata.normalize("NFC", text).split())


def marked(text):
    return bool(ABBREVIATION.search(unicodedata.normalize("NFD", text)))


def freeze_groups(split):
    seen = defaultdict(set)
    excluded = set().union(*split["exclusionsByBambergScan"].values())
    for group in split["pages"]:
        witnesses = group["witnesses"]
        if group["split"] != "holdout" or witnesses.keys() != FAMILIES.keys():
            raise ValueError(f"Invalid witness inventory for {group['id']}")
        if witnesses["bamberg"]["scan"] in excluded:
            raise ValueError(f"Known prior exposure to {group['id']}")
        for name, witness in witnesses.items():
            scan = witness["scan"]
            if type(scan) is not int or scan <= 0 or scan in seen[name]:
                raise ValueError(f"Invalid or repeated {name} scan in {group['id']}")
            seen[name].add(scan)
    if Counter(group["book"] for group in split["pages"]) != {
        "I": 4,
        "II": 4,
        "III": 4,
    }:
        raise ValueError("Expected four holdout groups per book")
    return seen


def pack_anchors(path, v2, wanted):
    """Read exact packed passage IDs and the digest-bound v2 boundary codes."""
    data = gzip.decompress(path.read_bytes())
    if data[:8] != b"FOLIO1\n\n":
        raise ValueError("Expected a compressed FOLIO1 pack")
    size = struct.unpack_from("<I", data, 8)[0]
    header = json.loads(data[12 : 12 + size])
    offset = (15 + size) & ~3

    def section(name):
        start, length = header["sections"][name]
        return data[offset + start : offset + start + length]

    def integers(name):
        return [v for (v,) in struct.iter_unpack("<I", section(name))]

    text, offsets = section("refs.s"), integers("refs.o")
    refs = [text[a:b].decode() for a, b in zip(offsets, offsets[1:])]
    edition = header["info"]["id"]
    boundary = next(row for row in read(v2) if row["id"] == edition)
    digest = sha256(data).hexdigest()
    if digest != boundary["source_sha256"]:
        raise ValueError("Reading-v2 boundary map does not match the source pack")
    by_start = {
        s: (r, c)
        for s, r, c in zip(
            integers("starts")[:-1], refs, boundary["boundaries"], strict=True
        )
    }
    anchors, sizes = {}, {}
    for row in json.loads(section("annotations")):
        details = row.get("d", {})
        if row["t"] == "page" and int(details.get("scan", 0)) in wanted:
            sizes[int(details["scan"])] = [
                int(details["width"]),
                int(details["height"]),
            ]
        if (
            row["t"] == "line"
            and details.get("region") == "MainZone"
            and row["s"] in by_start
        ):
            ref, code = by_start[row["s"]]
            if int(ref.split(".")[0]) in wanted:
                anchors[details["id"]] = (ref, code)
    return edition, digest, anchors, sizes


def comparison_rows(base, peers):
    rows = body_rows_of(base)
    matches = {w: paired(rows, body_rows_of(page)) for w, page in peers.items()}
    for i, (_, _, row) in enumerate(rows):
        evidence = {"munich": row} | {
            w: aligned[i][2] for w, aligned in matches.items() if i in aligned
        }
        yield row["id"], (line_consensus("munich", evidence, FAMILIES), evidence)


def prepare(args):
    split = read(args.split)
    needed = freeze_groups(split)
    paths = {key: Path(path) for key, path in args.source}
    if (
        paths.keys() != FAMILIES.keys()
        or len(paths) != len(args.source)
        or args.expansion_limit < 0
    ):
        raise ValueError(
            "Require one source per witness and a nonnegative expansion limit"
        )
    sources = {}
    for key, path in paths.items():
        if path.is_file():
            sources[key] = {
                p["scan"]: p for p in provider_pages(path) if p["scan"] in needed[key]
            }
        else:
            sources[key] = {
                scan: read(path / f"{scan:05d}.json") for scan in needed[key]
            }
    edition, digest, anchors, sizes = pack_anchors(args.pack, args.v2, needed["munich"])
    boundaries, windows, pages = [], [], []
    for group in split["pages"]:
        copies = {
            k: sources[k][v["scan"]]
            for k, v in group["witnesses"].items()
            if v["status"] != "reserved-unverified-offset"
        }
        main = copies.pop("munich")
        aligned = dict(comparison_rows(main, copies))
        lines = []
        for row in main["lines"]:
            identifier = row["id"]
            if identifier not in anchors or not row["prediction"].strip():
                continue
            ref, code = anchors[identifier]
            text = canonical(row["prediction"])
            result, evidence = aligned.get(
                identifier, ({"candidate": text, "decisions": []}, {})
            )
            lines.append(
                {
                    "id": identifier,
                    "sourceRef": ref,
                    "diplomatic": text,
                    "bbox": row["bbox"],
                    "consensus": canonical(result["candidate"]),
                    "reading": text.replace("ſ", "s"),
                    "v2Before": code,
                    "matches": {k: v["id"] for k, v in evidence.items()},
                    "changes": [],
                    "consensusEvidence": [
                        d
                        for d in result["decisions"]
                        if d["status"] == "proposed-change"
                    ],
                }
            )
        lines.sort(key=lambda row: int(row["sourceRef"].split(".")[1]))
        if len(lines) < 20:
            raise ValueError(f"Incomplete body on {group['id']}")
        selected = 0
        for i, line in enumerate(lines):
            text = line["consensus"]
            if i + 1 < len(lines):
                other = lines[i + 1]
                boundaries.append(
                    {"id": line["id"], "left": text, "right": other["consensus"]}
                )
                line["joinsNext"] = other["v2Before"] in "idh"
            if marked(text) and selected < args.expansion_limit:
                left = lines[i - 1]["consensus"][-54:].strip() if i else ""
                right = (
                    lines[i + 1]["consensus"][:54].strip() if i + 1 < len(lines) else ""
                )
                window = " ".join(part for part in (left, text, right) if part)
                if len(window.encode()) <= 511:
                    windows.append(
                        {
                            "id": line["id"],
                            "text": window,
                            "start": len(left) + bool(left),
                            "length": len(text),
                        }
                    )
                    selected += 1
        control = next(
            (
                line
                for line in lines
                if not marked(line["consensus"])
                and len(line["consensus"].encode()) <= 511
            ),
            None,
        )
        if control:
            text = control["consensus"]
            windows.append(
                {
                    "id": control["id"],
                    "text": text,
                    "start": 0,
                    "length": len(text),
                    "control": True,
                }
            )
        pages.append(
            group
            | {"imageSize": sizes[group["witnesses"]["munich"]["scan"]], "lines": lines}
        )
    args.output.mkdir(parents=True, exist_ok=False)
    write(
        args.output / "prepared.json",
        {
            "sourceWitness": "munich",
            "sourceEdition": edition,
            "sourcePackSha256": digest,
            "splitSha256": sha256(args.split.read_bytes()).hexdigest(),
            "pages": pages,
        },
    )
    write(
        args.output / "panel.json", {"abbreviations": windows, "boundaries": boundaries}
    )
    print(
        f"{len(pages)} groups, {len(boundaries)} boundaries, {len(windows)} expansion windows"
    )


def layout_candidates(page, *, consecutive=False):
    """Flag non-body lines immediately above the body or a nearer candidate."""
    body = sorted(
        (
            row
            for row in page["lines"]
            if row["region"] == "body" and row["prediction"].strip()
        ),
        key=lambda row: row["bbox"][1],
    )
    if len(body) < 8:
        return []
    top = body[:20]
    typical_width = median(row["bbox"][2] - row["bbox"][0] for row in top)
    typical_height = median(row["bbox"][3] - row["bbox"][1] for row in top)
    candidates = []
    remaining = {
        row["id"]: row
        for row in page["lines"]
        if row["region"] in ("other", "running-head")
        and len(row["prediction"].strip()) >= 30
    }
    frontier = [(top[0], 0)]
    while frontier:
        below, depth = frontier.pop(0)
        anchor_left, anchor_top, anchor_right, anchor_bottom = below["bbox"]
        neighbors = []
        for row in remaining.values():
            left, upper, right, bottom = row["bbox"]
            overlap = min(right, anchor_right) - max(left, anchor_left)
            center_gap = (anchor_top + anchor_bottom - upper - bottom) / 2
            if (
                overlap >= 0.67 * typical_width
                and 0 < center_gap <= 1.5 * typical_height
            ):
                candidate = {
                    "id": row["id"],
                    "bbox": row["bbox"],
                    "text": row["prediction"],
                    "priorRegion": row["region"],
                }
                if consecutive:
                    candidate.update(depth=depth + 1, belowLine=below["id"])
                candidates.append(candidate)
                neighbors.append(row)
        for row in neighbors:
            del remaining[row["id"]]
            if consecutive:
                frontier.append((row, depth + 1))
    return candidates


def propose_layout(args):
    doc = read(args.prepared)
    proposals = []
    for group in doc["pages"]:
        witness = group["witnesses"]["munich"]
        rows = layout_candidates(read(args.munich / f"{witness['scan']:05d}.json"))
        for row in rows:
            first = group["lines"][0]
            row.update(
                group=group["id"],
                beforeSourceRef=first["sourceRef"],
                source=witness["url"],
            )
            proposals.append(row)
            first["changes"].append(
                {
                    "kind": "layout-omission",
                    "before": "",
                    "after": row["text"],
                    "status": "pending",
                    "sourceLine": row["id"],
                }
            )
    doc["layoutCandidates"] = proposals
    write(args.output, doc)
    print(f"{len(proposals)} possible first-body-line omissions")


def expansion_edits(window, prediction):
    before = list(re.finditer(r"\S+", window["text"]))
    after = canonical(prediction).split()
    start, stop = window["start"], window["start"] + window["length"]
    for op, a, b, c, d in SequenceMatcher(
        None, [m[0] for m in before], after, autojunk=False
    ).get_opcodes():
        if op != "equal":
            old = " ".join(m[0] for m in before[a:b])
            inside = (
                a < b and before[a].start() >= start and before[b - 1].end() <= stop
            )
            yield {
                "kind": "expansion" if inside and marked(old) else "unmarked-edit",
                "before": old,
                "after": " ".join(after[c:d]),
                "status": "pending",
                "insideLine": inside,
            }


def interpret(args):
    doc, panel = read(args.prepared), read(args.panel)
    receipt = read(args.predictions / "receipt.json")
    if receipt["panel_sha256"] != sha256(args.panel.read_bytes()).hexdigest():
        raise ValueError("Prediction receipt does not match the panel")
    predictions = {}
    for name in ("expansions", "boundaries"):
        rows = read(args.predictions / f"{name}.json")
        expected = panel["abbreviations" if name == "expansions" else name]
        if [r["id"] for r in rows] != [r["id"] for r in expected]:
            raise ValueError(f"Unexpected {name} row sequence")
        predictions[name] = {r["id"]: r for r in rows}
    windows = {w["id"]: w for w in panel["abbreviations"]}
    counts = Counter()
    for group in doc["pages"]:
        for line in group["lines"]:
            identifier = line["id"]
            changes = line["changes"]
            if line["consensus"] != line["diplomatic"]:
                changes.append(
                    {
                        "kind": "consensus-glyphs",
                        "before": line["diplomatic"],
                        "after": line["consensus"],
                        "status": "pending",
                    }
                )
            if identifier in predictions["boundaries"]:
                result = predictions["boundaries"][identifier]
                line["canineJoin"] = result["join"]
                if result["join"] != line["joinsNext"]:
                    changes.append(
                        {
                            "kind": "join",
                            "before": "join" if line["joinsNext"] else "separate",
                            "after": "join" if result["join"] else "separate",
                            "status": "pending",
                            "score": result["score"],
                        }
                    )
            if identifier in windows:
                edits = list(
                    expansion_edits(
                        windows[identifier],
                        predictions["expansions"][identifier]["prediction"],
                    )
                )
                changes.extend(e for e in edits if e["insideLine"])
                line["byt5Control"] = windows[identifier].get("control", False)
                counts["context-edits"] += sum(not e["insideLine"] for e in edits)
            counts.update(c["kind"] for c in changes)
            counts["lines-queued"] += bool(changes)
    doc["predictionReceipt"] = receipt
    doc["reviewCounts"] = dict(counts)
    write(args.output, doc)
    print(dict(counts))


def score(args):
    doc, gold = read(args.prepared), read(args.gold)
    lines = {
        line["id"]: (group["id"], line)
        for group in doc["pages"]
        for line in group["lines"]
    }
    seen = set()
    page_scores = defaultdict(Counter)
    joins = {name: Counter() for name in ("v2", "canine")}
    expansion_counts = Counter()
    for reference in gold["lines"]:
        identifier = reference["id"]
        if identifier in seen or identifier not in lines:
            raise ValueError(f"Duplicate or unknown reference line {identifier}")
        seen.add(identifier)
        if reference.get("unclear") or not reference.get("text"):
            continue
        group, line = lines[identifier]
        expected = canonical(reference["text"])
        result = page_scores[group]
        result["lines"] += 1
        result["characters"] += len(expected)
        for name in ("diplomatic", "consensus"):
            result[name] += edit_distance(expected, line[name])
            result[f"{name}LongSFold"] += edit_distance(
                expected.replace("ſ", "s"), line[name].replace("ſ", "s")
            )
        for span in reference.get("expansions", []):
            expansion_counts["annotated"] += 1
            before, after = canonical(span["before"]), canonical(span["after"])
            if before not in line["consensus"].split():
                continue
            expansion_counts["literalAnchor"] += 1
            if "byt5Control" not in line:
                continue
            expansion_counts["scored"] += 1
            proposals = [
                edit["after"]
                for edit in line["changes"]
                if edit["kind"] == "expansion" and canonical(edit["before"]) == before
            ]
            if after in proposals:
                expansion_counts["exact"] += 1
            elif proposals:
                expansion_counts["incorrect"] += 1
            else:
                expansion_counts["missed"] += 1
        if type(reference.get("joinNext")) is bool:
            for name, key in (("v2", "joinsNext"), ("canine", "canineJoin")):
                if key in line:
                    actual, target = line[key], reference["joinNext"]
                    joins[name][
                        "tp"
                        if target and actual
                        else "fp"
                        if actual
                        else "fn"
                        if target
                        else "tn"
                    ] += 1
    denominator = sum(row["characters"] for row in page_scores.values())
    totals = {
        name: sum(row[name] for row in page_scores.values())
        for name in (
            "diplomatic",
            "consensus",
            "diplomaticLongSFold",
            "consensusLongSFold",
            "lines",
        )
    }
    write(
        args.output,
        {
            "referenceStatus": gold["status"],
            "totalBodyLines": len(lines),
            "suppliedLines": len(seen),
            "scoreableCharacters": denominator,
            "totals": totals,
            "cer": {
                name: totals[name] / denominator if denominator else None
                for name in (
                    "diplomatic",
                    "consensus",
                    "diplomaticLongSFold",
                    "consensusLongSFold",
                )
            },
            "pages": page_scores,
            "joins": joins,
            "expansions": expansion_counts,
            "observedLayoutOmissions": gold.get("omissions", []),
        },
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="action", required=True)
    for name, fn, args in [
        ("prepare", prepare, ("split", "pack", "v2", "output")),
        ("interpret", interpret, ("prepared", "panel", "predictions", "output")),
        ("score", score, ("prepared", "gold", "output")),
        ("layout", propose_layout, ("prepared", "munich", "output")),
    ]:
        command = sub.add_parser(name)
        command.set_defaults(run=fn)
        for field in args:
            command.add_argument(field, type=Path)
        if name == "prepare":
            command.add_argument(
                "--source",
                nargs=2,
                action="append",
                metavar=("WITNESS", "PATH"),
                required=True,
            )
            command.add_argument("--expansion-limit", type=int, default=8)
    args = parser.parse_args()
    args.run(args)


if __name__ == "__main__":
    main()
