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


def diagnostics(reference, prediction, ranges, *, reflowed=False):
    ref, hyp = lines(reference), lines(prediction)
    notes = set()
    for first, last in ranges:
        if type(first) is not int or type(last) is not int or not 1 <= first <= last <= len(ref):
            raise ValueError(f"Invalid footnote range {first}–{last}")
        notes.update(range(first - 1, last))
    counts = dict(lines=len(ref), footnote_lines=len(notes))
    detail = None
    if not reflowed:
        matches, moved = match_lines(ref, hyp)
        missing = [i + 1 for i in range(len(ref)) if i not in matches]
        counts.update(unmatched_lines=len(missing), extra_lines=len(hyp) - len(matches),
                      reordered_lines=moved,
                      unmatched_footnote_lines=len(notes - matches.keys()), footnote_chars=0,
                      footnote_edits=0)
        for i in notes:
            counts["footnote_chars"] += len(ref[i])
            counts["footnote_edits"] += distance(ref[i], hyp[matches[i]] if i in matches else "")
        detail = dict(unmatched=missing,
                      line_pairs=[[i + 1, matches[i] + 1] for i in sorted(matches)])
    a, b = norm(reference), norm(prediction)
    counts.update(long_s=a.count("ſ"), predicted_long_s=b.count("ſ"))
    for name, selected in {
        "greek": lambda c: "GREEK" in unicodedata.name(c, "") and c.isalpha(),
        "punctuation": lambda c: unicodedata.category(c).startswith("P"),
    }.items():
        x, y = "".join(filter(selected, a)), "".join(filter(selected, b))
        counts[name + "_chars"] = len(x)
        counts[name + "_edits"] = distance(x, y)
    return counts, detail


def benchmark(refs, runs, footnotes=None, *, reflowed=()):
    if set(reflowed) - runs.keys():
        raise ValueError("Unknown reflowed run. Use the directory name.")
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
        result["alignment"] = None if name in reflowed else {}
        if name in reflowed:
            result["reflowed"] = True
        for key, (ref, hyp) in pairs.items():
            report["references"][key] = digest(ref)
            counts, detail = diagnostics(ref, hyp, labels.get(key, []), reflowed=name in reflowed)
            result["pages"][key].update(counts, sha256=digest(hyp))
            if detail is not None:
                result["alignment"][key] = detail
            for field, value in counts.items():
                result["total"][field] = result["total"].get(field, 0) + value
        total = result["total"]
        for field in ("greek", "punctuation", "footnote"):
            size = total.get(field + "_chars")
            result[field + "_CER"] = total[field + "_edits"] / size if size else None
        report["runs"][name] = result
    return report


def layout_coverage(reference, original, receipt, ranges):
    """Measure coverage of observed line centres, not word or region accuracy."""
    page = receipt['page']
    ocr = original['ocr']
    if (not original.get('sha256') or receipt['identity']['image'] != original['sha256']
            or any(page[k] != ocr[k] for k in ('width', 'height'))):
        raise ValueError('Layout and line boxes must refer to the same scan')
    observed = [line for line in ocr['lines'] if line['text'].strip()]
    if not observed or any(len(line['bbox']) != 4 or '\n' in line['text'].strip()
                           for line in observed):
        raise ValueError('Use an OCR JSON export with physical line boxes')
    matches, _ = match_lines(lines(reference), [norm(line['text']) for line in observed])
    notes = {i for first, last in ranges for i in range(first - 1, last)}
    located = {matches[i] for i in notes if i in matches}
    counts = dict(observed=len(observed), covered=0, regions=len(page['regions']),
                  note_lines=len(notes), matched_notes=len(located), note_labels={})
    regions = sorted(page['regions'], key=lambda r: -r['score'])
    for i, line in enumerate(observed):
        x1, y1, x2, y2 = line['bbox']
        if not (0 <= x1 < x2 <= page['width'] and 0 <= y1 < y2 <= page['height']):
            raise ValueError('Invalid physical line bounds')
        x, y = (x1 + x2) / 2, (y1 + y2) / 2
        label = 'uncovered'
        for region in regions:
            left, top, right, bottom = region['bbox']
            if left <= x <= right and top <= y <= bottom:
                counts['covered'] += 1
                label = region['type']
                break
        if i in located:
            labels = counts['note_labels']
            labels[label] = labels.get(label, 0) + 1
    return counts


def add_layout(report, refs, runs, export):
    pages = {Path(p['image']).stem: p for p in export['pages']}
    if len(pages) != len(export['pages']) or refs.keys() - pages.keys():
        raise ValueError('Missing or repeated scan in OCR JSON')
    for folder in runs:
        result = report['runs'][folder.name]
        total = {}
        for key, text in refs.items():
            receipt = json.loads((folder / f'{key}.json').read_bytes())
            if receipt['text_sha256'] != hashlib.sha256((folder / f'{key}.txt').read_bytes()).hexdigest():
                raise ValueError(f'Prediction does not match receipt for {key}')
            data = layout_coverage(text, pages[key], receipt, report['footnotes'].get(key, []))
            result['pages'][key]['layout'] = data
            for field, value in data.items():
                if field == 'note_labels':
                    counts = total.setdefault(field, {})
                    for label, count in value.items():
                        counts[label] = counts.get(label, 0) + count
                else:
                    total[field] = total.get(field, 0) + value
        result['layout'] = total


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("refs", type=Path)
    parser.add_argument("runs", nargs="+", type=Path)
    parser.add_argument("--footnotes", type=Path, help="JSON mapping page stems to line ranges")
    parser.add_argument("--reflowed", action="append", default=[], metavar="RUN",
                        help="Skip physical line metrics for this run directory name (repeatable)")
    parser.add_argument("--output", type=Path)
    parser.add_argument('--layout-lines', type=Path, help='OCR JSON with line boxes for native panel receipts')
    args = parser.parse_args()
    if len({d.name for d in args.runs}) != len(args.runs):
        parser.error("Use a distinct directory name for each run")
    try:
        labels = json.loads(args.footnotes.read_bytes()) if args.footnotes else {}
        refs = {f.stem: f.read_text(encoding="utf-8") for f in sorted(args.refs.glob("*.txt"))}
        runs = {d.name: {f.stem: f.read_text(encoding="utf-8") for f in d.glob("*.txt")
                         if f.stem in refs} for d in args.runs}
        report = benchmark(refs, runs, labels, reflowed=args.reflowed)
        if args.layout_lines:
            add_layout(report, refs, args.runs, json.loads(args.layout_lines.read_bytes()))
        data = json.dumps(report, indent=2, ensure_ascii=False)
        if args.output:
            args.output.write_text(data + "\n", encoding="utf-8")
        else:
            print(data)
    except (OSError, ValueError, TypeError, KeyError) as error:
        parser.error(str(error))


if __name__ == "__main__":
    main()
