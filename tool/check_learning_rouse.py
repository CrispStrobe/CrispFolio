"""Measure independent anchor agreement without merging or exporting either text."""
import argparse
from collections import Counter, defaultdict
import hashlib
import json
from pathlib import Path
import unicodedata


def read(path, digest):
    data = path.read_bytes()
    if hashlib.sha256(data).hexdigest() != digest:
        raise ValueError(f"Unexpected edition: {path}")
    return data.decode().splitlines()


def greek_words(text):
    chars = []
    for c in unicodedata.normalize("NFC", text):
        if c.isalpha() and "GREEK" in unicodedata.name(c, ""):
            chars.append(c)
        elif unicodedata.category(c).startswith("M") and chars and chars[-1] != " ":
            chars.append(c)
        else:
            chars.append(" ")
    return "".join(chars).split()


def unique_windows(rows):
    # Keep offsets within each row. Repetition within one row also disqualifies a key.
    found = {}
    for ref, words in rows.items():
        for i in range(len(words) - 4):
            key = tuple(words[i:i+5])
            found[key] = None if key in found else (ref, i)
    return {key: pos for key, pos in found.items() if pos is not None}


def without_marks(words):
    # Diagnostic only. In Greek even a single accent can distinguish meanings.
    return ["".join(c for c in unicodedata.normalize("NFD", word)
                    if not unicodedata.category(c).startswith("M")) for word in words]


def review_candidates(source, target, positions, links):
    """Check all candidates in source order without treating labels as evidence."""
    rank = {ref: i for i, ref in enumerate(target)}
    refs = list(target)
    spans = []
    for link in links:
        left, right = link["reader_ref"], link["gltp_ref"]
        hits = positions[left, right]
        offsets = {j - i for i, j in hits}
        start = min(j for _, j in hits)
        end = max(j for _, j in hits) + 5
        spans.append(((rank[right], start), (rank[right], end)))
        if len(offsets) != 1:
            link["agreement"] = "inconsistent_offsets"
            continue
        offset = offsets.pop()
        words = source[left]
        row = rank[right]
        stop = offset + len(words)
        lo, hi = row - int(offset < 0), row + int(stop > len(target[right]))
        # A digital line can cross a sentence break. Never skip a row or
        # borrow from a different section, even if its words would fit.
        if lo != hi:
            link["agreement"] = "row_boundary"
            if lo < 0 or hi >= len(refs) or hi - lo != 1:
                continue
            first, last = refs[lo], refs[hi]
            if section(first) != section(last):
                continue
            split = len(target[first])
            begin = offset if lo == row else split + offset
            finish = begin + len(words) - split
            if begin < 0 or finish > len(target[last]):
                continue
            if target[first][begin:] + target[last][:finish] != words:
                continue
            link["agreement"] = "exact_split"
            spans[-1] = ((lo, begin), (hi, finish))
        else:
            other = target[right][offset:stop]
            differences = sum(a != b for a, b in zip(words, other))
            if differences:
                link["agreement"] = ("marks_only" if without_marks(words) == without_marks(other)
                                     else "partial")
                link["different_tokens"] = differences
                continue
            link["agreement"] = "exact"
            spans[-1] = ((row, offset), (row, stop))
        (lo, begin), (hi, finish) = spans[-1]
        link["target_span"] = [[refs[lo], begin], [refs[hi], finish]]

    # Flag both sides of crossings, including nonadjacent ones within a paragraph.
    latest = (-1, 0)
    for link, (start, end) in zip(links, spans):
        link["order_conflict"] = start < latest
        latest = max(latest, end)
    earliest = (len(target), 0)
    for link, (start, end) in zip(reversed(links), reversed(spans)):
        link["order_conflict"] |= end > earliest
        earliest = min(earliest, start)


def numbered(lines, separator):
    """Match PackBuilder.passage, including duplicate labels within an edition."""
    used = Counter()
    seen = set()
    for line in lines:
        if not line:
            continue
        ref, sep, body = line.partition(separator)
        if not sep or not ref or not body:
            raise ValueError("Invalid source row")
        used[ref] += 1
        unique = ref if used[ref] == 1 else f"{ref}~{used[ref]}"
        if unique in seen:
            raise ValueError("Ambiguous suffixed reference")
        seen.add(unique)
        yield unique, body


def section(ref):
    label = ref.partition('.')[0]
    return int(label) if label.isdecimal() else label


def compare(gltp, reader, links=None, *, review=False):
    target = {ref: greek_words(t) for ref, t in numbered(gltp, " ")}
    source = {ref: greek_words(t) for ref, t in numbered(reader, "\t")}
    a, b = unique_windows(target), unique_windows(source)
    positions = defaultdict(list)
    for key in b:
        if key in a:
            left, i = b[key]
            right, j = a[key]
            positions[left, right].append((i, j))
    pairs = Counter({pair: len(hits) for pair, hits in positions.items()})
    agrees = {(left, right) for left, right in pairs if section(left) == section(right)}
    choices = Counter(left for left, _ in pairs)
    # A paragraph may cover many digital lines. Never silently choose between
    # competing paragraphs, or navigate using a single shared window.
    candidates = [(left, right, count) for (left, right), count in pairs.items()
                  if choices[left] == 1 and count >= 2]
    extra = {}
    if links is not None or review:
        rows = [dict(reader_ref=l, gltp_ref=r, windows=n, same_section_number=(l, r) in agrees)
                for l, r, n in candidates]
        if review:
            review_candidates(source, target, positions, rows)
            extra["agreement"] = dict(Counter(row["agreement"] for row in rows))
            extra["order_conflicts"] = sum(row["order_conflict"] for row in rows)
            extra["exact_in_order"] = sum("target_span" in row and not row["order_conflict"]
                                          for row in rows)
        if links is not None:
            links.extend(rows)
    return {
        **extra,
        "unique_shared_five_word_windows": sum(pairs.values()),
        "distinct_reader_lines": len(choices),
        "distinct_gltp_rows": len({right for _, right in pairs}),
        "candidate_row_pairs": len(pairs),
        "pairs_with_same_section_number": len(agrees),
        "pairs_with_different_section_number": len(pairs) - len(agrees),
        "inspect_sections_reader_to_gltp": sorted({(l.split('.')[0], r.split('.')[0])
                                                  for l, r in pairs.keys() - agrees}),
        "unambiguous_multiwindow_candidates": len(candidates),
        "competing_lines": sum(n > 1 for n in choices.values()),
        "single_window_lines": sum(choices[l] == 1 and n == 1 for (l, _), n in pairs.items()),
    }


EDITIONS = {
    "rouse": ("gltp-rouse-greek-boy-1909", "rouse-greek-boy-at-home-exocortex"),
    "edwards": ("gltp-edwards-salamis-1913", "edwards-salamis-exocortex"),
    "morice": ("morice-attic-stories-1883", "morice-stories-in-attic-greek-exocortex"),
    "farnell": ("farnell-tales-herodotus-1895", "farnell-tales-from-herodotus-exocortex"),
}


def audit(name, gltp, reader, include_links=False, *, review=False):
    tool = Path(__file__).parent
    original_id, other_id = EDITIONS[name]
    def edition(filename, key):
        entries = json.loads((tool / filename).read_text(encoding="utf8"))
        return next(e for e in entries if e['id'] == key)

    register = "supplement" if original_id.startswith("gltp-") else "sources"
    original = edition(f"learning_gltp_{register}.json", original_id)
    other = edition("learning_readers.json", other_id)
    # All Edwards files share a reference namespace, including the front matter.
    gltp_rows = []
    for source in original["files"]:
        path = gltp / source["filename"] if gltp.is_dir() else gltp
        gltp_rows.extend(read(path, source["sha256"]))
    reader_rows = read(reader, other["tsv_sha256"])
    links = [] if include_links else None
    stats = compare(gltp_rows, reader_rows, links, review=review)
    stats.update(gltp_id=original_id, reader_id=other_id, reader_lines=len(reader_rows))
    if links is not None:
        stats["candidates_for_review"] = links
    return stats


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("gltp", type=Path, help="GLTP file or directory (required for Edwards)")
    parser.add_argument("reader", type=Path, help="Exocortex readings.tsv")
    parser.add_argument("--edition", choices=EDITIONS, default="rouse")
    parser.add_argument("--links", action="store_true", help="Include candidate references only")
    parser.add_argument("--review", action="store_true", help="Check entire lines and target order")
    args = parser.parse_args()
    print(json.dumps(audit(args.edition, args.gltp, args.reader, args.links, review=args.review), indent=2))
