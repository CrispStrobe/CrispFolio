#!/usr/bin/env python3
"""Build and publish independently licensed, immutable CRLEX2 lexical assets.

No secret is needed for --build. --publish uploads only the reviewed paths, uses
the existing HF_TOKEN, requires an HF parent commit, then verifies every file at
the returned immutable dataset revision. Never publish unreviewed new inputs.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
from urllib.request import urlopen

REPO = "cstr/crispfolio-sources"
PREFIX = "lexical/v2"
NLP = "955a354d6aa98bcf1a2664a34c0ed5fd4eb001f4"
NLP_RAW = f"https://raw.githubusercontent.com/CrispStrobe/CrispNLP/{NLP}/"
CHAIN = "d41ab8a7bbb7b9573c3000c7aee7ecc177c6a5a5"
AWN = "3d244b30a0e4a8807bc7509cac32342ad5a4e86d"
CHAIN_RAW = f"https://raw.githubusercontent.com/CAMeL-Lab/ArabicChainBank/{CHAIN}/"
AWN_RAW = f"https://raw.githubusercontent.com/Salah-Sal/arabic-wordnet-v4/{AWN}/"
SOURCES = {
    "arabic-chainbank-v1.3": {
        "revision": CHAIN, "url": CHAIN_RAW + "chainbank/chainbank_v1.3.csv",
        "input_sha256": "bcf3a4f15f7ea5edba24ade243196ecd04dd3b80afaadaaf80464571e6e38e7c",
        "text_sha256": "638f95c8f343deb93886cf5af496369a19c438c617e612530c46d0e8a93b99b3",
        "pack_sha256": "081ac156a6a75f924384b8ab18acfe0ab773bb4cfcd5b331fe3e0904071a7018",
        "pack_bytes": 11431578, "input": "chainbank.csv",
        "licence": "CC-BY-4.0", "licence_url": CHAIN_RAW + "README.md",
        "credit": "Reham Marzouk, Sondos Krouna and Nizar Habash; derived from Camel Morph MSA v1.0, NYU Abu Dhabi.",
        "limitations": "Modern Standard Arabic; unreviewed glosses; lexical derivation is not an inflection paradigm.",
    },
    "arabic-wordnet-v4.1": {
        "revision": AWN, "url": AWN_RAW + "output/awn4.xml.gz",
        "input_sha256": "bd24bee99026ecc773cf51f3dc58979d8424092a49dc80f90b938fb44d32a085",
        "text_sha256": "57c9c63ea717ffa04270fa8289d673e7452bb5eb0731442132a34f3db23f8c2c",
        "pack_sha256": "aa980ebb005636c19c03fc5d4a814744e925ee1c90383381acc688f8ad8e11f1",
        "pack_bytes": 85847961, "input": "awn4.xml.gz",
        "licence": "CC-BY-4.0", "licence_url": AWN_RAW + "LICENSE",
        "credit": "Salah Abdo (2026), Arabic WordNet 4.1; Open English WordNet Team (2024); Princeton WordNet 3.0 and 3.1 (Copyright 2006 and 2011 Princeton University, all rights reserved).",
        "limitations": "AI-assisted, unreviewed modern definitions and relations; no attested example sentences. Complete companion notices required.",
    },
}
AWN_NOTICES = ("LICENSE", "NOTICE", "OEWN-LICENSE.md", "OEWN-WNDB-License.txt",
               "Princeton-WordNet-License.txt", "README.md")
NOTICE_HASHES = {
    "upstream-README.md": "d13a042f25ace9c92370ac54c02c10c94f3d613d6a75e6102caa1e4c5300c76d",
    "notices/LICENSE": "fe1695068028d7c608422e5193b4946216fc74892b20e8f79ed85353225199fc",
    "notices/NOTICE": "4bc7afa9ff87b30383336a1d8963bd845f0be7588c04f37cb1e7d2020cf87fb8",
    "notices/OEWN-LICENSE.md": "5d02a553699c4841d8b33cc5a1313cff1f96264e36e9dc98be829dfc94a6cc73",
    "notices/OEWN-WNDB-License.txt": "df30ec18fbabcdaf031b79ea026d3e6b959010cffe6dd7be9ac137822175b904",
    "notices/Princeton-WordNet-License.txt": "3cafea2fc6288483d7de5501d00f4e7d6aea5077dafeecdd1bb2fa492ab7f774",
    "notices/README.md": "47e6592755cddb76f23525ce55f30bbbd3505f2e3ea8f600f71406d349576afc",
}
NLP_FILES = ("include/crispnlp/lexicon.h", "src/lexicon.cpp", "src/compact_lexicon.cpp",
             "src/lexicon_main.cpp", "scripts/import-lexicon.py", "scripts/import-arabic-wordnet.py",
             "tests/lexicon_compact_real.cpp") + tuple(
                 "data/lexicon-notices/arabic-wordnet-v4.1/" + n for n in AWN_NOTICES)


def sha(path: Path) -> str:
    with path.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()


def require_sha(path: Path, expected: str) -> None:
    if sha(path) != expected:
        raise ValueError(f"Digest mismatch: {path}")


def fetch(url: str, dest: Path) -> None:
    dest.parent.mkdir(parents=True, exist_ok=True)
    with urlopen(url, timeout=120) as src, dest.open("wb") as out:
        shutil.copyfileobj(src, out)


def run(*args, **kw):
    return subprocess.run([str(x) for x in args], check=True, **kw)


def build(stage: Path, work: Path) -> None:
    nlp = work / "nlp"
    for path in NLP_FILES:
        fetch(NLP_RAW + path, nlp / path)
    cli = work / "lexicon"
    run("g++", "-std=c++17", "-O2", "-pthread", "-I" + str(nlp / "include"),
        *(nlp / p for p in ("src/lexicon.cpp", "src/compact_lexicon.cpp", "src/lexicon_main.cpp")),
        "-o", cli)
    parity = work / "lexicon-parity"
    run("g++", "-std=c++17", "-O2", "-pthread", "-I" + str(nlp / "include"),
        *(nlp / p for p in ("src/lexicon.cpp", "src/compact_lexicon.cpp", "tests/lexicon_compact_real.cpp")),
        "-o", parity)
    for source, spec in SOURCES.items():
        dest = stage / PREFIX / source
        dest.mkdir(parents=True, exist_ok=False)
        original = work / spec["input"]
        fetch(spec["url"], original)
        require_sha(original, spec["input_sha256"])
        text = work / (source + ".lex")
        if source.startswith("arabic-chainbank"):
            run("python3", nlp / "scripts/import-lexicon.py", "chainbank", original, text)
            fetch(CHAIN_RAW + "README.md", dest / "upstream-README.md")
        else:
            run("python3", nlp / "scripts/import-arabic-wordnet.py", original, text)
            shutil.copytree(Path(str(text) + ".notices"), dest / "notices")
        require_sha(text, spec["text_sha256"])
        pack = dest / "dictionary.clx"
        run(cli, "--compact", text, pack)
        require_sha(pack, spec["pack_sha256"])
        if pack.stat().st_size != spec["pack_bytes"]:
            raise ValueError("Unexpected output size")
        run(parity, text, pack)
        (dest / "ATTRIBUTION.txt").write_text(
            spec["credit"] + "\nLicense: CC BY 4.0 International https://creativecommons.org/licenses/by/4.0/\n"
            + "Source: " + spec["url"] + "\nConverted to CRLEX2, including indexed spelling normalization.\n"
            + "Limitations: " + spec["limitations"] + "\n", encoding="utf-8")
        files = {str(p.relative_to(dest)): {"sha256": sha(p), "bytes": p.stat().st_size}
                 for p in sorted(dest.rglob("*")) if p.is_file()}
        manifest = {"schema": "crispfolio-lexical/v2", "id": source, "tier": "A", "language": "ar",
                    "builder_revision": NLP, **spec, "files": files}
        (dest / "manifest.json").write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(source, spec["pack_bytes"], spec["pack_sha256"], flush=True)


def validate(stage: Path) -> dict[str, Path]:
    files = {}
    for source, spec in SOURCES.items():
        dest = stage / PREFIX / source
        manifest_path = dest / "manifest.json"
        m = json.loads(manifest_path.read_text(encoding="utf-8"))
        if (any(m.get(k) != v for k, v in spec.items()) or m.get("id") != source
                or m.get("schema") != "crispfolio-lexical/v2" or m.get("tier") != "A"
                or m.get("language") != "ar" or m.get("builder_revision") != NLP):
            raise ValueError("Manifest differs from reviewed source")
        expected = {"dictionary.clx", "ATTRIBUTION.txt"} | (
            {"upstream-README.md"} if source.startswith("arabic-chainbank") else
            {"notices/" + n for n in AWN_NOTICES})
        if set(m["files"]) != expected:
            raise ValueError("Missing or unexpected companion files")
        for name, info in m["files"].items():
            p = dest / name
            if p.is_symlink() or p.stat().st_size != info["bytes"]:
                raise ValueError("Unexpected file")
            require_sha(p, info["sha256"])
            if name in NOTICE_HASHES:
                require_sha(p, NOTICE_HASHES[name])
            files[str(p.relative_to(stage))] = p
        require_sha(dest / "dictionary.clx", spec["pack_sha256"])
        if dest.joinpath("dictionary.clx").stat().st_size != spec["pack_bytes"]:
            raise ValueError("Unexpected pack size")
        files[str(manifest_path.relative_to(stage))] = manifest_path
    return files


def publish(stage: Path) -> str:
    from huggingface_hub import CommitOperationAdd, HfApi, hf_hub_download
    from huggingface_hub.errors import HfHubHTTPError
    files = validate(stage)
    token = os.environ.get("HF_TOKEN")
    if not token:
        raise ValueError("Missing HF_TOKEN")
    api = HfApi(token=token)
    def remote_sha(name, rev):
        return sha(Path(hf_hub_download(REPO, name, repo_type="dataset", revision=rev, token=token)))

    # Other corpus publishers share this dataset. Retry a lost parent lease
    # only after inspecting the new revision and checking every relevant path.
    for attempt in range(3):
        parent = api.repo_info(REPO, repo_type="dataset").sha
        operations = []
        for name, path in files.items():
            if api.file_exists(REPO, name, repo_type="dataset", revision=parent):
                if remote_sha(name, parent) != sha(path):
                    raise ValueError(f"Immutable asset already exists with different bytes: {name}")
            else:
                operations.append(CommitOperationAdd(path_in_repo=name, path_or_fileobj=path))
        revision = parent
        if not operations:
            break
        try:
            revision = api.create_commit(REPO, repo_type="dataset", parent_commit=parent,
                                         operations=operations, commit_message="Publish verified CRLEX2 Arabic lexical packs").oid
            break
        except HfHubHTTPError as exc:
            if attempt == 2 or exc.response is None or exc.response.status_code not in (409, 412):
                raise
            print("Dataset changed concurrently; rechecking immutable asset paths", flush=True)
    for name, path in files.items():
        if remote_sha(name, revision) != sha(path):
            raise ValueError(f"Remote verification failed: {name}")
    print(f"Verified {len(files)} files at https://huggingface.co/datasets/{REPO}/tree/{revision}")
    return revision


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--stage", type=Path, required=True)
    parser.add_argument("--build", action="store_true")
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args()
    if args.build:
        with tempfile.TemporaryDirectory() as work:
            build(args.stage.resolve(), Path(work))
    validate(args.stage)
    if args.publish:
        publish(args.stage)


if __name__ == "__main__":
    main()
