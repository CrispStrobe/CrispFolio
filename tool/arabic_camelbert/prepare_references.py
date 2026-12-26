"""Build held-out reference slices from pinned, locally supplied editions."""

import argparse
import csv
import hashlib
import json
import re
import unicodedata
from pathlib import Path
from zipfile import ZipFile


SOURCES = {
    "mawardi": {
        "title": "Adab al-dunyā wa-al-dīn (ClArTTS)",
        "source": "https://huggingface.co/datasets/MBZUAI/ClArTTS/tree/2f6e820abba8b5168b346c43479a324d8d37e35a",
        "sha256": "544164c6a4d48d6f2aff2c88419d7dcd453db93ff17948d7612f0099f238cd88",
        "license": "CC-BY-4.0",
        "attribution": "ClArTTS, Kulkarni, Kulkarni, Shatnawi and Aldarmaki (2023)",
        "labels": 300,
    },
    "bukhari": {
        "title": "Ṣaḥīḥ al-Bukhārī (CTAN hadith)",
        "source": "https://ctan.org/pkg/hadith",
        "sha256": "3e8588b67dcf1766b6648042e2625df83807ef4ac8f418e06bbdf050f065cd1d",
        "license": "LicenseRef-Public-Domain",
        "attribution": "CTAN hadith package, derived from fawazahmed0/hadith-api",
        "labels": 250,
    },
    "malik": {
        "title": "Muwaṭṭaʾ Mālik (CTAN hadith)",
        "source": "https://ctan.org/pkg/hadith",
        "sha256": "3e8588b67dcf1766b6648042e2625df83807ef4ac8f418e06bbdf050f065cd1d",
        "license": "LicenseRef-Public-Domain",
        "attribution": "CTAN hadith package, derived from fawazahmed0/hadith-api",
        "labels": 200,
    },
    "qays": {
        "title": "Muʿallaqat Imriʾ al-Qays (Arabic Wikisource)",
        "source": "https://ar.wikisource.org/w/index.php?oldid=532024",
        "sha256": "45ff823926077c822ddcdd2fa81ed734241a97f258efb8837164a947ba0a05f9",
        "license": "CC-BY-SA-4.0",
        "attribution": "Arabic Wikisource contributors, revision 532024",
        "labels": 115,
    },
}

# NFC preserves hamza carriers. Letters need at least one of the ordinary
# diacritics before they can supply a reference reading.
WORD = re.compile(r"[\u0621-\u063a\u0641-\u064a][\u0621-\u063a\u0641-\u0652]*")
MARKS = re.compile(r"[\u064b-\u0652]")
ENDING = re.compile(r"(?:[\u064b-\u0652]|[اىي])$")
STOPS = re.compile(r"[.!?؟؛۔]")


def passages(group, path):
    if group == "mawardi":
        from pyarrow.parquet import read_table

        rows = read_table(path, columns=["file", "text"]).to_pylist()
        for row in rows:
            yield Path(row["file"]).stem, row["text"]
    elif group == "qays":
        poem = path.read_text(encoding="utf-8").split("{{أبيات|", 1)[1].split("}}", 1)[0]
        for line_num, line in enumerate(poem.splitlines(), start=1):
            first, second = line.split("\\\\")
            yield f"{line_num}.1", first
            yield f"{line_num}.2", second
    else:
        chapters = (1, 5, 27) if group == "bukhari" else (1, 14, 58)
        with ZipFile(path) as archive:
            for chapter in chapters:
                filename = f"hadith/tex/{group}/hadithtext-{group}-ch{chapter:02d}.def"
                data = archive.read(filename).decode()
                for ref, text in re.findall(rf"\\hadithdefcmd\{{{group}\}}\{{(\d+)\}}\{{([^\n]*?)\\hadithno\{{", data):
                    yield f"{chapter}.{ref}", text


def tokenize(text):
    text = unicodedata.normalize("NFC", text.replace("ـ", "").replace("ٱ", "ا"))
    matches = list(WORD.finditer(text))
    for i, match in enumerate(matches):
        reading = match[0]
        next_start = matches[i + 1].start() if i + 1 < len(matches) else len(text)
        yield MARKS.sub("", reading), MARKS.sub("", text[match.end():next_start]), reading


def prepare(group, path):
    source = SOURCES[group]
    with path.open("rb") as stream:
        if hashlib.file_digest(stream, "sha256").hexdigest() != source["sha256"]:
            raise ValueError(f"{group} input differs from the pinned source: {path}")
    entries = {}
    for ref, text in passages(group, path):
        if ref in entries:
            raise ValueError(f"Duplicate {group} source passage: {ref}")
        entries[ref] = text
    eligible = []
    for ref, text in entries.items():
        words = list(tokenize(text))
        for i, (word, after, reading) in enumerate(words):
            # Utterance/hemistich edges and punctuation before a pause often
            # carry recitation-specific endings. Keep their words as context.
            if i == 0 or i == len(words) - 1 or STOPS.search(after):
                continue
            if len(word) >= 2 and MARKS.search(reading) and ENDING.search(reading):
                key = hashlib.sha256(f"{group}/{ref}/{i}".encode()).digest()
                eligible.append((key, ref, i, word, reading))
    if len(eligible) < source["labels"]:
        raise ValueError(f"Too few reference tokens for {group}: {len(eligible)}")
    chosen = sorted((ref, i, word, reading) for _, ref, i, word, reading in sorted(eligible)[:source["labels"]])
    reviewed = review(group, chosen, entries)
    selected_refs = {ref for ref, *_ in chosen + reviewed}
    selected = [
        {"ref": ref, "tokens": [{"word": word, "after": after} for word, after, _ in tokenize(text)]}
        for ref, text in entries.items() if ref in selected_refs
    ]
    return selected, chosen, reviewed


def local_rows(filename):
    with Path(__file__).with_name(filename).open(encoding="utf-8", newline="") as stream:
        return list(csv.DictReader(stream, delimiter="\t"))


def review(group, labels, entries):
    reviewed = {(ref, i): (word, reading) for ref, i, word, reading in labels}
    for row in local_rows(f"reference_{group}_review.tsv"):
        key = row["ref"], int(row["token"])
        word, _ = reviewed.pop(key)
        if row["verdict"] == "corrected":
            reading = row["reading"]
            if MARKS.sub("", reading) != word:
                raise ValueError(f"Unaligned review correction: {key}")
            reviewed[key] = word, reading
        elif row["verdict"] != "unresolved":
            raise ValueError(f"Unknown review verdict: {key}")
    if group == "qays":
        imported = {(ref, i) for ref, i, *_ in labels}
        for row in local_rows("reference_qays_extra.tsv"):
            ref, i, reading = row["ref"], int(row["token"]), row["reading"]
            word, _, _ = list(tokenize(entries[ref]))[i]
            if (ref, i) in imported or (ref, i) in reviewed or MARKS.sub("", reading) != word:
                raise ValueError(f"Duplicate or unaligned additional review target: {ref}/{i}")
            reviewed[ref, i] = word, reading
    return sorted((ref, i, word, reading) for (ref, i), (word, reading) in reviewed.items())


def audit_summary(group, labels):
    reviews = [row for row in local_rows("reference_audit.tsv") if row["group"] == group]
    sample = [labels[len(labels) * i // 20 + 2][:2] for i in range(20)]
    if sample != [(row["ref"], int(row["token"])) for row in reviews]:
        raise ValueError(f"{group} audit offsets do not align to the selected readings")
    return {
        outcome: sum(row["verdict"] == outcome for row in reviews)
        for outcome in ("agrees", "incomplete", "unresolved")
    }


def write_labels(path, labels):
    with path.open("w", encoding="utf-8", newline="") as out:
        writer = csv.writer(out, delimiter="\t", lineterminator="\n")
        writer.writerow(("split", "ref", "token", "word", "reading"))
        writer.writerows(("test", *label) for label in labels)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("group", choices=SOURCES)
    parser.add_argument("input", type=Path)
    parser.add_argument("output", type=Path, help="New output directory")
    args = parser.parse_args()
    selected, labels, reviewed = prepare(args.group, args.input)
    review = audit_summary(args.group, labels)
    args.output.mkdir()
    with (args.output / "source.json").open("w", encoding="utf-8") as out:
        json.dump({"id": args.group, **SOURCES[args.group], "passages": selected}, out, ensure_ascii=False)
    write_labels(args.output / "imported.tsv", labels)
    if reviewed:
        write_labels(args.output / "reviewed.tsv", reviewed)
        print(f"{args.group}: {len(reviewed)} context-reviewed readings")
    print(f"{args.group}: {len(labels)} imported readings in {len(selected)} passages. Audit: {review}")


if __name__ == "__main__":
    main()
