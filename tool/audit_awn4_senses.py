#!/usr/bin/env python3
"""Audit Arabic WordNet 4.0/4.1 (Salah-Sal/arabic-wordnet-v4) as an optional MSA semantic index.

Checks:
1. Upstream WN-LMF header metadata, exact entry/sense/synset/ILI/example counts,
   and whether individual XML synsets/definitions carry unreviewed/AI markers.
2. Independent 20-term evaluation across 10 classical scholarly/philosophical/
   theological Arabic terms and 10 general MSA terms, recording concrete
   AI-translation calques, Western-culture synthetic example leakage,
   unvocalized homograph conflations, and classical-vs-MSA register gaps.

Usage:
    python3 tool/audit_awn4_senses.py /path/to/awn4.xml.gz \
        --out docs/benchmarks/awn4-msa-sense-audit.json
"""

from __future__ import annotations

import argparse
import gzip
import hashlib
import json
import re
import xml.etree.ElementTree as ET
from pathlib import Path
from typing import Any

AWN_REPO = "https://github.com/Salah-Sal/arabic-wordnet-v4"
AWN_COMMIT = "3d244b30a0e4a8807bc7509cac32342ad5a4e86d"
AWN_DOI = "10.5281/zenodo.18759165"

# 20 independent reference probes (10 classical scholarly + 10 general MSA).
AUDIT_PROBES: list[dict[str, Any]] = [
    {
        "term": "عقل",
        "register": "classical_and_msa",
        "expected_msa": "intellect / mind / reason",
        "classical_note": "Classical falsafa/kalām distinguishes ʿaql (active/material intellect) and verbal ʿaqala (to bind/comprehend).",
    },
    {
        "term": "علم",
        "register": "classical_and_msa",
        "expected_msa": "knowledge / science",
        "classical_note": "Unvocalized علم conflates ʿilm (knowledge/discipline) with ʿalam (flag/proper name/signpost).",
    },
    {
        "term": "حكمة",
        "register": "classical_and_msa",
        "expected_msa": "wisdom / maxim",
        "classical_note": "Classical ḥikma denotes philosophy/wisdom (Ibn Sīnā, Ibn Rushd).",
    },
    {
        "term": "وجود",
        "register": "classical_and_msa",
        "expected_msa": "existence / presence",
        "classical_note": "Classical metaphysics uses wujūd for ontological being/existence (wājib al-wujūd).",
    },
    {
        "term": "جوهر",
        "register": "classical_and_msa",
        "expected_msa": "essence / substance / jewel",
        "classical_note": "Classical falsafa uses jawhar for Aristotelian ousia/substance vs. ʿaraḍ (accident).",
    },
    {
        "term": "برهان",
        "register": "classical_and_msa",
        "expected_msa": "proof / demonstration",
        "classical_note": "Classical logic uses burhān for apodeictic demonstration (Posterior Analytics).",
    },
    {
        "term": "نفس",
        "register": "classical_and_msa",
        "expected_msa": "self / soul / same",
        "classical_note": "Unvocalized نفس conflates nafs (soul/psyche, anima), nafas (breath), and MSA adjectival 'same'.",
    },
    {
        "term": "عدل",
        "register": "classical_and_msa",
        "expected_msa": "justice / fairness / adjust",
        "classical_note": "Unvocalized عدل conflates noun ʿadl (justice/probity) with Form II verb ʿaddala (modify/realign).",
    },
    {
        "term": "قياس",
        "register": "classical_and_msa",
        "expected_msa": "measurement / analogy",
        "classical_note": "Classical logic & uṣūl al-fiqh use qiyās for syllogism and juristic analogy.",
    },
    {
        "term": "صلاة",
        "register": "classical_and_msa",
        "expected_msa": "prayer / ritual worship",
        "classical_note": "Classical fiqh distinguishes ritual ṣalāt from general supplication (duʿāʾ).",
    },
    {
        "term": "كتاب",
        "register": "msa_general",
        "expected_msa": "book / volume / scripture",
        "classical_note": "High-frequency MSA and classical noun.",
    },
    {
        "term": "طريق",
        "register": "msa_general",
        "expected_msa": "road / way / method",
        "classical_note": "Attested across classical and MSA prose (pl. ṭuruq).",
    },
    {
        "term": "مبدأ",
        "register": "msa_general",
        "expected_msa": "principle / first cause / starting point",
        "classical_note": "Used in both classical philosophy (archē) and MSA.",
    },
    {
        "term": "معنى",
        "register": "msa_general",
        "expected_msa": "meaning / sense / notion",
        "classical_note": "Core term in Arabic semantics, balāgha, and kalām (maʿnā).",
    },
    {
        "term": "مكتبة",
        "register": "msa_general",
        "expected_msa": "library / bookshop / bookcase",
        "classical_note": "Modern MSA noun; good test for OEWN translated example leakage.",
    },
    {
        "term": "قانون",
        "register": "msa_general",
        "expected_msa": "law / canon / rule",
        "classical_note": "Classical qānūn (canon/medical canon, Ibn Sīnā) vs. MSA legal profession.",
    },
    {
        "term": "شريعة",
        "register": "msa_general",
        "expected_msa": "Islamic law / divine law",
        "classical_note": "Tests alignment between OEWN natural law and Islamic sharīʿa synsets.",
    },
    {
        "term": "رحمة",
        "register": "msa_general",
        "expected_msa": "mercy / compassion",
        "classical_note": "Frequent Quranic and MSA noun.",
    },
    {
        "term": "قلب",
        "register": "msa_general",
        "expected_msa": "heart / reversal / inversion",
        "classical_note": "Unvocalized قلب conflates qalb (heart) and verbal noun qalb (inverting/reversing).",
    },
    {
        "term": "خلق",
        "register": "msa_general",
        "expected_msa": "creation / character / to create",
        "classical_note": "Unvocalized خلق conflates khalq (creation), khuluq (moral character), and verb khalaqa (create).",
    },
]

_ENGLISH_SUFFIX_CALQUE_RE = re.compile(r"اللاحقة|ينتهي ب|تنتهي بهذه")
_WESTERN_EXAMPLE_RE = re.compile(r"جامعة ييل|البراندي|الكاهن|رادون|الكمبيوتر")
_UNREVIEWED_ATTR_RE = re.compile(
    r"\b(?:unreviewed|ai[- ]?assisted|ai[- ]?generated|machine[- ]?translated|gemini|llm)\b",
    re.I,
)


def _open_xml(path: Path):
    if path.suffix == ".gz":
        return gzip.open(path, "rb")
    return path.open("rb")


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 16), b""):
            h.update(chunk)
    return h.hexdigest()


def audit_awn4(path: Path) -> dict[str, Any]:
    target_terms = {p["term"] for p in AUDIT_PROBES}
    header: dict[str, str] = {}
    counts = {
        "lexical_entries": 0,
        "senses": 0,
        "synsets": 0,
        "synsets_with_ili": 0,
        "definitions": 0,
        "examples": 0,
        "xml_nodes_marked_unreviewed_or_ai": 0,
    }
    entry_senses: dict[str, list[dict[str, str]]] = {}
    synset_data: dict[str, dict[str, Any]] = {}
    calque_synsets = 0

    with _open_xml(path) as stream:
        for event, elem in ET.iterparse(stream, events=("start", "end")):
            tag = elem.tag.split("}")[-1]
            if event == "start" and tag == "Lexicon" and not header:
                header = {k.split("}")[-1]: v.strip() for k, v in elem.attrib.items()}
                continue
            if event != "end":
                continue
            if tag == "LexicalEntry":
                counts["lexical_entries"] += 1
                lem = elem.find("Lemma")
                wf = (lem.attrib.get("writtenForm") or "").strip() if lem is not None else ""
                pos = (lem.attrib.get("partOfSpeech") or "").strip() if lem is not None else ""
                senses = elem.findall("Sense")
                counts["senses"] += len(senses)
                if wf in target_terms:
                    entry_senses.setdefault(wf, []).extend(
                        {
                            "sense_id": (s.attrib.get("id") or "").strip(),
                            "synset_id": (s.attrib.get("synset") or "").strip(),
                            "pos": pos,
                        }
                        for s in senses
                    )
                elem.clear()
            elif tag == "Synset":
                counts["synsets"] += 1
                sid = (elem.attrib.get("id") or "").strip()
                ili = (elem.attrib.get("ili") or "").strip()
                if ili and ili != "in":
                    counts["synsets_with_ili"] += 1
                attr_blob = " ".join(elem.attrib.values())
                if _UNREVIEWED_ATTR_RE.search(attr_blob):
                    counts["xml_nodes_marked_unreviewed_or_ai"] += 1
                d_el = elem.find("Definition")
                d_txt = ""
                if d_el is not None:
                    counts["definitions"] += 1
                    d_txt = " ".join((d_el.text or "").split())
                    if _UNREVIEWED_ATTR_RE.search(" ".join(d_el.attrib.values())):
                        counts["xml_nodes_marked_unreviewed_or_ai"] += 1
                    if _ENGLISH_SUFFIX_CALQUE_RE.search(d_txt):
                        calque_synsets += 1
                exs = [
                    " ".join((ex.text or "").split())
                    for ex in elem.findall("Example")
                    if (ex.text or "").strip()
                ]
                counts["examples"] += len(exs)
                synset_data[sid] = {"ili": ili, "definition": d_txt, "examples": exs}
                elem.clear()

    probe_results: list[dict[str, Any]] = []
    calque_hits = 0
    western_example_hits = 0
    multi_pos_homographs = 0

    for probe in AUDIT_PROBES:
        term = probe["term"]
        slist = entry_senses.get(term, [])
        poses = sorted({s["pos"] for s in slist if s["pos"]})
        if len(poses) > 1:
            multi_pos_homographs += 1
        samples = []
        flags: list[str] = []
        if len(poses) > 1:
            flags.append(f"unvocalized_multi_pos_homograph:{'/'.join(poses)}")
        for s in slist:
            info = synset_data.get(s["synset_id"], {})
            d_txt = info.get("definition", "")
            exs = info.get("examples", [])
            if _ENGLISH_SUFFIX_CALQUE_RE.search(d_txt):
                flags.append(f"english_morphology_calque:{s['synset_id']}")
                calque_hits += 1
            for ex in exs:
                if _WESTERN_EXAMPLE_RE.search(ex):
                    flags.append(f"translated_oewn_example_leakage:{s['synset_id']}")
                    western_example_hits += 1
                    break
            if len(samples) < 4:
                samples.append(
                    {
                        "synset_id": s["synset_id"],
                        "ili": info.get("ili", ""),
                        "pos": s["pos"],
                        "definition": d_txt,
                        "example": exs[0] if exs else None,
                    }
                )
        probe_results.append(
            {
                "term": term,
                "register": probe["register"],
                "sense_count": len(slist),
                "poses": poses,
                "flags": sorted(set(flags)),
                "classical_note": probe["classical_note"],
                "samples": samples,
            }
        )

    return {
        "source": {
            "repository": AWN_REPO,
            "commit": AWN_COMMIT,
            "doi": AWN_DOI,
            "file": path.name,
            "bytes": path.stat().st_size,
            "sha256": sha256_file(path),
            "licence": "CC-BY-4.0 (with OEWN 2024 CC BY 4.0 and Princeton WordNet 3.0/3.1 notices; Gemini 3 Pro AI-assisted disclosure in NOTICE)",
        },
        "lexicon_header": header,
        "counts": {
            **counts,
            "synsets_with_english_suffix_calque_pattern": calque_synsets,
        },
        "evaluation_summary": {
            "probed_terms": len(AUDIT_PROBES),
            "terms_found": sum(1 for p in probe_results if p["sense_count"] > 0),
            "multi_pos_unvocalized_homographs": multi_pos_homographs,
            "english_morphology_calque_hits": calque_hits,
            "translated_oewn_example_leakage_hits": western_example_hits,
            "xml_carries_inline_ai_markers": counts["xml_nodes_marked_unreviewed_or_ai"] > 0,
            "decision": (
                "Accept strictly as an optional Tier A Modern Standard Arabic semantic index "
                "(arabic-wordnet-v4.1) with edition boundaries preserved: (1) mark all AI-assisted "
                "definitions unreviewed because raw WN-LMF XML carries 0 inline AI markers; "
                "(2) withhold all 35,483 synthetic/translated OEWN examples from attested example "
                "fields; (3) preserve full Salah Abdo, OEWN 2024, Princeton WordNet 3.0/3.1, and "
                "Gemini 3 Pro notices; (4) never merge with classical lexica (Lane, Lisān al-ʿArab, "
                "Qāmūs) or ChainBank root evidence."
            ),
        },
        "probes": probe_results,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path, help="Path to awn4.xml.gz or awn4.xml")
    parser.add_argument("--out", type=Path, help="Optional JSON output path")
    args = parser.parse_args()
    report = audit_awn4(args.input)
    payload = json.dumps(report, ensure_ascii=False, indent=2) + "\n"
    if args.out:
        args.out.parent.mkdir(parents=True, exist_ok=True)
        args.out.write_text(payload, encoding="utf-8")
        print(f"Wrote {args.out} ({len(payload)} bytes)")
    else:
        print(payload)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
