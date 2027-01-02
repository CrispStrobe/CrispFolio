#!/usr/bin/env python3
"""Rights-guarded IIIF manuscript fetcher & HTR transcription scaffold (EC-04).

Reads tool/eckhart_cusa_manuscripts.json, resolves IIIF Presentation v2/v3
manifests, extracts canvas image URLs by index or folio label, supports local
study/HTR folio downloads, and strictly enforces image-redistribution rights:

- `tier_a_open_images` (Public Domain Mark 1.0 / CC0-1.0, e.g. Erfurt Amploniana,
  Basel UB e-codices): local fetch + open image redistribution permitted.
- `tier_b_nc_images` (e.g. Bodleian CC-BY-NC-4.0, BnF Gallica NC, Swiss
  monastic e-codices CC-BY-NC-4.0): local fetch for study/HTR allowed;
  redistribution into public HuggingFace packs is REFUSED.
- `study_only_no_image_redistribution` (e.g. BAV DigiVatLib Vat. lat. 1086,
  3899, 1244, 1245): local study/HTR fetch allowed; redistribution of images is
  REFUSED. Independent diplomatic/HTR transcriptions of 14th/15th-c. PD texts
  remain legally clean for Tier A (CC0-1.0 / CC-BY-4.0) publication.
"""
from __future__ import annotations

import argparse
import json
import re
import time
from pathlib import Path
from typing import Any
from urllib.request import Request, urlopen

REGISTRY_PATH = Path(__file__).with_name("eckhart_cusa_manuscripts.json")
UA = {
    "User-Agent": "CrispFolio/1.0 (https://github.com/CrispStrobe/CrispFolio; scholarly IIIF client)",
    "Accept": "application/ld+json, application/json;q=0.9, */*;q=0.5",
}


class RightsViolationError(PermissionError):
    """Raised when an operation attempts to redistribute restricted manuscript images."""


def load_registry(path: Path = REGISTRY_PATH) -> dict[str, Any]:
    return json.loads(path.read_text(encoding="utf-8"))


def find_manuscript(registry: dict[str, Any], ms_id: str) -> dict[str, Any]:
    for item in registry.get("manuscripts", []):
        if item["id"] == ms_id:
            return item
    raise KeyError(f"Unknown manuscript id: {ms_id!r}")


def enforce_image_publish_policy(registry: dict[str, Any], ms: dict[str, Any]) -> None:
    tier = ms["image_rights_tier"]
    policy = registry["policy"].get(tier)
    if not policy or not policy.get("hf_image_publish_allowed", False):
        raise RightsViolationError(
            f"Refusing image redistribution for {ms['id']} ({ms['shelfmark']}): "
            f"image_rights_tier={tier!r} ({ms['image_licence']}). "
            "Use --prepare-transcription-stub to publish an independent CC0-1.0/CC-BY-4.0 "
            "transcription of the 14th/15th-century public-domain text without bundling images."
        )


def _extract_label(label_obj: Any) -> str:
    if label_obj is None:
        return ""
    if isinstance(label_obj, str):
        return label_obj.strip()
    if isinstance(label_obj, list):
        for item in label_obj:
            s = _extract_label(item)
            if s:
                return s
        return ""
    if isinstance(label_obj, dict):
        if "@value" in label_obj:
            return str(label_obj["@value"]).strip()
        for vals in label_obj.values():
            s = _extract_label(vals)
            if s:
                return s
    return ""


def parse_iiif_canvases(manifest: dict[str, Any]) -> list[dict[str, Any]]:
    """Extract ordered canvases with image service/direct URLs from IIIF v2 or v3 manifests."""
    canvases_out: list[dict[str, Any]] = []

    # IIIF Presentation v2
    sequences = manifest.get("sequences")
    if isinstance(sequences, list) and sequences:
        canvases = sequences[0].get("canvases", [])
        for idx, c in enumerate(canvases, start=1):
            label = _extract_label(c.get("label")) or f"canvas-{idx}"
            image_url = None
            service_id = None
            for img in c.get("images", []):
                res = img.get("resource", {})
                if isinstance(res, dict):
                    image_url = res.get("@id") or res.get("id")
                    svc = res.get("service")
                    if isinstance(svc, list) and svc:
                        svc = svc[0]
                    if isinstance(svc, dict):
                        service_id = svc.get("@id") or svc.get("id")
                    if image_url or service_id:
                        break
            canvases_out.append(
                {
                    "index": idx,
                    "label": label,
                    "canvas_id": c.get("@id") or c.get("id"),
                    "service_id": service_id,
                    "image_url": image_url or (f"{service_id.rstrip('/')}/full/full/0/default.jpg" if service_id else None),
                }
            )
        return canvases_out

    # IIIF Presentation v3
    items = manifest.get("items")
    if isinstance(items, list):
        for idx, c in enumerate(items, start=1):
            label = _extract_label(c.get("label")) or f"canvas-{idx}"
            image_url = None
            service_id = None
            for ap in c.get("items", []):
                for anno in ap.get("items", []):
                    body = anno.get("body", {})
                    if isinstance(body, list) and body:
                        body = body[0]
                    if isinstance(body, dict):
                        image_url = body.get("id") or body.get("@id")
                        svc = body.get("service")
                        if isinstance(svc, list) and svc:
                            svc = svc[0]
                        if isinstance(svc, dict):
                            service_id = svc.get("id") or svc.get("@id")
                        if image_url or service_id:
                            break
                if image_url or service_id:
                    break
            canvases_out.append(
                {
                    "index": idx,
                    "label": label,
                    "canvas_id": c.get("id") or c.get("@id"),
                    "service_id": service_id,
                    "image_url": image_url or (f"{service_id.rstrip('/')}/full/max/0/default.jpg" if service_id else None),
                }
            )
    return canvases_out


def select_canvases(
    canvases: list[dict[str, Any]],
    *,
    start: int | None = None,
    end: int | None = None,
    label_regex: str | None = None,
) -> list[dict[str, Any]]:
    selected = canvases
    if label_regex:
        rx = re.compile(label_regex, re.I)
        selected = [c for c in selected if rx.search(c["label"])]
    if start is not None:
        selected = [c for c in selected if c["index"] >= start]
    if end is not None:
        selected = [c for c in selected if c["index"] <= end]
    return selected


def iiif_sized_url(canvas: dict[str, Any], max_width: int = 1600) -> str | None:
    svc = canvas.get("service_id")
    if svc:
        return f"{svc.rstrip('/')}/full/{max_width},/0/default.jpg"
    return canvas.get("image_url")


def http_get_bytes(url: str, timeout: int = 60) -> bytes:
    last_err: Exception | None = None
    for attempt in range(3):
        try:
            with urlopen(Request(url, headers=UA), timeout=timeout) as resp:
                return resp.read()
        except Exception as exc:
            last_err = exc
            if getattr(exc, "code", None) in (401, 403, 404):
                break
            if attempt < 2:
                time.sleep(2 ** attempt)
    assert last_err is not None
    raise last_err


def prepare_transcription_stub(
    registry: dict[str, Any],
    ms: dict[str, Any],
    out_dir: Path,
    *,
    folios: list[str] | None = None,
    transcription_licence: str = "CC0-1.0",
) -> Path:
    """Create a clean, rights-safe transcription scaffold (metadata JSON + Markdown template).

    NEVER copies or embeds restricted manuscript images. Suitable for diplomatic
    human transcription or HTR (e.g. Transkribus / Kraken / CrispEmbed OCR) of
    14th/15th-century public-domain Latin/MHG texts.
    """
    out_dir.mkdir(parents=True, exist_ok=True)
    tier_policy = registry["policy"][ms["image_rights_tier"]]
    meta = {
        "schema": "crispfolio.manuscript_transcription.v1",
        "manuscript_id": ms["id"],
        "siglum": ms["siglum"],
        "author": ms["author"],
        "repository": ms["repository"],
        "shelfmark": ms["shelfmark"],
        "date": ms["date"],
        "language": ms["language"],
        "contents": ms["contents"],
        "iiif_manifest": ms["iiif_manifest"],
        "catalog_url": ms["catalog_url"],
        "source_image_rights_tier": ms["image_rights_tier"],
        "source_image_licence": ms["image_licence"],
        "images_bundled": False,
        "transcription_publish_tier": tier_policy["transcription_publish_tier"],
        "transcription_licence": transcription_licence,
        "rights_basis": (
            "Independent transcription of 14th/15th-century public-domain medieval text "
            "(no source folio images bundled; IIIF manifest linked for verification only)."
        ),
        "target_folios": folios or [ms.get("target_folios", "all")],
    }
    meta_path = out_dir / f"{ms['id']}.transcription.json"
    meta_path.write_text(json.dumps(meta, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    md_lines = [
        f"# {ms['shelfmark']} ({ms['siglum']}) — Transcription Stub",
        "",
        f"- **Author**: `{ms['author']}`",
        f"- **Repository**: {ms['repository']}",
        f"- **IIIF Manifest**: {ms['iiif_manifest']}",
        f"- **Transcription Licence**: `{transcription_licence}` (Tier A; no restricted images bundled)",
        f"- **Target Folios**: `{', '.join(meta['target_folios'])}`",
        "",
        "## Folio Transcriptions",
        "",
    ]
    for fol in (folios or ["fol. 1r"]):
        md_lines.extend([f"### {fol}", "", "<!-- diplomatic or HTR transcription here -->", ""])
    md_path = out_dir / f"{ms['id']}.transcription.md"
    md_path.write_text("\n".join(md_lines), encoding="utf-8")
    return meta_path


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--registry", type=Path, default=REGISTRY_PATH)
    ap.add_argument("--list", action="store_true", help="List all registered manuscripts and offline gaps")
    ap.add_argument("--id", help="Manuscript ID from registry")
    ap.add_argument("--inspect", action="store_true", help="Fetch IIIF manifest and summarize canvases")
    ap.add_argument("--download-study-folios", type=Path, help="Download selected folio JPEGs locally for study/HTR")
    ap.add_argument("--publish-images", action="store_true", help="Verify image redistribution rights (refuses Tier B & BAV study-only)")
    ap.add_argument("--prepare-transcription-stub", type=Path, help="Create clean CC0-1.0 transcription stub directory")
    ap.add_argument("--start", type=int, help="1-based start canvas index")
    ap.add_argument("--end", type=int, help="1-based end canvas index")
    ap.add_argument("--label-regex", help="Filter canvases by folio label regex")
    ap.add_argument("--max-width", type=int, default=1600, help="Requested IIIF image width in pixels")
    args = ap.parse_args()

    registry = load_registry(args.registry)
    if args.list:
        for ms in registry["manuscripts"]:
            print(
                f"{ms['id']:30s} | {ms['author']:16s} | {ms['image_rights_tier']:34s} | "
                f"{ms['shelfmark']} ({ms['siglum']})"
            )
        print("\nOffline digitization gaps:")
        for gap in registry.get("offline_gaps", []):
            print(f"  - {gap['id']}: {gap['shelfmark']} [{gap['status']}]")
        return

    if not args.id:
        ap.error("--id is required unless --list is set")

    ms = find_manuscript(registry, args.id)

    if args.publish_images:
        enforce_image_publish_policy(registry, ms)
        print(f"ALLOWED: {ms['id']} ({ms['image_licence']}) may redistribute folio images under Tier A.")

    if args.prepare_transcription_stub:
        meta_path = prepare_transcription_stub(registry, ms, args.prepare_transcription_stub)
        print(f"Prepared rights-safe transcription stub: {meta_path}")

    if args.inspect or args.download_study_folios:
        raw = http_get_bytes(ms["iiif_manifest"])
        manifest = json.loads(raw.decode("utf-8"))
        canvases = parse_iiif_canvases(manifest)
        selected = select_canvases(canvases, start=args.start, end=args.end, label_regex=args.label_regex)
        print(
            json.dumps(
                {
                    "id": ms["id"],
                    "shelfmark": ms["shelfmark"],
                    "image_rights_tier": ms["image_rights_tier"],
                    "total_canvases": len(canvases),
                    "selected_canvases": len(selected),
                    "sample": selected[:5],
                },
                ensure_ascii=False,
                indent=2,
            )
        )
        if args.download_study_folios:
            out_dir = args.download_study_folios / ms["id"]
            out_dir.mkdir(parents=True, exist_ok=True)
            for c in selected:
                url = iiif_sized_url(c, max_width=args.max_width)
                if not url:
                    continue
                safe_lbl = re.sub(r"[^a-zA-Z0-9._-]+", "_", c["label"]).strip("_") or f"canvas_{c['index']}"
                dest = out_dir / f"{c['index']:04d}_{safe_lbl}.jpg"
                dest.write_bytes(http_get_bytes(url))
                print(f"Saved study folio {dest} ({dest.stat().st_size:,} bytes)")


if __name__ == "__main__":
    main()
