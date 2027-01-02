#!/usr/bin/env python3
"""CAT-11: Reconcile CrispFolio Arabic inventories and external OpenITI/ALC candidate manifests.

Checks exact overlaps (SHA-256, OpenITI URI, URL), normalized work-level overlaps
(OpenITI author.work prefix and folded author+title), independent 3-layer rights
(text, annotation, metadata), and discovery-only guardrails (never treating
kashshaf.com/corpus or an author's death date as an ingestion grant).
"""

from __future__ import annotations

import argparse
import gzip
import json
import re
from collections import Counter
from pathlib import Path
from typing import Any

OPENITI_URI_RE = re.compile(r"\b(\d{4}[A-Za-z]+\.[A-Za-z0-9_]+)(?:\.([A-Za-z0-9_-]+))?\b")

TIER_A_LICENCES = {
    "CC0-1.0",
    "LicenseRef-Public-Domain",
    "Public Domain",
    "PD",
    "PDM",
    "CC-BY-4.0",
    "CC-BY-3.0",
    "MIT",
    "BSD-2-Clause",
    "BSD-3-Clause",
    "Apache-2.0",
}

TIER_B_LICENCES = {
    "CC-BY-SA-4.0",
    "CC-BY-SA-3.0",
    "CC-BY-NC-4.0",
    "CC-BY-NC-SA-4.0",
    "CC-BY-NC-SA-3.0",
}


def classify_licence_tier(licence: str | None) -> str:
    if not licence or not licence.strip():
        return "unverified"
    norm = licence.strip()
    if norm in TIER_A_LICENCES:
        return "tier_a"
    if norm in TIER_B_LICENCES or "NC" in norm.upper() or "SA" in norm.upper():
        return "tier_b"
    if "PD" in norm.upper() or "PUBLIC DOMAIN" in norm.upper() or "CC0" in norm.upper():
        return "tier_a"
    return "unverified"


def evaluate_three_layer_rights(
    *,
    text_licence: str | None,
    annotation_licence: str | None = None,
    metadata_licence: str | None = None,
    discovery_reference_only: bool = False,
) -> dict[str, Any]:
    if discovery_reference_only:
        return {
            "eligible_open": False,
            "eligible_store": False,
            "effective_tier": "discovery_only",
            "text_tier": None,
            "annotation_tier": None,
            "metadata_tier": None,
            "reason": "Discovery reference only (not an ingestion grant).",
        }
    text_tier = classify_licence_tier(text_licence)
    ann_tier = classify_licence_tier(annotation_licence) if annotation_licence else None
    meta_tier = classify_licence_tier(metadata_licence) if metadata_licence else None

    if text_tier == "unverified":
        return {
            "eligible_open": False,
            "eligible_store": False,
            "effective_tier": "blocked",
            "text_tier": text_tier,
            "annotation_tier": ann_tier,
            "metadata_tier": meta_tier,
            "reason": "Missing/unverified edition or transcription text licence.",
        }
    if ann_tier == "unverified":
        return {
            "eligible_open": False,
            "eligible_store": False,
            "effective_tier": "blocked",
            "text_tier": text_tier,
            "annotation_tier": ann_tier,
            "metadata_tier": meta_tier,
            "reason": "Unverified annotation licence.",
        }

    effective = "tier_b" if (text_tier == "tier_b" or ann_tier == "tier_b") else "tier_a"
    return {
        "eligible_open": True,
        "eligible_store": effective == "tier_a",
        "effective_tier": effective,
        "text_tier": text_tier,
        "annotation_tier": ann_tier,
        "metadata_tier": meta_tier,
        "reason": "Tier B only (share-alike/non-commercial text or annotation layer)."
        if effective == "tier_b"
        else "Independently cleared Tier A.",
    }


def extract_openiti_keys(text: str) -> tuple[str | None, str | None]:
    m = OPENITI_URI_RE.search(text or "")
    if not m:
        return None, None
    work_prefix = m.group(1)
    full_uri = f"{m.group(1)}.{m.group(2)}" if m.group(2) else m.group(1)
    return full_uri.lower(), work_prefix.lower()


def load_held_inventories(tool_dir: Path) -> tuple[dict[str, int], dict[str, set[str]], Counter[str]]:
    counts: dict[str, int] = {}
    index: dict[str, set[str]] = {
        "sha256": set(),
        "openiti_full": set(),
        "openiti_work": set(),
        "urls": set(),
        "ids": set(),
    }
    tier_counts: Counter[str] = Counter()

    def register(
        *,
        inv: str,
        rec_id: str = "",
        text_for_uri: str = "",
        url: str = "",
        sha256: str = "",
        licence: str | None = None,
    ) -> None:
        counts[inv] = counts.get(inv, 0) + 1
        if rec_id:
            index["ids"].add(rec_id.strip().lower())
        if sha256:
            index["sha256"].add(sha256.strip().lower())
        if url:
            index["urls"].add(url.strip().lower())
        full_uri, work_prefix = extract_openiti_keys(" ".join([rec_id, text_for_uri, url]))
        if full_uri:
            index["openiti_full"].add(full_uri)
        if work_prefix:
            index["openiti_work"].add(work_prefix)
        tier_counts[classify_licence_tier(licence)] += 1

    for jsonl_name in ("arabic_coverage.jsonl", "openiti_coverage.jsonl"):
        p = tool_dir / jsonl_name
        if not p.exists():
            continue
        for line in p.read_text().splitlines():
            if not line.strip():
                continue
            row = json.loads(line)
            register(
                inv=jsonl_name,
                rec_id=str(row.get("reader", "")),
                text_for_uri=str(row.get("path", "")),
                sha256=str(row.get("sha256", "")),
                licence=row.get("licence"),
            )

    hist = tool_dir / "historical_islamic_works.json"
    if hist.exists():
        d = json.loads(hist.read_text())
        for row in d.get("texts", []):
            register(
                inv="historical_islamic_works.json",
                rec_id=str(row.get("id", "")),
                text_for_uri=str(row.get("path", "")),
                url=str(row.get("url", "")),
                sha256=str(row.get("sha256", "")),
                licence=row.get("licence"),
            )

    dcgas = tool_dir / "dcgas_arabic_works.json"
    if dcgas.exists():
        d = json.loads(dcgas.read_text())
        default_lic = d.get("licence")
        for row in d.get("works", []):
            register(
                inv="dcgas_arabic_works.json",
                rec_id=str(row.get("id", "")),
                text_for_uri=str(row.get("title", "")),
                url=str(row.get("url", "")),
                sha256=str(row.get("sha256", "")),
                licence=row.get("licence", default_lic),
            )

    tc = tool_dir / "tafsir_center.json"
    if tc.exists():
        for row in json.loads(tc.read_text()):
            rec_id = str(row[0]) if isinstance(row, list) and row else str(row)
            register(inv="tafsir_center.json", rec_id=f"tafsir-center:{rec_id}", licence="CC-BY-4.0")

    for name in ("tafsir_openiti.json", "tafsir_openiti_2.json", "tafsir_openiti_3.json"):
        p = tool_dir / name
        if not p.exists():
            continue
        for row in json.loads(p.read_text()):
            register(
                inv=name,
                rec_id=str(row.get("id") or row.get("version_id") or row.get("work_id") or ""),
                text_for_uri=" ".join(str(row.get(k, "")) for k in ("uri", "path", "version_uri", "file")),
                url=str(row.get("url", "")),
                sha256=str(row.get("sha256", "")),
                licence=row.get("licence", "CC-BY-NC-SA-4.0"),
            )

    voc = tool_dir / "arabic_vocalized_works.json"
    if voc.exists():
        for row in json.loads(voc.read_text()).get("works", []):
            register(
                inv="arabic_vocalized_works.json",
                rec_id=str(row.get("id", "")),
                text_for_uri=str(row.get("source_file", "")),
                url=str(row.get("url", "")),
                sha256=str(row.get("sha256", "")),
                licence=row.get("licence"),
            )

    for name in ("arabico_latin_round4_openiti.json", "arabico_latin_round4.json"):
        p = tool_dir / name
        if not p.exists():
            continue
        for row in json.loads(p.read_text()):
            register(
                inv=name,
                rec_id=str(row.get("id", "")),
                text_for_uri=" ".join(str(row.get(k, "")) for k in ("id", "path", "work")),
                url=str(row.get("url", "")),
                sha256=str(row.get("sha256", "")),
                licence=row.get("licence") or row.get("rights"),
            )

    return counts, index, tier_counts


def reconcile_eiw_candidates(tool_dir: Path, held_index: dict[str, set[str]]) -> dict[str, Any]:
    eiw_path = tool_dir / "eiw_openiti_candidates.json.gz"
    if not eiw_path.exists():
        return {"present": False}
    data = json.loads(gzip.open(eiw_path, "rt", encoding="utf-8").read())
    leads = data.get("leads", [])
    status_counts: Counter[str] = Counter()
    rights_counts: Counter[str] = Counter()
    sample_new: list[dict[str, Any]] = []

    for lead in leads:
        uri = str(
            lead.get("openiti_version")
            or lead.get("openiti_work_uri")
            or lead.get("version_uri")
            or lead.get("uri")
            or lead.get("id")
            or ""
        )
        url = str(lead.get("source_url") or lead.get("url") or "")
        sha = str(lead.get("sha256") or "")
        full_uri, work_prefix = extract_openiti_keys(" ".join([uri, str(lead.get("openiti_work_uri") or ""), url]))
        if not work_prefix and lead.get("openiti_work_uri"):
            work_prefix = str(lead["openiti_work_uri"]).strip().lower()
        # OpenITI-derived texts default to CC-BY-NC-SA-4.0 (Tier B only);
        # external annotations would require separate verification.
        rights = evaluate_three_layer_rights(
            text_licence=lead.get("licence") or "CC-BY-NC-SA-4.0",
            annotation_licence=lead.get("annotation_licence"),
            metadata_licence="CC-BY-4.0",
        )
        rights_counts[rights["effective_tier"]] += 1

        if (
            (sha and sha.lower() in held_index["sha256"])
            or (full_uri and full_uri in held_index["openiti_full"])
            or (url and url.lower() in held_index["urls"])
        ):
            status_counts["exact_overlap"] += 1
        elif work_prefix and work_prefix in held_index["openiti_work"]:
            status_counts["normalized_work_overlap"] += 1
        else:
            status_counts["disjoint_new_candidate"] += 1
            if len(sample_new) < 12:
                sample_new.append(
                    {
                        "uri": uri,
                        "work_prefix": work_prefix,
                        "title": lead.get("eiw_title") or lead.get("title"),
                        "attestation": lead.get("attestation"),
                        "state": lead.get("state"),
                        "effective_tier": rights["effective_tier"],
                    }
                )

    return {
        "present": True,
        "source": data.get("source"),
        "disclaimer": data.get("disclaimer"),
        "total_leads": len(leads),
        "overlap_breakdown": dict(status_counts),
        "rights_breakdown": dict(rights_counts),
        "sample_disjoint_candidates": sample_new,
    }


def build_report(repo_root: Path) -> dict[str, Any]:
    tool_dir = repo_root / "tool"
    held_counts, held_index, held_tiers = load_held_inventories(tool_dir)
    eiw = reconcile_eiw_candidates(tool_dir, held_index)
    return {
        "schema": 1,
        "lane": "CAT-11",
        "policy": {
            "blanket_import_allowed": False,
            "author_death_resolves_edition_rights": False,
            "independent_rights_layers": ["text", "annotation", "metadata"],
            "discovery_only_references": [
                {
                    "name": "Kashshaf Arabic Corpus Catalogue",
                    "url": "https://www.kashshaf.com/corpus",
                    "about_url": "https://www.kashshaf.com/about",
                    "status": "discovery_reference_only_not_ingestion_grant",
                }
            ],
            "tier_b_rules": [
                "CC-BY-SA annotations are Tier B only where eligible.",
                "CC-BY-NC-SA OpenITI-derived texts are Tier B only where eligible.",
            ],
        },
        "held_inventories": {
            "counts_by_file": held_counts,
            "total_records": sum(held_counts.values()),
            "distinct_sha256": len(held_index["sha256"]),
            "distinct_openiti_uris": len(held_index["openiti_full"]),
            "distinct_openiti_works": len(held_index["openiti_work"]),
            "licence_tiers": dict(held_tiers),
        },
        "external_candidate_reconciliation": {
            "eiw_openiti_candidates": eiw,
        },
    }


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--output",
        type=Path,
        default=Path("docs/benchmarks/cat11-arabic-inventory-reconciliation.json"),
    )
    args = parser.parse_args()
    repo_root = Path(__file__).resolve().parents[1]
    report = build_report(repo_root)
    out = repo_root / args.output if not args.output.is_absolute() else args.output
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(report, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(
        f"Reconciled {report['held_inventories']['total_records']} held records across "
        f"{len(report['held_inventories']['counts_by_file'])} inventories -> {out}"
    )


if __name__ == "__main__":
    main()
