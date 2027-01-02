"""Score selected diplomatic abbreviation spans and adjacent main-body line joins."""

import argparse
from collections import Counter
import difflib
import hashlib
import json
from pathlib import Path
import re
import unicodedata


def nfc(text):
    return unicodedata.normalize("NFC", text)


def edit_distance(reference, prediction):
    previous = list(range(len(prediction) + 1))
    for i, expected in enumerate(reference, 1):
        current = [i]
        for j, actual in enumerate(prediction, 1):
            current.append(
                min(
                    previous[j] + 1,
                    current[j - 1] + 1,
                    previous[j - 1] + (actual != expected),
                )
            )
        previous = current
    return previous[-1]


def project(start, end, opcodes, prediction):
    symbols = []
    for op, a, b, c, d in opcodes:
        lo, hi = max(a, start), min(b, end)
        if op == "insert" and start <= a <= end:
            symbols.append(prediction[c:d])
        elif lo < hi:
            if op == "equal":
                symbols.append(prediction[c + lo - a : c + hi - a])
            elif op == "replace":
                if a < start or b > end:
                    return None
                symbols.append(prediction[c:d])
    return "".join(symbols)


def score_expansions(panel, predictions):
    total = Counter()
    details = []
    for row in panel["abbreviations"]:
        source = nfc(row["text"])
        prediction = nfc(predictions[row["id"]])
        operations = difflib.SequenceMatcher(
            a=source, b=prediction, autojunk=False
        ).get_opcodes()
        marked = []
        targets = []
        result = []
        for span in row["spans"]:
            a, b = (len(nfc(row["text"][: span[k]])) for k in ("start", "end"))
            expected = nfc(span["expan"])
            actual = project(a, b, operations, prediction)
            state = (
                "exact"
                if actual == expected
                else "missed"
                if actual == nfc(span["abbr"])
                else "incorrect"
            )
            total[state] += 1
            if actual is not None:
                total["span_reference_characters"] += len(expected)
                total["span_edits"] += edit_distance(expected, actual)
            else:
                total["unprojectable_spans"] += 1
            marked.append((a, b))
            targets.append((a, b, expected))
            result.append(
                dict(
                    source=span["abbr"],
                    expected=span["expan"],
                    actual=actual,
                    state=state,
                )
            )
        outside = []
        for op, a, b, c, d in operations:
            if op != "equal" and not any(x <= a <= b <= y for x, y in marked):
                outside.append(
                    dict(from_text=source[a:b], to_text=prediction[c:d], offset=a)
                )
        ordinary = []
        for word in re.finditer(r"\S+", source):
            a, b = word.span()
            if any(max(a, x) < min(b, y) for x, y in marked):
                continue
            total["ordinary_tokens"] += 1
            actual = project(a, b, operations, prediction)
            if actual != word.group():
                total["ordinary_tokens_changed"] += 1
                ordinary.append(dict(text=word.group(), prediction=actual))
        if outside:
            total["lines_with_outside_edits"] += 1
        reference = source
        for a, b, expected in reversed(targets):
            reference = reference[:a] + expected + reference[b:]
        total["line_reference_characters"] += len(reference)
        total["line_edits"] += edit_distance(reference, prediction)
        total["lines"] += 1
        details.append(
            dict(
                id=row["id"],
                spans=result,
                outside_edits=outside,
                ordinary_token_changes=ordinary,
            )
        )
    cer = {
        scope: total[f"{scope}_edits"] / total[f"{scope}_reference_characters"]
        for scope in ("span", "line")
        if total[f"{scope}_reference_characters"]
    }
    return dict(counts=dict(total), cer=cer, details=details)


def score_boundaries(rows, predicted):
    results = {}
    for name, subset in [
        ("all", rows),
        ("unmarked", [r for r in rows if not r["marked"]]),
    ]:
        counts = Counter()
        for row in subset:
            if predicted[row["id"]]:
                counts["tp" if row["join"] else "fp"] += 1
            else:
                counts["fn" if row["join"] else "tn"] += 1
        results[name] = {key: counts[key] for key in ("tp", "fp", "fn", "tn")}
    return results


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("panel", type=Path)
    parser.add_argument("predictions", type=Path)
    parser.add_argument(
        "--rules", type=Path, help="Optional predictions from salamanca_rules.dart"
    )
    args = parser.parse_args()
    directory = args.predictions
    panel_bytes = args.panel.read_bytes()
    receipt = json.loads((directory / "receipt.json").read_bytes())
    if receipt["panel_sha256"] != hashlib.sha256(panel_bytes).hexdigest():
        raise ValueError("The evaluation panel differs from the inference receipt")
    panel = json.loads(panel_bytes)
    expansions = {
        p["id"]: p["prediction"]
        for p in json.loads((directory / "expansions.json").read_bytes())
    }
    boundaries = {
        p["id"]: p["join"]
        for p in json.loads((directory / "boundaries.json").read_bytes())
    }
    marked = {p["id"]: p["marked"] for p in panel["boundaries"]}
    output = {
        "expansions": score_expansions(panel, expansions),
        "boundaries": {
            "canine": score_boundaries(panel["boundaries"], boundaries),
            "printed_mark": score_boundaries(panel["boundaries"], marked),
            "printed_mark_or_canine": score_boundaries(
                panel["boundaries"], {k: marked[k] or v for k, v in boundaries.items()}
            ),
        },
    }
    if args.rules is not None:
        rules = {
            row["id"]: row["prediction"] for row in json.loads(args.rules.read_bytes())
        }
        output["existing_abbreviation_rules"] = score_expansions(panel, rules)
    (directory / "scores.json").write_text(
        json.dumps(output, indent=2, ensure_ascii=False) + "\n"
    )
    print(
        json.dumps(
            {
                "expansions": output["expansions"]["counts"],
                "boundaries": output["boundaries"],
            },
            indent=2,
        )
    )


if __name__ == "__main__":
    main()
