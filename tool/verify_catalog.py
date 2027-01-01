"""Audit generated HF work entries with pinned catalog/variants.jsonl snapshots.

Run from repository root. Supply --cache DIR to reuse snapshots named by commit.
"""
import argparse
import json
import re
import subprocess
from collections import defaultdict
from pathlib import Path

SRC = Path("packages/folio_import/lib/src")
HQ = {"hq_arabic", "hq_hebrew", "arabic_vocalized", "tafsir", "quran_studies", "alcorpus"}


# These generated works carry path|revision|digest. HQ rows use a different
# order. Keep the two formats explicit so a missing digest cannot pass.
WITNESS_PREFIXES = (
    "reichenau-ground-truth.", "vetera-commentaries-", "vetera-library-",
    "neoplatonic.", "vn-independent-replacements.", "vn-spanish-wikisource.",
    "reformed-library-", "early-modern-tcp.", "creeds-and-councils.", "ref-transcriptions.", "zwingli-oll.",
    "speculative-philosophy-",
    "medieval-ocr.blb-", "medieval-tei.leipzig-", "medieval-tei.berlin-",
    "scta.", "wroot-bonaventure.", "persian-en.hafez-divan-clarke-ocr-",
    "scholarly-etexts.", "lta-annotated.", "medieval-tei-research.lta-", "medieval-tei-research.textor-", "medieval-tei-research.digiliblt-", "author-expansion.", "otzar-",
)
DIGEST_FIRST = {"dcgas", "humarec", "ayn_nazar", "judaica_etext_a", "judaica_etext_b"}
REVISION_FIRST = {"christian_commentaries", "christian_sermons", "scholarly_etexts", "spiritual_texts", "mtp_classics_a", "mtp_sanskrit_a", "mtp_sanskrit_b"}
CHECK_LICENCE = HQ | DIGEST_FIRST | REVISION_FIRST | {
    "author_expansion", "otzar_etext_a", "otzar_etext_b", "otzar_dicta",
    "reformed_library_a", "reformed_library_b", "early_modern_tcp", "ref_transcriptions", "zwingli_oll",
    "speculative_philosophy_a", "speculative_philosophy_b",
    "scta", "wroot_bonaventure", "reichenau_ground_truth", "vetera_commentaries_a",
    "vetera_commentaries_b", "vetera_library_a", "vetera_library_b", "lta_annotated",
    "neoplatonic", "vn_independent_replacements", "vn_spanish_wikisource",
}


def entries():
    source = (SRC / "collections.dart").read_text()
    pins = dict(re.findall(r"const _(\w+) = '([0-9a-f]{40})';", source))
    mirror = re.search(r"'([0-9a-f]{40})/\$place'", source)[1]
    ocr = re.search(r"resolve/([0-9a-f]{40})/\$\{work.place\}", source)[1]
    seen = set()
    for file in sorted((SRC / "works").glob("*.g.dart")):
        # The generator shards large collections as name_1.g.dart, etc.
        # Preserve the collection-specific fallback revision and licence rules.
        name = re.sub(r"_\d+$", "", file.name.split(".")[0])
        for line in file.read_text().splitlines():
            cells = line.split("\t")
            if len(cells) < 7 or not cells[6].startswith("authors/"):
                continue
            key = cells[0]
            if key in seen:
                raise ValueError(f"duplicate work {key}")
            seen.add(key)
            path, *extra = cells[6].split("|")
            rev = pins["catalogCommit"]
            bonaventure_scta = key == "bonaventure.sentences-scta"
            if bonaventure_scta or name in REVISION_FIRST or key.startswith(WITNESS_PREFIXES):
                if len(extra) != 2:
                    raise ValueError(f"missing witness revision or digest {key}")
                rev, digest = extra
                extra = [digest]
            elif name in DIGEST_FIRST:
                if len(extra) != 2:
                    raise ValueError(f"missing digest or revision {key}")
                digest, rev = extra
                extra = [digest]
            elif name in HQ:
                if len(extra) > 2:
                    raise ValueError(f"unexpected source fields {key}")
                rev = extra[1] if len(extra) == 2 else pins["hqRevision"]
            elif name in {"openmgh", "salamanca"}:
                rev = pins["medievalCommit"]
            elif name in {"medieval_tei", "medieval_tei_research"}:
                rev = pins["medievalTeiCommit"]
            elif name == "medieval_ocr":
                rev = ocr
            elif name in {"historical_arabic_judaica", "sefaria_vocalized"}:
                rev = pins["historicalCorpusCommit"]
            elif name in {"vetera_novis", "vetera_novis_sa", "bonaventure", "public_domain"}:
                rev = pins["historicalCorpusCommit"] if key.endswith(".la") else mirror
            if not re.fullmatch("[a-f0-9]{40}", rev) or ".." in path.split("/"):
                raise ValueError(f"invalid source {key}")
            if extra or name in HQ:
                if not extra or not re.fullmatch("[a-f0-9]{64}", extra[0]):
                    raise ValueError(f"invalid digest {key}")
            check_licence = bonaventure_scta or name in CHECK_LICENCE or key.startswith(("medieval-tei-research.lta-", "medieval-tei-research.textor-", "medieval-tei-research.digiliblt-", "otzar-", "scholarly-etexts."))
            if check_licence and (len(cells) < 8 or not cells[7].strip()):
                raise ValueError(f"missing licence {key}")
            licence = cells[7] if check_licence else None
            if name == "spiritual_texts":
                # The reader labels the historical edition, while the mirror
                # records the full terms of the distributed Gutenberg file.
                from spiritual_texts import LIC, TERMS
                if licence != "LicenseRef-Public-Domain" or len(cells) < 9 or TERMS not in cells[8]:
                    raise ValueError(f"invalid edition or missing Gutenberg terms {key}")
                licence = LIC
            yield rev, key, path, extra[0] if extra else None, licence


def audit(cache):
    groups = defaultdict(list)
    for rev, *record in entries():
        groups[rev].append(record)
    failures = []
    for rev, records in groups.items():
        local = cache / rev if cache else None
        if local and local.exists():
            data = local.read_bytes()
        else:
            url = f"https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/{rev}/catalog/variants.jsonl"
            data = subprocess.check_output(["curl", "-fsSL", "--retry", "2", "--max-time", "90", url])
        variants = [json.loads(line) for line in data.splitlines()]
        index = {v["path"]: v for row in variants
                 for v in [row if "path" in row else row["variant"]]}
        if local and not local.exists():
            cache.mkdir(parents=True, exist_ok=True)
            local.write_bytes(data)
        for key, path, digest, licence in records:
            item = index.get(path)
            published = item.get("licence") if item else None
            # Mirror the SCTA importer’s explicit spelling conversion in
            # integrate_doctrina.scta_pins. Other licence names must match exactly.
            if key.startswith("scta.") and published == "public_domain":
                published = "LicenseRef-Public-Domain"
            if (
                key.startswith("speculative-philosophy-a.")
                and published == "BKV site statement (no formal licence); underlying edition public domain"
            ):
                published = "LicenseRef-Public-Domain"
            if not item or (digest and item["sha256"] != digest) or (licence and published != licence):
                failures.append(f"{key} differs from {rev}/{path}")
    if failures:
        raise SystemExit("\n".join(failures))
    print(sum(map(len, groups.values())), "works checked against", len(groups), "snapshots")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cache", type=Path)
    audit(parser.parse_args().cache)
