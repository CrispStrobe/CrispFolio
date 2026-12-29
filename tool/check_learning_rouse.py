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


def anchors(rows):
    # Literal case and accents after canonical composition. Punctuation, spacing
    # and non-Greek text do not participate. No joining across row boundaries.
    found = defaultdict(list)
    for ref, text in rows:
        chars = []
        for c in unicodedata.normalize("NFC", text):
            if c.isalpha() and "GREEK" in unicodedata.name(c, ""):
                chars.append(c)
            elif unicodedata.category(c).startswith("M") and chars and chars[-1] != " ":
                chars.append(c)
            else:
                chars.append(" ")
        words = "".join(chars).split()
        for i in range(len(words)-4):
            found[tuple(words[i:i+5])].append(ref)
    return {key: refs[0] for key, refs in found.items() if len(refs) == 1}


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


def compare(gltp, reader, links=None):
    reader = list(reader)
    a = anchors(numbered(gltp, " "))
    b = anchors(numbered(reader, "\t"))
    pairs = Counter((b[key], a[key]) for key in a.keys() & b.keys())
    agrees = {(left, right) for left, right in pairs if section(left) == section(right)}
    choices = Counter(left for left, _ in pairs)
    # A paragraph may cover many digital lines. Never silently choose between
    # competing paragraphs, or navigate using a single shared window.
    candidates = [(left, right, count) for (left, right), count in pairs.items()
                  if choices[left] == 1 and count >= 2]
    if links is not None:
        order = {ref: i for i, (ref, _) in enumerate(numbered(reader, "\t"))}
        for left, right, n in sorted(candidates, key=lambda x: order[x[0]]):
            links.append({"reader_ref": left, "gltp_ref": right, "windows": n,
                          "same_section_number": (left, right) in agrees})
    return {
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


def audit(name, gltp, reader, include_links=False):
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
    stats = compare(gltp_rows, reader_rows, links)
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
    args = parser.parse_args()
    print(json.dumps(audit(args.edition, args.gltp, args.reader, args.links), indent=2))
