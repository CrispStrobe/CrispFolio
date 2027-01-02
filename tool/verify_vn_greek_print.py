#!/usr/bin/env python3
"""Compare image-first Greek samples with pinned TEI witnesses, without OCR."""
import argparse
from difflib import SequenceMatcher
import hashlib
import json
from pathlib import Path
import re
import unicodedata
import urllib.request

from mirror_vetera_commentaries import ID, NS, RIGHTS, check, xml
from verify_vetera_deane_sample import edit

SAMPLES = Path(__file__).with_name("vn_greek_print_samples.json")
REPORT = Path(__file__).with_name("vn_greek_print_report.json")


def read_pinned(path, source, fetch):
    if not path.exists() and fetch:
        req = urllib.request.Request(source["url"], headers={"User-Agent": "CrispFolio print review/1.0"})
        with urllib.request.urlopen(req, timeout=120) as response:
            data = response.read(source["bytes"] + 1)
        check(data, source)
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
        return data
    data = path.read_bytes()
    check(data, source)
    return data


def tokens(text):
    # casefold() converts iota subscript to a separate letter, unlike lower().
    text = unicodedata.normalize("NFD", text.lower().replace("ς", "σ").replace("ϑ", "θ"))
    return re.findall(r"(?:[α-ω][\u0300-\u036f]*)+", text)


def plain(words):
    return [re.sub("[\u0300-\u036f]", "", word) for word in words]


def prose(element):
    if element.tag == NS + "note":
        return ""
    if element.tag == NS + "lb":
        return " "
    return (element.text or "") + "".join(prose(c) + (c.tail or "") for c in element)


def witness(data, licence):
    root = xml(data)
    if not any(el.get("target") == RIGHTS[licence] for el in root.iter(NS + "licence")):
        raise ValueError("licence differs from TEI")
    body = root.find(NS + "text/" + NS + "body")
    words, sections = [], []
    # The upstream First1K text has no VN sections. Preserve that distinction.
    section_by_p = {}
    for parent in body.iter(NS + "div"):
        if parent.get(ID, "").startswith("section-"):
            for p in parent.iter(NS + "p"):
                section_by_p[p] = parent.get(ID)
    for p in body.iter(NS + "p"):
        text = re.sub(r"-\s*\n\s*", "", prose(p)).replace("|", "")
        part = tokens(text)
        words.extend(part)
        sections.extend([section_by_p.get(p)] * len(part))
    return words, sections


def unique(haystack, needle):
    starts = [i for i in range(len(haystack)) if haystack[i:i + len(needle)] == needle]
    if len(starts) != 1:
        raise ValueError(f"expected a unique anchor, got {len(starts)}")
    return starts[0]


def rechecked(sample):
    """Apply image rechecks by explicit offset, never by copying the witness."""
    words = tokens(sample["reading"])
    seen = set()
    for change in sample["visual_rechecks"]:
        i = change["token"]
        if not 0 <= i < len(words) or i in seen or tokens(change["draft"]) != [words[i]]:
            raise ValueError("invalid review offset or draft")
        seen.add(i)
        words[i], = tokens(change["rechecked"])
    return words


def compare(sample, words, sections):
    """Fixed endpoints. Never fit a best-scoring window to the transcription."""
    base, ref = plain(words), plain(sample)
    n = 5
    if len(ref) < 2 * n:
        raise ValueError("sample too short")
    start = unique(base, ref[:n])
    stop = unique(base, ref[-n:]) + n
    if stop - start < 2 * n:
        raise ValueError("reversed or overlapping anchors")
    part = words[start:stop]
    return {
        "token_range": [start, stop],
        "sections": list(dict.fromkeys(s for s in sections[start:stop] if s)),
        "tokens": len(part),
        "polytonic_edits": edit(sample, part),
        "unmarked_edits": edit(ref, plain(part)),
    }


def alexander_delta(raw, texts):
    """A separate, deliberately targeted check of the single release change."""
    old, new = raw["old.xml"], raw["alex.xml"]
    old_body = old[old.index(b"<body>"):old.index(b"</body>")]
    new_body = new[new.index(b"<body>"):new.index(b"</body>")]
    left, right = texts["old.xml"][0], texts["alex.xml"][0]
    changes = [i for i, (x, y) in enumerate(zip(left, right)) if x != y]
    if len(left) != len(right) or len(changes) != 1:
        raise ValueError("unexpected Alexander release change")
    # Verify the full XML body too, including tags and punctuation.
    old_reading = "τῆς δυνάμεως ἐν αὐτοῖς.".encode()
    new_reading = "τῆς δυνάμεως ἐν αὑτοῖς.".encode()
    if old_body.count(old_reading) != 1 or old_body.replace(old_reading, new_reading) != new_body:
        raise ValueError("unexpected Alexander body change")
    preceding = plain(tokens("πάντα τὰ σώματα ἔχειν τι τῆς δυνάμεως ἐν"))
    result = {}
    for name in ("first.xml", "old.xml", "alex.xml"):
        words, sections = texts[name]
        i = unique(plain(words), preceding) + len(preceding)
        if name != "first.xml" and i != changes[0]:
            raise ValueError("variant locator mismatch")
        result[name] = {"token": i, "section": sections[i],
                        "matches_print": words[i] == tokens("αὑτοῖς")[0]}
    return {"edition": "wendland-1901", "pdf_page": 70, "page": 44, "line": 7,
            "print_reading": "αὑτοῖς", "body_substitutions": 1, "witnesses": result}


def differences(reviewed, span, offset):
    """Locate review regions without copying witness text or scoring opcodes."""
    return [
        {"operation": op, "sample_range": [i, j],
         "witness_range": [offset + k, offset + l],
         "marks_only": plain(reviewed[i:j]) == plain(span[k:l])}
        for op, i, j, k, l in SequenceMatcher(None, reviewed, span, autojunk=False).get_opcodes()
        if op != "equal"
    ]


def verify(directory, fetch=False):
    data = SAMPLES.read_bytes()
    spec = json.loads(data)
    raw, texts = {}, {}
    for name, source in spec["inputs"].items():
        payload = read_pinned(directory / name, source, fetch)
        if name.endswith(".xml"):
            raw[name] = payload
            texts[name] = witness(payload, source["licence"])
    rows, totals = [], {}
    for sample in spec["samples"]:
        ref = tokens(sample["reading"])
        row = {key: value for key, value in sample.items() if key not in {"reading", "visual_rechecks"}}
        reviewed = rechecked(sample)
        row.update(print_tokens=len(ref), witnesses={})
        for name, (words, sections) in texts.items():
            if spec["inputs"][name]["edition"] != sample["edition"]:
                continue
            result = compare(ref, words, sections)
            start, end = result["token_range"]
            result["after_visual_recheck_edits"] = edit(reviewed, words[start:end])
            if name == "first.xml":
                result["differences"] = differences(reviewed, words[start:end], start)
            row["witnesses"][name] = result
            count = totals.setdefault(name, dict(print_tokens=0, tokens=0, polytonic_edits=0,
                                                 unmarked_edits=0, after_visual_recheck_edits=0))
            count["print_tokens"] += len(ref)
            for key in ("tokens", "polytonic_edits", "unmarked_edits", "after_visual_recheck_edits"):
                count[key] += result[key]
        if not row["witnesses"]:
            raise ValueError("sample has no digital witness")
        rows.append(row)
    return {
        "schema": 1,
        "samples_sha256": hashlib.sha256(data).hexdigest(),
        "scope": "Image-first draft differences. Visual rechecks followed comparison and are not independent. No accuracy or gold claim.",
        "coordinates": "Zero-based Greek token offsets, end exclusive. PDF pages one-based.",
        "totals": totals, "samples": rows, "separate_targeted_check": alexander_delta(raw, texts),
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("--fetch", action="store_true", help="Download missing public inputs and validate pins before caching.")
    args = parser.parse_args()
    actual = verify(args.directory, args.fetch)
    if actual != json.loads(REPORT.read_bytes()):
        raise SystemExit("Greek print comparison differs from receipt")
    print(json.dumps(actual["totals"], indent=2))
