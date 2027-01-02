"""Reconcile reviewed OpenITI editions with release metadata and report German term dates."""
from argparse import ArgumentParser
import csv
from datetime import date
import json
from pathlib import Path


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("metadata", type=Path, help="Pinned OpenITI release metadata TSV")
    parser.add_argument("review", type=Path, help="Edition-specific review decisions")
    parser.add_argument("output", type=Path)
    parser.add_argument("--as-of", type=date.fromisoformat, default=date.today())
    args = parser.parse_args()
    with args.metadata.open(encoding="utf-8-sig", newline="") as source:
        metadata = {row["version_uri"]: row for row in csv.DictReader(source, delimiter="\t")}
    result = []
    for review in json.loads(args.review.read_text(encoding="utf-8")):
        uri = review["uri"]
        entry = metadata[uri]
        edition_year = review.get("editionYear")
        death_year = review.get("editorDeathYear")
        scholarly_until = date(edition_year + 25, 12, 31) if edition_year else None
        original_until = date(death_year + 70, 12, 31) if death_year else None
        if review["decision"] == "tier-b" and not review.get("evidence"):
            raise ValueError(f"No edition evidence for {uri}")
        result.append({
            **review,
            "releasePath": entry["local_path"],
            "releaseMetadataFlags": entry["tags"],
            "uncorrectedOcr": entry["uncorrected_OCR"] == "True",
            "germanScholarlyEditionTermIfApplicableThrough": scholarly_until,
            "germanOriginalContributionTermIfApplicableThrough": original_until,
            "germanOrdinaryTermElapsed": original_until < args.as_of if original_until else None,
        })
    args.output.write_text(json.dumps({
        "asOf": args.as_of,
        "method": "Indicative German dates. The catalogue decision requires separate review of the byte-level source, editorial scope and reuse terms.",
        "editions": result,
    }, ensure_ascii=False, indent=2, default=str) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
