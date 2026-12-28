#!/usr/bin/env python3
"""Build a CC BY 4.0 Arabic forms table and its three required companions.

Linux, Python 3.11+, gcc and g++. No credentials or publishing operations.
Run python3 tool/build_arabic_forms.py --stage review --build to generate and
verify. Omit --build to check a staged review offline before publication.
"""
import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
from urllib.request import urlopen


PREFIX = Path("lexical/v2/arabic-chainbank-v1.3")
OUTPUT = {
    "forms.tsv": (2705697, "f62134833d4f7638b5e6e453c88d8f73920613fab8c09c1bb86c6e9ed8ed90bd"),
    "forms-ATTRIBUTION.txt": (3293, "8b611b50e8ffffb306c75812445fcb817098277bbd184fa4b9fd65cf94cc70f8"),
    "forms-LICENSE.txt": (442, "214965747a90efe3e5268d367192bb077f1101620662cba71d59d902000b2d94"),
    "forms-NOTICE.txt": (1799, "ce2f9c051786a37e4eb72367e6a6c9ea256b702137d4187bb0bfbda38f860efd"),
}
NLP = "706e7fe0342e3de8f2f759cd5d86c8438796a43b"
EMBED = "fac4dc9461d4b44a95ab821d2715f4c689dde5ea"
CHAIN = "d41ab8a7bbb7b9573c3000c7aee7ecc177c6a5a5"
CAMEL = "d5364e04af7a40b0c9044ed127606e585be15272"
RAW = "https://raw.githubusercontent.com/"
PROOFING = f"https://huggingface.co/cstr/camel-morph-msa-v1.0/resolve/{CAMEL}/proofing-bin/"
CSV = f"{RAW}CAMeL-Lab/ArabicChainBank/{CHAIN}/chainbank/chainbank_v1.3.csv"
CSV_SHA = "bcf3a4f15f7ea5edba24ade243196ecd04dd3b80afaadaaf80464571e6e38e7c"
TEXT_SHA = "638f95c8f343deb93886cf5af496369a19c438c617e612530c46d0e8a93b99b3"
MANIFEST_SHA = "357540af897af5dd2a0f7fc84518cc875c4481e3e566c30ca0a5043a52290f71"
SCRIPTS = {
    "scripts/import-lexicon.py": "68882b5c2c9f920bf6e3513e105baa16da0eaa1728cfed85ceee963a96c4b9a1",
    "scripts/export_arabic_principal.py": "6defcaf00ad7d4be31d85900f1ed917d14e79cbda7e5d42dc80a74f43aed3e28",
    "tests/arabic_principal.py": "100d332252eb33670f407c45cbdd1cc4c7eed4757f0232a2d66326f8c850c397",
}
# Only the standalone morphology target and its transitive includes.
EMBED_FILES = (
    "src/arabic_morph.cpp", "src/arabic_morph.h", "src/arabic_morph_tables.h",
    "src/core/env_gate.h", "src/core/json.h", "src/core/json_value.h",
    "src/core/py_str.h", "src/core/py_str_tables.h", "src/core/sha256.h",
    "src/core/shortest_double.c", "src/core/shortest_double.h",
) + tuple("src/core/third_party/ryu/" + name for name in (
    "common.h", "d2s.c", "d2s_full_table.h", "d2s_intrinsics.h",
    "d2s_small_table.h", "digit_table.h", "ryu.h",
))
EMBED_TREE_SHA = "4cbea7c50cd5f47c79e007a22c22b167af4abaaf9165707ef93c931c7b6a9116"
ATTRIBUTION = """\
Arabic principal forms for Modern Standard Arabic

The generated data in forms.tsv is available under Creative Commons
Attribution 4.0 International (CC BY 4.0).
https://creativecommons.org/licenses/by/4.0/
https://creativecommons.org/licenses/by/4.0/legalcode

Sources and credits

Arabic ChainBank v1.3, Reham Marzouk and Nizar Habash. ChainBank draws on
Camel Morph MSA v1.0. Its README licenses the data files under CC BY 4.0.
Reham Marzouk, Sondos Krouna and Nizar Habash (2025), A Derivational
ChainBank for Modern Standard Arabic.
https://aclanthology.org/2025.abjadnlp-1.9/
https://github.com/CAMeL-Lab/ArabicChainBank/blob/d41ab8a7bbb7b9573c3000c7aee7ecc177c6a5a5/README.md
https://raw.githubusercontent.com/CAMeL-Lab/ArabicChainBank/d41ab8a7bbb7b9573c3000c7aee7ecc177c6a5a5/chainbank/chainbank_v1.3.csv
CSV SHA-256 bcf3a4f15f7ea5edba24ade243196ecd04dd3b80afaadaaf80464571e6e38e7c
Imported chainbank.lex SHA-256 638f95c8f343deb93886cf5af496369a19c438c617e612530c46d0e8a93b99b3

Camel Morph MSA v1.0 (c) 2024 by New York University Abu Dhabi is licensed under CC BY 4.0.
The binary database used for generation was converted from the version
without probability fields. Its original LICENSE and NOTICE accompany this
file as forms-LICENSE.txt and forms-NOTICE.txt. The notice includes the
database citation, provenance caveat and prior changes.
https://huggingface.co/cstr/camel-morph-msa-v1.0/tree/d5364e04af7a40b0c9044ed127606e585be15272/proofing-bin
Manifest SHA-256 357540af897af5dd2a0f7fc84518cc875c4481e3e566c30ca0a5043a52290f71
camel_morph_msa_v1.0.proofing.cmorph SHA-256 fc9d9109ddb5430da94def715df05b563cb37ffaec508f3514668ded19438909

Changes and limitations

CrispNLP assigned stable entry IDs and converted the CSV into a lexical
pack. CrispEmbed generated uncliticized forms. The exporter retained lexical
readings matching the vocalized headword, root and part of speech. It
skipped entries with no definition, missing roots or ambiguous ID suffixes.
Readings that share a key can belong to distinct senses. Alternatives are
generated candidates and have not received sense-by-sense human review.

Verb columns give the active masculine singular past and present indicative
in the third person and imperative in the second person. Noun and adjective
plurals use the indefinite nominative and permit both genders. Empty fields
mean no retained match. Pipe characters separate alternatives. Each row
is indexed by ChainBank entry ID. There are 28,230 rows of data.

Reproduction

Build the standalone Arabic morphology library (ABI 4) from
https://github.com/CrispStrobe/CrispEmbed/tree/fac4dc9461d4b44a95ab821d2715f4c689dde5ea/tools/arabic_morph
CrispNLP conversion, export and validation scripts are pinned to
https://github.com/CrispStrobe/CrispNLP/tree/706e7fe0342e3de8f2f759cd5d86c8438796a43b
Use Python 3.11 or later from the CrispNLP repository root. Replace LIBRARY
and DATABASE below with the library path and the proofing binary path.

python3 scripts/import-lexicon.py chainbank chainbank_v1.3.csv chainbank.lex
python3 scripts/export_arabic_principal.py LIBRARY DATABASE chainbank.lex forms.tsv
python3 tests/arabic_principal.py LIBRARY DATABASE chainbank.lex forms.tsv --all

forms.tsv SHA-256 f62134833d4f7638b5e6e453c88d8f73920613fab8c09c1bb86c6e9ed8ed90bd
"""


def digest(path: Path) -> str:
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def verify(path: Path, expected: str) -> None:
    if path.is_symlink() or not path.is_file() or digest(path) != expected:
        raise ValueError(f"Missing, linked or altered file {path}")


def fetch(url: str, dest: Path, expected: str | None = None) -> None:
    dest.parent.mkdir(parents=True, exist_ok=True)
    with urlopen(url, timeout=180) as src, dest.open("xb") as out:
        shutil.copyfileobj(src, out)
    if expected is not None:
        verify(dest, expected)


def validate(stage: Path) -> dict[str, Path]:
    """Only allow the four pinned paths into the publisher."""
    folder = stage / PREFIX
    if folder.resolve() != stage.resolve() / PREFIX:
        raise ValueError(f"Linked staging directory {folder}")
    files = {}
    for name, (size, expected) in OUTPUT.items():
        path = folder / name
        verify(path, expected)
        if path.stat().st_size != size:
            raise ValueError(f"Unexpected size for {path}")
        files[(PREFIX / name).as_posix()] = path
    return files


def runtime(work: Path) -> Path:
    def source(name):
        fetch(f"{RAW}CrispStrobe/CrispEmbed/{EMBED}/{name}", work / name)

    with ThreadPoolExecutor(max_workers=4) as pool:
        list(pool.map(source, EMBED_FILES))
    tree = hashlib.sha256()
    for name in sorted(EMBED_FILES):
        tree.update((name + "\0").encode())
        tree.update(bytes.fromhex(digest(work / name)))
    if tree.hexdigest() != EMBED_TREE_SHA:
        raise ValueError("Unexpected CrispEmbed sources")
    lib = work / "libcrispembed-ar-morph.so"
    subprocess.run(["gcc", "-O2", "-fPIC", "-Isrc/core/third_party", "-c",
                    "src/core/shortest_double.c", "-o", "shortest_double.o"], cwd=work, check=True)
    subprocess.run(["g++", "-O1", "-std=c++17", "-fPIC", "-shared", "-pthread",
                    "-Isrc", "-Isrc/core/third_party", "src/arabic_morph.cpp",
                    "shortest_double.o", "-o", lib], cwd=work, check=True)
    return lib


def build(stage: Path, work: Path) -> None:
    """Use a fresh scratch directory. Keep source code and databases out of stage."""
    with tempfile.TemporaryDirectory(dir=work, prefix="forms-") as tmp:
        base = Path(tmp).resolve()
        pending = base / "review"
        dest = pending / PREFIX
        dest.mkdir(parents=True)
        for name, expected in SCRIPTS.items():
            fetch(f"{RAW}CrispStrobe/CrispNLP/{NLP}/{name}", base / name, expected)
        csv, text = base / "chainbank.csv", base / "chainbank.lex"
        fetch(CSV, csv, CSV_SHA)
        subprocess.run([sys.executable, "-B", base / "scripts/import-lexicon.py",
                        "chainbank", csv, text], check=True)
        verify(text, TEXT_SHA)

        # The pinned manifest covers the database and the unmodified notices.
        manifest = base / "manifest.json"
        fetch(PROOFING + manifest.name, manifest, MANIFEST_SHA)
        info = json.loads(manifest.read_text(encoding="utf-8"))
        database = base / info["db"]
        for item in info["files"]:
            name = item["path"]
            target = database if name == info["db"] else dest / f"forms-{name}.txt"
            fetch(PROOFING + name, target, item["sha256"])
        (dest / "forms-ATTRIBUTION.txt").write_bytes(ATTRIBUTION.encode("utf-8"))

        args = [runtime(base), database, text, dest / "forms.tsv"]
        subprocess.run([sys.executable, "-B", base / "scripts/export_arabic_principal.py",
                        *args], check=True)
        subprocess.run([sys.executable, "-B", base / "tests/arabic_principal.py",
                        *args, "--all"], check=True)
        files = validate(pending)
        folder = stage / PREFIX
        if folder.resolve() != stage.resolve() / PREFIX:
            raise ValueError(f"Linked staging directory {folder}")
        folder.mkdir(parents=True, exist_ok=True)
        for name, source in files.items():
            target = stage / name
            if target.exists() or target.is_symlink():
                verify(target, OUTPUT[target.name][1])
            else:
                with source.open("rb") as src, target.open("xb") as out:
                    shutil.copyfileobj(src, out)
        validate(stage)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--stage", type=Path, required=True)
    parser.add_argument("--build", action="store_true")
    args = parser.parse_args()
    if args.build:
        with tempfile.TemporaryDirectory() as work:
            build(args.stage, Path(work))
    for name, path in validate(args.stage).items():
        print(digest(path), name)
