"""Plan or sample unlabelled evaluation candidates. See docs/nlp-review-panels.md."""
import argparse
import csv
import hashlib
import io
import json
from pathlib import Path
import re
import unicodedata
import time
import urllib.error
import urllib.request
import xml.etree.ElementTree as ET

FOLIO = "ad4691881350f834ee83a07c4280cb57d3711683"
MIRROR = "https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/2b3bd0b3bd6cbb8c57bfe3ec7ba4685383a8e353/authors/"
GANJOOR = "https://raw.githubusercontent.com/sajad2025/ganjoor/c186d39fcddeab3597c240f2d851f66e127624e1/"
BY = "https://creativecommons.org/licenses/by/4.0/"


def catalog():
    # The five paths and byte pins correspond to the cited CrispFolio manifests.
    entries = [
        ("ar", "theology", "arabic_vocalized_index", "al-kulayni/works/al-kafi-vol-1-book-3/thaqalayn/ar-vocalized.csv",
         352836, "893a8f63befd78ee8002677c4b837153159beae7db00d766edd482caaef5ffe4",
         "Al-Kulaynī, al-Kāfī I.3, Kitāb al-tawḥīd. Arabic reports via Stichting Thaqalayn, https://thaqalayn.com/book/1."),
        ("ar", "philosophy", "hq_etext_works", "bar-hebraeus/works/hindawi-73717407/hindawi-hallberg-73717407/ar-etext.txt",
         115637, "8dd4b269d984b3bcc57eaab177157c9ed17fc345ee0e2978dbd1f129f6ac825d",
         "Bar Hebraeus, مختصر في علم النفس الإنسانية, Hindawi 73717407. Andreas Hallberg (2024), The Arabic E-Book Corpus v1, https://doi.org/10.5878/7rbh-gy93."),
        ("grc", "philosophy", "vetera_novis_works", "proclus/works/elementatio-theologica-proclus/vetera-novis/grc-tei.xml",
         373492, "e5557ba3ed23191a2ef12b68ba4b96987f0ccf990cceaaa46caed298a4dbf297",
         "Proclus, Elements of Theology, Greek text of E. R. Dodds (Oxford, Clarendon Press, 1933, 2nd ed. 1963), propositions 1–65. Digitized by Vetera Novis, https://veteranovis.org/works/elementatio-theologica-proclus."),
        ("he", "essay", "ben_yehuda_works", "moshe-leib-lilienblum/works/pby-661/project-ben-yehuda/he-plain.txt",
         79470, "aa50af972e6e67d3c0c97b7b6434d383613abc7ad498f3389e4d808ff3bff94e",
         "Moshe Leib Lilienblum, נוספות להמאמר ״ארחות התלמוד״ (1912). Project Ben-Yehuda volunteers, https://benyehuda.org/read/661."),
        ("la", "jurisprudence", "medieval_etexts", "juan-gines-de-sepulveda/works/salamanca-w0095/salamanca/la-tei.xml",
         484837, "fedd18f1d1f818e3caea825c545946f3fc7c4f9c125dacd0743b857c24c6e053",
         "Juan Ginés de Sepúlveda, Apologia pro libro de iustis belli causis. The School of Salamanca, Akademie der Wissenschaften und der Literatur Mainz, https://id.salamanca.school/texts/W0095."),
    ]
    for lang, genre, manifest, path, size, digest, credit in entries:
        yield dict(lang=lang, genre=genre, url=MIRROR + path, bytes=size, sha256=digest,
                   evidence=f"https://github.com/CrispStrobe/CrispFolio/blob/{FOLIO}/tool/{manifest}.json",
                   license="Public domain (IL/US)" if lang == "he" else BY, credit=credit)
    for i, (size, blob) in enumerate([
        (173708, "4177b32701728e8e8a69e11c585dc9bb1d27cdf9"),
        (84253, "7e599fbd9fda4b00997b33c7098ce5546f0c568d"),
        (300000, "26033b8202aa69d0a618b84b5c5fe3acee9b7d57"),
        (92910, "3a33a843f7ad492854c6b523675995dccf9e62dd"),
        (60663, "60ed1bd1385f6e0d31b770ee6530cc90424d0a71"),
        (79842, "8febf286ff86c457f5266f1779e5166d5117cefd"),
        (113624, "29de928a34497944ef0f2b915cdd60f90edaa41c"),
        (64627, "df688ea9ba0307cff092fb1d91698a3ab0347bc5"),
        (52298, "05dca7bea3e5974faf0d910e0e35b5251f5715f5"),
    ], 1):
        yield dict(lang="fa", genre="quatrains", url=GANJOOR + f"data/khayyam/robaee/{i}.json",
                   bytes=size, git_blob=blob, license=BY, evidence=GANJOOR + "LICENSE-DATA",
                   credit="Khayyam. Persian poetry text courtesy of گنجور — ganjoor.net (Habib Hadianfard and contributors), republished under CC-BY-4.0 via sajad2025/ganjoor on GitHub.")


def tusi_catalog():
    revision = "3d29bff05d3692cb4f9c7ec3587015f9fb194475"
    mirror = f"https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/{revision}/"
    evidence = (
        "https://github.com/CrispStrobe/CrispFolio/blob/"
        "044155ae5ab5ad66e037b67726253d327082451a/docs/ARABIC_TUSI.md"
    )
    pins = json.loads(Path(__file__).with_name("thaqalayn_volume_hashes.json").read_text())
    for volume, size in enumerate((1489395, 1261558, 1148419, 1752979), 2):
        book = volume + 40
        path = f"authors/al-tusi/works/tahdhib-al-ahkam-vol-{volume}/thaqalayn/source-reports.json"
        yield dict(lang="ar", genre=f"tahdhib-vol-{volume}", url=mirror + path,
                   bytes=size, sha256=pins[str(book)], evidence=evidence, license=BY,
                   credit=f"Al-Ṭūsī, Tahḏīb al-aḥkām, vol. {volume}. Arabic reports via "
                          f"Stichting Thaqalayn, https://thaqalayn.com/book/{book}.",
                   book=book)


def passages(source):
    for attempt in range(5):
        try:
            with urllib.request.urlopen(source["url"], timeout=45) as response:
                raw = response.read(source["bytes"] + 1)
            break
        except urllib.error.HTTPError as error:
            if attempt == 4 or error.code not in (429, 500, 502, 503, 504):
                raise
            time.sleep(2**attempt)
    if "git_blob" in source:
        digest = hashlib.sha1(f"blob {len(raw)}\0".encode() + raw).hexdigest()
    else:
        digest = hashlib.sha256(raw).hexdigest()
    if len(raw) != source["bytes"] or digest != source.get("sha256", source.get("git_blob")):
        raise ValueError(f"source mismatch {source['url']}")
    suffix = Path(source["url"]).suffix
    if "book" in source:
        for report in json.loads(raw):
            text = report["arabic"]
            reference = report["reference"]
            if (not reference.startswith(f"/hadith/{source['book']}/")
                    or hashlib.sha256(text.encode()).hexdigest() != report["sha256"]):
                raise ValueError(f"invalid report {reference}")
            yield reference, text
    elif suffix == ".json":
        verses = json.loads(raw)["poem"]["verses"]
        if len(verses) != 4 or [v["vOrder"] for v in verses] != [1, 2, 3, 4]:
            raise ValueError("unexpected quatrain structure")
        yield "verses", " ".join(v["text"] for v in verses)
    elif suffix == ".csv":
        yield from csv.reader(io.StringIO(raw.decode("utf-8-sig")))
    elif suffix == ".xml":
        body = ET.fromstring(raw).find(".//{*}body")
        if body is None:
            raise ValueError("missing TEI body")
        for el in body.iter():
            if el.tag.split("}")[-1] in {"note", "rdg", "fw", "del", "orig", "sic", "abbr"}:
                tail = el.tail
                el.clear()
                el.tail = tail
        for i, p in enumerate(body.findall(".//{*}p"), 1):
            yield f"p{i}", "".join(p.itertext())
    else:
        yield from enumerate(raw.decode("utf-8-sig").splitlines(), 1)


def windows(text):
    text = unicodedata.normalize("NFKD", text.casefold()).translate(str.maketrans("يكى", "یکی"))
    words = "".join(c if c.isalpha() else " " for c in text
                    if c != "ـ" and unicodedata.category(c) not in {"Mn", "Cf"}).split()
    return {" ".join(words[i:i+6]) for i in range(len(words) - 5)}


def matching_script(text, language):
    script = {"ar": "ARABIC", "fa": "ARABIC", "grc": "GREEK", "he": "HEBREW", "la": "LATIN"}[language]
    letters = [c for c in text if c.isalpha()]
    return bool(letters) and sum(script in unicodedata.name(c, "") for c in letters) >= .9 * len(letters)


def screen(pool, files):
    # Store only candidate windows, even when screening a large training split.
    wanted = set().union(*(row[0] for row in pool))
    blocked = set()
    receipts = []
    for path in files:
        digest = hashlib.sha256()
        usable = 0
        with path.open("rb") as f:
            for line in f:
                digest.update(line)
                row = json.loads(line)
                words = row[2] if isinstance(row, list) else row["words"]
                if not isinstance(words, list) or not words:
                    raise ValueError(f"invalid token sequence in {path}")
                keys = windows(" ".join(words))
                usable += bool(keys)
                blocked.update(keys & wanted)
        if not usable:
            raise ValueError(f"no usable six-word windows in {path}")
        receipts.append(dict(file=path.name, sha256=digest.hexdigest(), usable_rows=usable))
    return blocked, receipts


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--language", choices=["ar", "grc", "he", "la", "fa"])
    parser.add_argument("--exclude", type=Path, nargs="+")
    parser.add_argument("--sample", action="store_true")
    parser.add_argument("--tahdhib", action="store_true", help="use al-Ṭūsī volumes 2–5 only")
    args = parser.parse_args()
    if args.tahdhib and args.language != "ar":
        parser.error("--tahdhib requires --language ar")
    if args.sample and not (args.language and args.exclude):
        parser.error("--sample requires --language and --exclude")
    sources = [s for s in (tusi_catalog() if args.tahdhib else catalog()) if not args.language or s["lang"] == args.language]
    report = dict(use="evaluation_only", status="needs_review", sources=sources)
    if args.sample:
        pool = []
        for source in sources:
            for ref, passage in passages(source):
                segments = [passage] if args.language == "fa" else re.split(r"(?<=[.!?؟。׃·])\s+", passage)
                for i, sentence in enumerate(segments):
                    text = " ".join(sentence.split())
                    keys = windows(text)
                    if keys and len(text.split()) <= 80 and matching_script(text, args.language):
                        uid = hashlib.sha256(f"{source['url']}#{ref}:{i} {text}".encode()).hexdigest()
                        pool.append((keys, dict(id=uid, ref=str(ref), segment=i, text=text,
                                                source=source["url"], genre=source["genre"])))
        seen, report["exclusions"] = screen(pool, args.exclude)
        panels = {s["genre"]: [] for s in sources}
        for keys, row in sorted(pool, key=lambda pair: pair[1]["id"]):
            panel = panels[row["genre"]]
            if len(panel) < 8 and keys.isdisjoint(seen):
                panel.append(row)
                seen.update(keys)
        for genre, rows in panels.items():
            if not rows:
                raise ValueError(f"no candidates for {genre}")
        report["panels"] = panels
    print(json.dumps(report, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
