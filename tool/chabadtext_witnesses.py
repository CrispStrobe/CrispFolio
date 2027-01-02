"""Exact independently licensed Chabad editions in Sefaria's official export.

The separate legacy ChabadText ZIM has a different licence. No material from
that archive appears in this registry. URLs, copyright notes and live version
metadata are checked before any HF publication. Version-specific hashes bind
the reviewed digital texts, including partial translations.
"""
from concurrent.futures import ThreadPoolExecutor
from hashlib import sha256
import json
from pathlib import Path
import re
from urllib.parse import quote

from mirror_hq_hebrew import get, stats
from mirror_torahcloud_discovery import segments

ROOT = Path(__file__).resolve().parent
KEHOT = "Kehot Publication Society"
COMMUNITY = "Sefaria Community Translation"
TANYA_EN = KEHOT + " (English Translation)"
MARKEL = "Translated by Rabbi Amiram Markel, 2023"
BASE = "https://www.sefaria.org/api/"
EXPORT = "https://storage.googleapis.com/sefaria-export/json/Chasidut/Chabad/"
SOURCES = {
    KEHOT: ("he", "CC-BY-NC", "http://kehot.com", "© Kehot Publication Society"),
    TANYA_EN: ("en", "CC-BY-NC", "http://kehot.com", "© Kehot Publication Society"),
    COMMUNITY: ("en", "CC0", "https://www.sefaria.org", ""),
    MARKEL: ("en", "CC-BY", "http://neirot.com/the-gate-of-unity-with-hebrew/", ""),
}
LICENSES = {
    "CC-BY-NC": ("CC-BY-NC-4.0", "B", "https://creativecommons.org/licenses/by-nc/4.0/"),
    "CC0": ("CC0-1.0", "A", "https://creativecommons.org/publicdomain/zero/1.0/"),
    "CC-BY": ("CC-BY-3.0", "A", "https://creativecommons.org/licenses/by/3.0/"),
}
ZALMAN = ("shneur-zalman-of-liadi", "Shneur Zalman of Liadi", "shneur-zalman-of-liadi")
EDITOR = ("kehot-publication-society", "Kehot Publication Society (reference volumes)", None)
# Stable CrispFolio work and author identifiers precede exact Sefaria author slugs.
SPECS = [
    ("Derekh Mitzvotekha", "derech-mitzvotecha",
     ("menachem-mendel-schneersohn", "Menachem Mendel Schneersohn (Tzemach Tzedek)",
      "menachem-mendel-schneersohn-(third-lubavitcher-rebbe)"), [
         (KEHOT, "52bbf411c83f3c79c5ea06de36768e1ab2698e40fc4b8e9d9ad70342afeab37e"),
         (COMMUNITY, "8c1d8dc10e216013967eb2a5c338dc302bb9043bdc63910f87a2c8908031bc1f")]),
    ("Likkutei Torah", "likkutei-torah", ZALMAN, [
        (KEHOT, "1100280eb886ccd64494b70848ceedef4ba1e94b6e8912e57aa5dc598cab467b"),
        (COMMUNITY, "ff6432630473ebaf7925746593051c0c1b8144646029eb0769b492f2fec6ce60")]),
    ("Torah Ohr", "torah-ohr", ZALMAN, [
        (KEHOT, "529cff99fb16b25a76571ff778fd64d7d834d4c4fe9a9dc15262c7c0036b980d"),
        (COMMUNITY, "a22b9c6c6d76c00894cbb7382b2e2cb08688c47326a5683144098e1b6a619a66")]),
    ("Sources and References on Likkutei Torah", "sources-and-references-on-likkutei-torah", EDITOR, [
        (KEHOT, "f6e37412f53eb1f6ad09d3ea815c4d66a9783b3bc24a00d64b4a7305eb270e64")]),
    ("Sources and References on Torah Ohr", "sources-and-references-on-torah-ohr", EDITOR, [
        (KEHOT, "fd57fb399bc342eb864732540c6fc42668acc700c63ec9faef145ac67bb95d0b")]),
    ("Tanya", "tanya", ZALMAN, [
        (TANYA_EN, "d1d12e3e13f160a769a03aa27ded67f8eb4ac35ae43e544be373f8d7d5f2846d"),
        (COMMUNITY, "633520c8bf17d3cc895056a71ba74758a3233e9e7be8abc0e4057c26a1b0f628")]),
    ("The Gate of Unity", "the-gate-of-unity",
     ("dovber-schneuri", "Dovber Schneuri of Lubavitch", "dov-baer-schneuri"), [
         (MARKEL, "5e1636558433accb3778ad22bdac4e6674fb3d6be8233ee1d3085d7f8bd019cf")]),
]


def check_index(spec, index):
    title, _, (_, _, slug), _ = spec
    if index.get("title") != title or index.get("categories") != ["Chasidut", "Chabad"]:
        raise ValueError(f"Chabad title/category drift: {title}")
    if slug is None:
        if (index.get("authors") or index.get("dependence") != "Commentary"
                or index.get("collective_title") != "Sources and References"
                or index.get("base_text_titles") != [title.removeprefix("Sources and References on ")]):
            raise ValueError(f"reference work identity drift: {title}")
    elif index.get("authors") != [slug]:
        raise ValueError(f"Chabad author drift: {title}")


def check_version(title, version, record):
    language, grant, source, notice = SOURCES[version]
    expected = {"title": title, "versionTitle": version, "language": language,
                "actualLanguage": language, "license": grant, "versionSource": source}
    if (any(record.get(k) != v for k, v in expected.items())
            or record.get("versionNotes", "") != notice):
        raise ValueError(f"Chabad rights or edition drift: {title} / {version}")


def visible(node):
    return [s for s in segments(node) if re.sub(r"<[^>]*>", "", s).strip()]


def acquire(spec, out):
    title, work, (author, name, slug), editions = spec
    normalized = quote(title.replace(" ", "_"), safe="")
    index_url = BASE + "v2/raw/index/" + normalized
    versions_url = BASE + "texts/versions/" + normalized
    hosts = {"www.sefaria.org", "sefaria.org"}
    index = json.loads(get(index_url, hosts))
    check_index(spec, index)
    versions = json.loads(get(versions_url, hosts))
    rows = []
    for version, expected_sha in editions:
        language, grant, source, notice = SOURCES[version]
        licence, tier, license_url = LICENSES[grant]
        matches = [v for v in versions if v.get("versionTitle") == version
                   and v.get("language") == language]
        if len(matches) != 1:
            raise ValueError(f"expected exactly one version: {title} / {version}")
        check_version(title, version, matches[0])
        filename = version.replace("(", "").replace(")", "") + ".json"
        directory = "Hebrew" if language == "he" else "English"
        url = EXPORT + quote(f"{title}/{directory}/{filename}", safe="/")
        raw = get(url, {"storage.googleapis.com"})
        if sha256(raw).hexdigest() != expected_sha:
            raise ValueError(f"Chabad export digest changed: {title} / {version}")
        doc = json.loads(raw)
        check_version(title, version, doc)
        if doc.get("categories") != index["categories"] or not isinstance(doc["text"], dict):
            raise ValueError("Chabad export schema changed")
        text = doc["text"]
        present = visible(text)
        if not present:
            raise ValueError("empty Chabad edition")
        nonempty = len(present)
        words = sum(len(re.sub(r"<[^>]*>", "", s).split()) for s in present)
        populated = sum(bool(visible(v)) for v in text.values())
        source_id = "sefaria-tc-" + sha256(f"{title}|{version}|{language}".encode()).hexdigest()[:12]
        variant = language + "-json"
        path = f"authors/{author}/works/{work}/{source_id}/{variant}.json"
        if version == COMMUNITY:
            quality = "unreviewed-community-translation"
            scope = ("Partial community translation. Translation method and contributor identities "
                     "have not been independently established. No semantic alignment claim.")
        elif version in (TANYA_EN, MARKEL):
            quality = "published-translation"
            scope = ("Published English translation attributed to " + (KEHOT if version == TANYA_EN
                     else "Rabbi Amiram Markel (2023)") + ". No independent collation or alignment review.")
        elif slug is None:
            quality = "editorial-references"
            scope = ("Separately credited Kehot reference volume. The Sefaria index supplies "
                     "a base work relationship and omits the individual editor.")
        else:
            quality = "source-etext"
            scope = "Kehot Hebrew edition. Digitization method unspecified. No independent collation."
        scope += f" {populated} of {len(text)} top-level source sections contain text."
        if title == "Derekh Mitzvotekha" and version == COMMUNITY:
            scope += " Only the first commandment is represented."
        if title == "Derekh Mitzvotekha" and language == "he":
            scope += " Separate from the three-chapter Wikisource witness."
        display = title + (" — partial English" if version == COMMUNITY else "")
        credit = (f"{name}, {title}. {version}. {notice + '. ' if notice else ''}"
                  f"Sefaria and edition contributors. {licence}, {license_url} "
                  f"Source {source}. Unchanged JSON {url}")
        row = dict(id=source_id+"-"+language, kind="sefaria-exact", title=title,
                   display_title=display, author=author, author_name=name, work=work,
                   source_id=source_id, variant=variant, language=language, export_language=language,
                   licence=licence, tier=tier, path=path, sha256=expected_sha, bytes=len(raw),
                   credit=credit, source_url=url, version=version, api=versions_url,
                   source_license=grant, source_licence_url=license_url, version_source=source,
                   version_notes=notice, heTitle=doc["heTitle"], categories=doc["categories"],
                   pointing=stats(doc), nonempty_segments=nonempty,
                   empty_segments=len(list(segments(text)))-nonempty, scope=scope,
                   authors_api=index_url, source_author=slug, word_count=words,
                   quality=quality, populated_sections=populated, section_count=len(text))
        if slug is None:
            row["base_text_titles"] = index["base_text_titles"]
        dest = out / path
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(raw)
        rows.append(row)
    return rows


def build(out):
    with ThreadPoolExecutor(max_workers=4) as pool:
        groups = pool.map(lambda spec: acquire(spec, Path(out)), SPECS)
        rows = [r for group in groups for r in group]
    if len({r["sha256"] for r in rows}) != len(rows):
        raise ValueError("duplicate exact source")
    return dict(schema=1, scope="Sefaria Chabad editions with exact version and source checks", works=rows, attachments=[])


if __name__ == "__main__":
    import argparse
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("--registry", type=Path, default=ROOT / "chabadtext_witnesses.json")
    parser.add_argument("--prepare", action="store_true")
    args = parser.parse_args()
    registry = build(args.out)
    if args.prepare:
        args.registry.write_text(json.dumps(registry, ensure_ascii=False, indent=2)+"\n", encoding="utf-8")
    elif registry != json.loads(args.registry.read_text(encoding="utf-8")):
        raise ValueError("Chabad registry changed")
    print("verified", len(registry["works"]), "editions")
