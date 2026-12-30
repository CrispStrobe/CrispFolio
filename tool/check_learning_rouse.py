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


def classify_variant(words, other):
    """Describe textual variation without endorsing either reading."""
    if words == other:
        return "exact"
    a, b = without_marks(words), without_marks(other)
    if a == b:
        return "marks"
    if [w.lower() for w in a] == [w.lower() for w in b]:
        return "case_or_marks"
    diff = [(x, y) for x, y in zip(a, b) if x != y]
    if len(diff) == 1:
        x, y = sorted(diff[0], key=len)
        # One letter, not an arbitrary short function-word substitution.
        if len(x) >= 4 and (len(x) == len(y) and sum(i != j for i, j in zip(x, y)) == 1
                            or len(y) == len(x) + 1 and
                            any(x == y[:i] + y[i+1:] for i in range(len(y)))):
            return "one_letter"
    return "manual"


def split_words(reader):
    """Record only explicit line-end hyphens within a section."""
    rows = list(numbered(reader, "\t"))
    joins = {}
    for (a, first), (b, second) in zip(rows, rows[1:]):
        if not first.rstrip().endswith("-") or section(a) != section(b):
            continue
        left, right = greek_words(first), greek_words(second)
        if left and right and first.rstrip().endswith(left[-1] + "-") and second.startswith(right[0]):
            joins[a, -1] = joins[b, 0] = left[-1] + right[0]
    return joins


def contextual_span(source, target, lines, source_rank, link, hits):
    """Bound a gap with independently matching text on both sides."""
    left, right = link["reader_ref"], link["gltp_ref"]
    line = source_rank[left]
    if not 0 < line < len(lines) - 1:
        return None
    prev, following = lines[line - 1], lines[line + 1]
    if not section(prev) == section(left) == section(following):
        return None
    before, after = source[prev][-4:], source[following][:4]
    if len(before) != 4 or len(after) != 4:
        return None
    # Stay in the anchored paragraph. Allow one insertion/deletion or a
    # different word division, with every original five-token hit inside.
    words = target[right]
    first = min(j for _, j in hits)
    last = max(j for _, j in hits) + 5
    size = len(source[left])
    spans = [(a, b) for a in range(max(4, last - size - 1), first + 1)
             if words[a-4:a] == before
             for b in range(max(last, a + size - 1), a + size + 2)
             if words[b:b+4] == after]
    if len(spans) == 1:
        a, b = spans[0]
        return [[right, a], [right, b]]
    return None


def triage(source, target, positions, links, joins):
    """Propose locations only. A variant never becomes an exact match."""
    refs = list(target)
    ranks = {ref: i for i, ref in enumerate(refs)}
    lines = list(source)
    source_rank = {ref: i for i, ref in enumerate(source)}
    for index, link in enumerate(links):
        link["location"] = "manual"
        if link["order_conflict"]:
            continue
        if "target_span" in link:
            link["location"] = "exact"
            continue
        left, right = link["reader_ref"], link["gltp_ref"]
        if link["agreement"] == "inconsistent_offsets":
            continue
        # The same anchored start used for the strict check. Never search
        # for the nearest similar spelling elsewhere in the paragraph.
        i, j = positions[left, right][0]
        start = j - i
        row = ranks[right]
        words = source[left]
        stop = start + len(words)
        lo = row - int(start < 0)
        hi = row + int(stop > len(target[right]))
        if lo < 0 or hi >= len(refs) or hi - lo > 1 or section(refs[lo]) != section(refs[hi]):
            continue
        if lo != row:
            start += len(target[refs[lo]])
        if hi != row:
            stop -= len(target[right])
        if start < 0 or stop > len(target[refs[hi]]):
            continue
        other = (target[refs[lo]][start:stop] if lo == hi else
                 target[refs[lo]][start:] + target[refs[hi]][:stop])
        kind = classify_variant(words, other)
        completed = list(words)
        for edge in (0, -1):
            if (left, edge) in joins:
                completed[edge] = joins[left, edge]
        if completed != words and completed == other:
            kind = "hyphenated"
            # Adjacent source lines can legitimately share one target word.
            # Compare positions inside that word, not just its token index.
            if completed[0] != words[0]:
                link["start_character"] = len(completed[0]) - len(words[0])
            if completed[-1] != words[-1]:
                link["end_character"] = len(words[-1])
        link["variation"] = kind
        link["changed_positions"] = [k for k, (a, b) in enumerate(zip(words, other)) if a != b]
        # An independently matched immediately adjacent line can bound a
        # variant even when the word itself differs substantially.
        def adjacent(step, point):
            n = index + step
            if not 0 <= n < len(links):
                return False
            neighbor = links[n]
            if ("target_span" not in neighbor or neighbor["order_conflict"]
                    or source_rank[neighbor["reader_ref"]] != source_rank[left] + step):
                return False
            return neighbor["target_span"][int(step < 0)] == point

        span = [[refs[lo], start], [refs[hi], stop]]
        if kind == "manual" and not (adjacent(-1, span[0]) and adjacent(1, span[1])):
            continue
        link["location"] = "bounded" if kind == "manual" else kind
        link["proposed_span"] = span

    for link in links:
        if link["location"] != "manual" or link["order_conflict"]:
            continue
        hits = positions[link["reader_ref"], link["gltp_ref"]]
        span = contextual_span(source, target, lines, source_rank, link, hits)
        if span:
            link["location"] = "context"
            link["proposed_span"] = span
            link.pop("changed_positions", None)

    # Check proposed extents too, including overlap with other proposals.
    # A rejected proposal still contributes its anchor range to both sweeps.
    for reverse in (False, True):
        limit = (len(refs), 0, 0) if reverse else (-1, 0, 0)
        for link in reversed(links) if reverse else links:
            span = link.get("target_span") or link.get("proposed_span")
            if span:
                (first, begin), (last, end) = span
                start = (ranks[first], begin, link.get("start_character", 0))
                stop = (ranks[last], end - int("end_character" in link), link.get("end_character", 0))
            else:
                right = link["gltp_ref"]
                hits = positions[link["reader_ref"], right]
                start = (ranks[right], min(j for _, j in hits), 0)
                stop = (ranks[right], max(j for _, j in hits) + 5, 0)
            if "proposed_span" in link and (stop > limit if reverse else start < limit):
                link["location"] = "manual"
            limit = min(limit, start) if reverse else max(limit, stop)
    for link in links:
        if link["location"] == "manual":
            link.pop("proposed_span", None)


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


def candidates_for(gltp, reader):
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
    choices = Counter(left for left, _ in pairs)
    # A paragraph may cover many digital lines. Never silently choose between
    # competing paragraphs, or navigate using a single shared window.
    candidates = [(left, right, count) for (left, right), count in pairs.items()
                  if choices[left] == 1 and count >= 2]
    return source, target, positions, pairs, choices, candidates


def repair(rows, sep):
    for line in rows:
        ref, separator, body = line.partition(sep)
        yield ref + separator + body.replace("µ", "μ")


def compare(gltp, reader, links=None, *, review=False, reconcile=False):
    if reconcile:
        original = []
        gltp, reader = list(gltp), list(reader)
        compare(gltp, reader, original, review=True)
        baseline = {(r["reader_ref"], r["gltp_ref"]): r for r in original}
        # GLTP sometimes types Greek mu as U+00B5. Do not apply general
        # compatibility folding, and never modify source references.
        gltp, reader = repair(gltp, " "), list(repair(reader, "\t"))
        joins = split_words(reader)
        review = True
    source, target, positions, pairs, choices, candidates = candidates_for(gltp, reader)
    agrees = {(left, right) for left, right in pairs if section(left) == section(right)}
    extra = {}
    if links is not None or review:
        rows = [dict(reader_ref=l, gltp_ref=r, windows=n, same_section_number=(l, r) in agrees)
                for l, r, n in candidates]
        if reconcile:
            # Newly unique windows can point to repetitions elsewhere. Only
            # re-evaluate the original pairs that still meet the anchor rule.
            stable = [r for r in rows if (r["reader_ref"], r["gltp_ref"]) in baseline]
            extra["additional_pairs_excluded"] = len(rows) - len(stable)
            rows = stable
        if review:
            review_candidates(source, target, positions, rows)
            if reconcile:
                triage(source, target, positions, rows, joins)
            extra["agreement"] = dict(Counter(row["agreement"] for row in rows))
            extra["order_conflicts"] = sum(row["order_conflict"] for row in rows)
            extra["exact_in_order"] = sum("target_span" in row and not row["order_conflict"]
                                          for row in rows)
        if reconcile:
            current = {(r["reader_ref"], r["gltp_ref"]): r for r in rows}
            rows = []
            for key, old in baseline.items():
                row = current.get(key)
                if row is None:
                    row = dict(reader_ref=key[0], gltp_ref=key[1], location="manual",
                               agreement="lost_unique_support")
                row["previous_agreement"] = old["agreement"]
                rows.append(row)
            extra["baseline_pairs"] = len(rows)
            extra["previously_unresolved"] = dict(Counter(
                r["location"] for r in rows if r["previous_agreement"] not in ("exact", "exact_split")))
            extra["locations"] = dict(Counter(row["location"] for row in rows))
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


def verified_rows(name, gltp, reader):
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
    return gltp_rows, reader_rows


def audit(name, gltp, reader, include_links=False, *, review=False, reconcile=False):
    original_id, other_id = EDITIONS[name]
    gltp_rows, reader_rows = verified_rows(name, gltp, reader)
    links = [] if include_links else None
    stats = compare(gltp_rows, reader_rows, links, review=review, reconcile=reconcile)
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
    parser.add_argument("--reconcile", action="store_true", help="Recheck the baseline with Greek mu repair")
    parser.add_argument("--manual", action="store_true", help="List unresolved locations only")
    args = parser.parse_args()
    report = audit(args.edition, args.gltp, args.reader, args.links or args.manual,
                   review=args.review, reconcile=args.reconcile or args.manual)
    if args.manual:
        report["manual_queue"] = [row for row in report.pop("candidates_for_review")
                                  if row["location"] == "manual"]
    print(json.dumps(report, indent=2))
