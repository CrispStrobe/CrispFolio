"""Compare OCR directories with a fixed set of UTF-8 page transcriptions."""

import argparse
from bisect import bisect_left
import hashlib
import json
from pathlib import Path
import unicodedata

from historical_audit import distance, norm, score


def lines(text):
    return [norm(s) for s in text.splitlines() if s.strip()]


def match_lines(ref, hyp):
    """Approximate one-to-one pairing for triage, independently of reading order."""
    a = [s.replace("ſ", "s") for s in ref]
    b = [s.replace("ſ", "s") for s in hyp]
    candidates = []
    for i, x in enumerate(a):
        for j, y in enumerate(b):
            length = max(len(x), len(y))
            if abs(len(x) - len(y)) > 0.3 * length:
                continue
            cost = distance(x, y) / length
            if cost <= 0.3:
                candidates.append((cost, abs(i - j), i, j))
    used, matches = set(), {}
    for _, _, i, j in sorted(candidates):
        if i not in matches and j not in used:
            matches[i] = j
            used.add(j)
    # Minimum number of matched lines outside any increasing subsequence.
    tails = []
    for i in sorted(matches):
        j = matches[i]
        k = bisect_left(tails, j)
        tails[k:k + 1] = [j]
    return matches, len(matches) - len(tails)


def diagnostics(reference, prediction, ranges):
    ref, hyp = lines(reference), lines(prediction)
    notes = set()
    for first, last in ranges:
        if type(first) is not int or type(last) is not int or not 1 <= first <= last <= len(ref):
            raise ValueError(f"Invalid footnote range {first}–{last}")
        notes.update(range(first - 1, last))
    matches, moved = match_lines(ref, hyp)
    missing = [i + 1 for i in range(len(ref)) if i not in matches]
    counts = dict(lines=len(ref), unmatched_lines=len(missing), extra_lines=len(hyp) - len(matches),
                  reordered_lines=moved, footnote_lines=len(notes),
                  unmatched_footnote_lines=len(notes - matches.keys()), footnote_chars=0,
                  footnote_edits=0)
    for i in notes:
        counts["footnote_chars"] += len(ref[i])
        counts["footnote_edits"] += distance(ref[i], hyp[matches[i]] if i in matches else "")
    a, b = norm(reference), norm(prediction)
    counts.update(long_s=a.count("ſ"), predicted_long_s=b.count("ſ"))
    for name, selected in {
        "greek": lambda c: "GREEK" in unicodedata.name(c, "") and c.isalpha(),
        "punctuation": lambda c: unicodedata.category(c).startswith("P"),
    }.items():
        x, y = "".join(filter(selected, a)), "".join(filter(selected, b))
        counts[name + "_chars"] = len(x)
        counts[name + "_edits"] = distance(x, y)
    return counts, dict(unmatched=missing,
                        line_pairs=[[i + 1, matches[i] + 1] for i in sorted(matches)])


def benchmark(refs, runs, footnotes=None):
    labels = footnotes or {}
    if not refs or not runs or not isinstance(labels, dict) or labels.keys() - refs.keys():
        raise ValueError("Check reference pages, run names and footnote labels")
    report = {"version": 1, "unicode_version": unicodedata.unidata_version, "footnotes": labels,
              "references": {}, "runs": {}}

    def digest(text):
        return hashlib.sha256(text.encode("utf-8")).hexdigest()

    for name, predictions in runs.items():
        missing = refs.keys() - predictions.keys()
        if missing:
            raise ValueError(f"{name} missing predictions for {sorted(missing)}")
        pairs = {key: (text, predictions[key]) for key, text in refs.items()}
        result = score(pairs)
        result["alignment"] = {}
        for key, (ref, hyp) in pairs.items():
            report["references"][key] = digest(ref)
            counts, detail = diagnostics(ref, hyp, labels.get(key, []))
            result["pages"][key].update(counts, sha256=digest(hyp))
            result["alignment"][key] = detail
            for field, value in counts.items():
                result["total"][field] = result["total"].get(field, 0) + value
        total = result["total"]
        for field in ("greek", "punctuation", "footnote"):
            size = total[field + "_chars"]
            result[field + "_CER"] = total[field + "_edits"] / size if size else None
        report["runs"][name] = result
    return report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("refs", type=Path)
    parser.add_argument("runs", nargs="+", type=Path)
    parser.add_argument("--footnotes", type=Path, help="JSON mapping page stems to line ranges")
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    if len({d.name for d in args.runs}) != len(args.runs):
        parser.error("Use a distinct directory name for each run")
    try:
        labels = json.loads(args.footnotes.read_bytes()) if args.footnotes else {}
        refs = {f.stem: f.read_text(encoding="utf-8") for f in sorted(args.refs.glob("*.txt"))}
        runs = {d.name: {f.stem: f.read_text(encoding="utf-8") for f in d.glob("*.txt")
                         if f.stem in refs} for d in args.runs}
        data = json.dumps(benchmark(refs, runs, labels), indent=2, ensure_ascii=False)
        if args.output:
            args.output.write_text(data + "\n", encoding="utf-8")
        else:
            print(data)
    except (OSError, ValueError, TypeError) as error:
        parser.error(str(error))


if __name__ == "__main__":
    main()
