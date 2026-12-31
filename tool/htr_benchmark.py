#!/usr/bin/env python3
"""Phase 0 benchmark harness for medieval manuscript HTR (CrispFolio / FH-0).

Compares line-level HTR models and optional BYOK LLM expansion on reference panels:
  - Split A (in-domain sanity check): ÖNB Cod. 4135 & 4680 (Zenodo 14524944,
    CC-BY-4.0, CATMuS diplomatic ground truth). Note: these codices appear in
    kraken-ppocrv6-medium's training corpus and must not be read as held-out
    results for that model.
  - Unverified sources and held-out panels. Assign held-out status only after
    verifying exposure for the models being compared.

Core commands use the Python standard library. Line cropping uses Pillow.
Model runners load Kraken, Transformers, or PyTorch as needed.
"""

from __future__ import annotations

import argparse
import base64
import dataclasses
import json
import os
import pathlib
import re
import statistics
import sys
import time
import unicodedata
import unittest
import urllib.error
import urllib.request
import xml.etree.ElementTree as ET
import zipfile
from typing import TYPE_CHECKING, Any, Iterable

if TYPE_CHECKING:
    from PIL import Image

ZENODO_ONB_RECORD = "14524944"
ZENODO_API_URL = f"https://zenodo.org/api/records/{ZENODO_ONB_RECORD}"

# Codices known to be inside small-models-for-glam/kraken-ppocrv6-medium's
# training set (verified from its Hugging Face model card).
KRAKEN_TRAINING_CODICES = (
    "onb 3891",
    "onb 4135",
    "onb 4680",
    "onb 2160",
    "cod. 3891",
    "cod. 4135",
    "cod. 4680",
    "cod. 2160",
    "cod_4135",
    "cod_4680",
    "klosterneuburg, stiftsbibl., cod. 48",
    "at5000-48",
    "at5000-0048",
)

MODELS: dict[str, dict[str, Any]] = {
    "kraken-ppocrv6-small": {
        "repo": "small-models-for-glam/kraken-ppocrv6-small",
        "file": "small.safetensors",
        "license": "Apache-2.0",
        "convention": "mixed-nfd",
        "runner": "kraken",
    },
    "kraken-ppocrv6-medium": {
        "repo": "small-models-for-glam/kraken-ppocrv6-medium",
        "file": "medium.safetensors",
        "license": "Apache-2.0",
        "convention": "mixed-nfd",
        "runner": "kraken",
    },
    "trocr-manicule": {
        "repo": "LaMOP/TrOCR_Manicule_2026_Latin_Medieval",
        "license": "MIT",
        "convention": "semi-diplomatic",
        "runner": "trocr",
    },
    "trocr-tridis-v2": {
        "repo": "magistermilitum/tridis_v2_HTR_historical_manuscripts",
        "base_repo": "microsoft/trocr-large-handwritten",
        "license": "MIT",
        "convention": "semi-diplomatic",
        "runner": "tridis",
    },
    "medusa-0.2-4b": {
        "repo": "ENC-PSL/Medusa0.2Line-4B",
        "license": "CC-BY-4.0",
        "convention": "diplomatic-catmus",
        "runner": "medusa",
        "prompt": (
            "Transcribe the handwritten text in this line image.\n"
            "Output ONLY the transcription."
        ),
        "max_pixels": 401408,
        "max_new_tokens": 128,
    },
}


@dataclasses.dataclass
class LineRecord:
    id: str
    folio: str
    region: str
    region_type: str
    line_index: int
    text: str
    baseline: list[tuple[int, int]] = dataclasses.field(default_factory=list)
    polygon: list[tuple[int, int]] = dataclasses.field(default_factory=list)
    bbox: tuple[int, int, int, int] | None = None
    image: str = ""
    split: str = "unverified"
    source: str = ""
    expanded: str = ""

    def to_dict(self) -> dict[str, Any]:
        return dataclasses.asdict(self)


def _local_name(tag: str) -> str:
    return tag.rsplit("}", 1)[-1] if "}" in tag else tag


def _parse_points(raw: str | None) -> list[tuple[int, int]]:
    if not raw:
        return []
    raw = raw.strip()
    if not raw:
        return []
    pts: list[tuple[int, int]] = []
    # PAGE XML uses "x1,y1 x2,y2"; ALTO uses "x1 y1 x2 y2" or "x1,y1 x2,y2".
    if "," in raw:
        for pair in raw.split():
            parts = pair.split(",")
            if len(parts) == 2:
                pts.append((int(round(float(parts[0]))), int(round(float(parts[1])))))
    else:
        nums = raw.split()
        for i in range(0, len(nums) - 1, 2):
            pts.append((int(round(float(nums[i]))), int(round(float(nums[i + 1])))))
    return pts


def _bbox_from_points(pts: list[tuple[int, int]]) -> tuple[int, int, int, int] | None:
    if not pts:
        return None
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    return (min(xs), min(ys), max(xs) - min(xs), max(ys) - min(ys))


def classify_split(identifier: str, explicit: str | None = None) -> str:
    """Identify known PP-OCRv6 training codices, with explicit split overrides."""
    if explicit in ("in-domain", "held-out", "unverified"):
        return explicit
    folded = identifier.lower().replace("ö", "o")
    for marker in KRAKEN_TRAINING_CODICES:
        if marker in folded:
            return "in-domain"
    return "unverified"


def parse_alto_xml(xml_text: str, folio: str = "", source: str = "") -> list[LineRecord]:
    """Parse ALTO v3/v4 XML into ordered LineRecords."""
    root = ET.fromstring(xml_text)
    if _local_name(root.tag) != "alto":
        raise ValueError(f"Expected <alto> root, got <{_local_name(root.tag)}>")

    # Map OtherTag IDs to labels (SegmOnto region/line types used by eScriptorium/Kraken).
    tag_labels: dict[str, str] = {}
    for elem in root.iter():
        if _local_name(elem.tag) == "OtherTag":
            tid = elem.attrib.get("ID")
            label = elem.attrib.get("LABEL")
            if tid and label:
                tag_labels[tid] = label

    image_name = ""
    for elem in root.iter():
        if _local_name(elem.tag) == "fileName" and elem.text:
            image_name = elem.text.strip()
            break

    folio_label = folio or pathlib.Path(image_name).stem or "1r"
    split = classify_split(f"{source} {folio_label} {image_name}")
    records: list[LineRecord] = []

    for elem in root.iter():
        if _local_name(elem.tag) != "TextBlock":
            continue
        region_id = elem.attrib.get("ID", "region")
        tagrefs = elem.attrib.get("TAGREFS", "").split()
        region_type = next((tag_labels[t] for t in tagrefs if t in tag_labels), "MainZone")
        line_num = 0
        for child in elem:
            if _local_name(child.tag) != "TextLine":
                continue
            line_num += 1
            parts: list[str] = []
            polygon: list[tuple[int, int]] = []
            for sub in child:
                name = _local_name(sub.tag)
                if name == "String":
                    content = sub.attrib.get("CONTENT", "")
                    if content:
                        parts.append(content)
                elif name == "SP":
                    parts.append(" ")
                elif name == "Shape":
                    for poly in sub:
                        if _local_name(poly.tag) == "Polygon":
                            polygon = _parse_points(poly.attrib.get("POINTS"))
            text = "".join(parts).strip()
            baseline = _parse_points(child.attrib.get("BASELINE"))
            bbox = None
            if all(k in child.attrib for k in ("HPOS", "VPOS", "WIDTH", "HEIGHT")):
                bbox = (
                    int(round(float(child.attrib["HPOS"]))),
                    int(round(float(child.attrib["VPOS"]))),
                    int(round(float(child.attrib["WIDTH"]))),
                    int(round(float(child.attrib["HEIGHT"]))),
                )
            elif polygon:
                bbox = _bbox_from_points(polygon)
            records.append(
                LineRecord(
                    id=child.attrib.get("ID", f"{folio_label}_{region_id}_{line_num}"),
                    folio=folio_label,
                    region=region_id,
                    region_type=region_type,
                    line_index=line_num,
                    text=text,
                    baseline=baseline,
                    polygon=polygon,
                    bbox=bbox,
                    image=image_name,
                    split=split,
                    source=source,
                )
            )
    return records


def parse_page_xml(xml_text: str, folio: str = "", source: str = "") -> list[LineRecord]:
    """Parse PAGE XML (PcGts) into ordered LineRecords."""
    root = ET.fromstring(xml_text)
    if _local_name(root.tag) != "PcGts":
        raise ValueError(f"Expected <PcGts> root, got <{_local_name(root.tag)}>")

    page_el = next((e for e in root.iter() if _local_name(e.tag) == "Page"), None)
    if page_el is None:
        raise ValueError("PAGE XML has no <Page> element")

    image_name = page_el.attrib.get("imageFilename", "")
    folio_label = folio or pathlib.Path(image_name).stem or "1r"
    split = classify_split(f"{source} {folio_label} {image_name}")

    # Collect ReadingOrder if present.
    order_map: dict[str, int] = {}
    for elem in page_el.iter():
        if _local_name(elem.tag) == "RegionRefIndexed":
            ref = elem.attrib.get("regionRef")
            idx = elem.attrib.get("index")
            if ref is not None and idx is not None:
                order_map[ref] = int(idx)

    regions = [e for e in page_el if _local_name(e.tag) == "TextRegion"]
    if order_map:
        regions.sort(key=lambda r: order_map.get(r.attrib.get("id", ""), 10**9))

    records: list[LineRecord] = []
    for region in regions:
        region_id = region.attrib.get("id", "region")
        region_type = region.attrib.get("type", "")
        if not region_type:
            custom = region.attrib.get("custom", "")
            m = re.search(r"structure\s*\{\s*type:([^;}\s]+)", custom)
            region_type = m.group(1) if m else "MainZone"
        lines = [child for child in region if _local_name(child.tag) == "TextLine"]
        order = [re.search(r"readingOrder\s*\{\s*index:\s*(\d+)", line.get("custom", ""))
                 for line in lines]
        if all(order) and len({int(entry.group(1)) for entry in order}) == len(lines):
            lines = [line for _, line in sorted(zip(order, lines), key=lambda pair: int(pair[0].group(1)))]
        for line_num, child in enumerate(lines, 1):
            polygon: list[tuple[int, int]] = []
            baseline: list[tuple[int, int]] = []
            readings = []
            for sub in child:
                name = _local_name(sub.tag)
                if name == "Coords":
                    polygon = _parse_points(sub.attrib.get("points"))
                elif name == "Baseline":
                    baseline = _parse_points(sub.attrib.get("points"))
                elif name == "TextEquiv":
                    for uni in sub:
                        if _local_name(uni.tag) == "Unicode" and uni.text is not None:
                            index = sub.get("index", "")
                            readings.append((int(index) if index.isdecimal() else 0, uni.text.strip()))
            text = min(readings, key=lambda reading: reading[0])[1] if readings else ""
            records.append(
                LineRecord(
                    id=child.attrib.get("id", f"{folio_label}_{region_id}_{line_num}"),
                    folio=folio_label,
                    region=region_id,
                    region_type=region_type,
                    line_index=line_num,
                    text=text,
                    baseline=baseline,
                    polygon=polygon,
                    bbox=_bbox_from_points(polygon or baseline),
                    image=image_name,
                    split=split,
                    source=source,
                )
            )
    return records


def parse_xml_gt(xml_text: str, folio: str = "", source: str = "") -> list[LineRecord]:
    root_name = _local_name(ET.fromstring(xml_text).tag)
    if root_name == "alto":
        return parse_alto_xml(xml_text, folio=folio, source=source)
    if root_name == "PcGts":
        return parse_page_xml(xml_text, folio=folio, source=source)
    raise ValueError(f"Unsupported XML root <{root_name}> (expected <alto> or <PcGts>)")


def _iiif_text(value: Any) -> str:
    """Flatten IIIF v2/v3 label/metadata values to a single string."""
    if value is None:
        return ""
    if isinstance(value, str):
        return value
    if isinstance(value, list):
        for item in value:
            s = _iiif_text(item)
            if s:
                return s
        return ""
    if isinstance(value, dict):
        if "@value" in value:
            return str(value["@value"])
        for pref in ("en", "de", "la", "none"):
            if pref in value:
                return _iiif_text(value[pref])
        for v in value.values():
            s = _iiif_text(v)
            if s:
                return s
    return str(value)


def _iiif_image_url(service_or_id: str, max_height: int) -> str:
    """Construct a full-page IIIF Image API URL capped to max_height."""
    base = service_or_id.rstrip("/")
    if re.search(r"/full/[^/]+/0/default\.(jpg|png|tif)$", base):
        return base
    return f"{base}/full/,{max_height}/0/default.jpg"


def parse_iiif_manifest(manifest: dict[str, Any], max_height: int = 2200) -> dict[str, Any]:
    """Parse IIIF Presentation v2 or v3 manifest into a uniform folio list."""
    title = _iiif_text(manifest.get("label"))
    rights = str(manifest.get("rights") or manifest.get("license") or "")
    attribution = _iiif_text(
        manifest.get("attribution")
        or (manifest.get("requiredStatement") or {}).get("value")
    )
    canvases: list[dict[str, Any]] = []

    # IIIF Presentation v3: top-level "items"
    if isinstance(manifest.get("items"), list):
        for idx, canvas in enumerate(manifest["items"], start=1):
            label = _iiif_text(canvas.get("label")) or str(idx)
            image_url = ""
            service_id = ""
            for page in canvas.get("items") or []:
                for anno in page.get("items") or []:
                    body = anno.get("body") or {}
                    if isinstance(body, list):
                        body = body[0] if body else {}
                    services = body.get("service") or []
                    if isinstance(services, dict):
                        services = [services]
                    if services:
                        service_id = str(services[0].get("id") or services[0].get("@id") or "")
                    image_url = str(body.get("id") or body.get("@id") or "")
                    if service_id or image_url:
                        break
                if service_id or image_url:
                    break
            fetch_url = _iiif_image_url(service_id, max_height) if service_id else image_url
            canvases.append(
                {
                    "index": idx,
                    "label": label,
                    "canvas_id": str(canvas.get("id") or ""),
                    "width": canvas.get("width"),
                    "height": canvas.get("height"),
                    "image_url": fetch_url,
                }
            )
    # IIIF Presentation v2: sequences[0].canvases
    elif isinstance(manifest.get("sequences"), list) and manifest["sequences"]:
        raw_canvases = manifest["sequences"][0].get("canvases") or []
        for idx, canvas in enumerate(raw_canvases, start=1):
            label = _iiif_text(canvas.get("label")) or str(idx)
            image_url = ""
            service_id = ""
            for img in canvas.get("images") or []:
                res = img.get("resource") or {}
                svc = res.get("service")
                if isinstance(svc, list):
                    svc = svc[0] if svc else None
                if isinstance(svc, dict):
                    service_id = str(svc.get("@id") or svc.get("id") or "")
                image_url = str(res.get("@id") or res.get("id") or "")
                if service_id or image_url:
                    break
            fetch_url = _iiif_image_url(service_id, max_height) if service_id else image_url
            canvases.append(
                {
                    "index": idx,
                    "label": label,
                    "canvas_id": str(canvas.get("@id") or canvas.get("id") or ""),
                    "width": canvas.get("width"),
                    "height": canvas.get("height"),
                    "image_url": fetch_url,
                }
            )
    else:
        raise ValueError("Unrecognised IIIF manifest: expected 'items' (v3) or 'sequences' (v2)")

    return {
        "id": str(manifest.get("id") or manifest.get("@id") or ""),
        "title": title,
        "rights": rights,
        "attribution": attribution,
        "canvases": canvases,
    }


def levenshtein(a: list[Any] | str, b: list[Any] | str) -> int:
    if a == b:
        return 0
    if not a:
        return len(b)
    if not b:
        return len(a)
    if len(a) < len(b):
        a, b = b, a
    prev = list(range(len(b) + 1))
    for i, ca in enumerate(a, start=1):
        curr = [i]
        for j, cb in enumerate(b, start=1):
            cost = 0 if ca == cb else 1
            curr.append(min(curr[-1] + 1, prev[j] + 1, prev[j - 1] + cost))
        prev = curr
    return prev[-1]


def normalize_text(text: str, mode: str) -> str:
    text = re.sub(r"\s+", " ", text).strip()
    if mode == "nfd":
        return unicodedata.normalize("NFD", text)
    if mode == "nfc":
        return unicodedata.normalize("NFC", text)
    if mode == "folded":
        decomposed = unicodedata.normalize("NFD", text.lower())
        no_marks = "".join(ch for ch in decomposed if unicodedata.category(ch) not in ("Mn", "Me"))
        no_punct = re.sub(r"[^\w\s]", "", no_marks)
        return re.sub(r"\s+", " ", no_punct).strip()
    raise ValueError(f"Unknown normalization mode: {mode}")


def is_hallucination_loop(pred: str, ref: str) -> bool:
    """Detect common VLM/TrOCR degeneration: runaway length or repeated 4-gram loops."""
    if not pred:
        return False
    if ref and len(pred) > max(1.5 * len(ref) + 10, 40):
        return True
    words = pred.split()
    if len(words) >= 12:
        ngrams: dict[tuple[str, ...], int] = {}
        for i in range(len(words) - 3):
            ng = tuple(words[i : i + 4])
            ngrams[ng] = ngrams.get(ng, 0) + 1
            if ngrams[ng] >= 3:
                return True
    return False


def score_predictions(
    pairs: Iterable[tuple[str, str, str, float | None]],
) -> dict[str, Any]:
    """Score (split, reference, prediction, latency_ms) tuples across splits."""
    buckets: dict[str, dict[str, Any]] = {}
    for split, ref, pred, latency_ms in pairs:
        for bucket_name in (split, "all"):
            b = buckets.setdefault(
                bucket_name,
                {
                    "lines": 0,
                    "exact_nfd": 0,
                    "hallucinations": 0,
                    "nfd_char_err": 0,
                    "nfd_char_len": 0,
                    "nfc_char_err": 0,
                    "nfc_char_len": 0,
                    "folded_char_err": 0,
                    "folded_char_len": 0,
                    "nfd_word_err": 0,
                    "nfd_word_len": 0,
                    "folded_word_err": 0,
                    "folded_word_len": 0,
                    "latencies_ms": [],
                },
            )
            b["lines"] += 1
            r_nfd, p_nfd = normalize_text(ref, "nfd"), normalize_text(pred, "nfd")
            r_nfc, p_nfc = normalize_text(ref, "nfc"), normalize_text(pred, "nfc")
            r_fld, p_fld = normalize_text(ref, "folded"), normalize_text(pred, "folded")
            if r_nfd == p_nfd:
                b["exact_nfd"] += 1
            if is_hallucination_loop(p_nfc, r_nfc):
                b["hallucinations"] += 1
            b["nfd_char_err"] += levenshtein(r_nfd, p_nfd)
            b["nfd_char_len"] += len(r_nfd)
            b["nfc_char_err"] += levenshtein(r_nfc, p_nfc)
            b["nfc_char_len"] += len(r_nfc)
            b["folded_char_err"] += levenshtein(r_fld, p_fld)
            b["folded_char_len"] += len(r_fld)
            rw, pw = r_nfd.split(), p_nfd.split()
            b["nfd_word_err"] += levenshtein(rw, pw)
            b["nfd_word_len"] += len(rw)
            rwf, pwf = r_fld.split(), p_fld.split()
            b["folded_word_err"] += levenshtein(rwf, pwf)
            b["folded_word_len"] += len(rwf)
            if latency_ms is not None:
                b["latencies_ms"].append(latency_ms)

    summary: dict[str, Any] = {}
    for name, b in buckets.items():
        n = b["lines"] or 1
        lats = b["latencies_ms"]
        summary[name] = {
            "lines": b["lines"],
            "cer_nfd_pct": round(100.0 * b["nfd_char_err"] / max(b["nfd_char_len"], 1), 2),
            "cer_nfc_pct": round(100.0 * b["nfc_char_err"] / max(b["nfc_char_len"], 1), 2),
            "cer_folded_pct": round(100.0 * b["folded_char_err"] / max(b["folded_char_len"], 1), 2),
            "wer_nfd_pct": round(100.0 * b["nfd_word_err"] / max(b["nfd_word_len"], 1), 2),
            "wer_folded_pct": round(100.0 * b["folded_word_err"] / max(b["folded_word_len"], 1), 2),
            "exact_nfd_pct": round(100.0 * b["exact_nfd"] / n, 2),
            "hallucination_pct": round(100.0 * b["hallucinations"] / n, 2),
            "median_ms_per_line": round(statistics.median(lats), 1) if lats else None,
        }
    return summary


def crop_line_image(
    img: Image.Image,
    record: LineRecord,
    out_path: pathlib.Path,
    mode: str = "band",
    pad: int = 4,
) -> pathlib.Path:
    """Crop a single line image using either clean rectangular band or polygon masking."""
    from PIL import Image, ImageDraw

    w, h = img.size
    bbox = record.bbox or _bbox_from_points(record.polygon or record.baseline)
    if bbox is None:
        raise ValueError(f"Line {record.id} has no bbox/polygon/baseline")
    x0 = max(0, bbox[0] - pad)
    y0 = max(0, bbox[1] - pad)
    x1 = min(w, bbox[0] + bbox[2] + pad)
    y1 = min(h, bbox[1] + bbox[3] + pad)
    crop = img.crop((x0, y0, x1, y1))

    if mode == "polygon-mask" and len(record.polygon) >= 3:
        mask = Image.new("L", crop.size, 0)
        shifted = [(px - x0, py - y0) for px, py in record.polygon]
        ImageDraw.Draw(mask).polygon(shifted, fill=255)
        bg = Image.new("RGB", crop.size, (255, 255, 255))
        bg.paste(crop, mask=mask)
        crop = bg

    out_path.parent.mkdir(parents=True, exist_ok=True)
    crop.save(out_path)
    return out_path


def _download(url: str, dest: pathlib.Path, timeout: int = 60) -> pathlib.Path:
    dest.parent.mkdir(parents=True, exist_ok=True)
    req = urllib.request.Request(url, headers={"User-Agent": "CrispFolio-HTR-Benchmark/0.1"})
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        dest.write_bytes(resp.read())
    return dest


def cmd_fetch_split_a(args: argparse.Namespace) -> int:
    out_dir = pathlib.Path(args.out)
    out_dir.mkdir(parents=True, exist_ok=True)
    meta_path = _download(ZENODO_API_URL, out_dir / "zenodo_14524944.json")
    meta = json.loads(meta_path.read_text(encoding="utf-8"))
    files = meta.get("files") or []
    print(
        f"Split A (ÖNB Cod. 4135 & 4680, Zenodo {ZENODO_ONB_RECORD}, CC-BY-4.0) — "
        f"IN-DOMAIN for kraken-ppocrv6-medium."
    )
    for f in files:
        key = f.get("key", "")
        url = (f.get("links") or {}).get("self")
        if not key or not url:
            continue
        dest = out_dir / key
        if not dest.exists() or args.force:
            print(f"Downloading {key}...")
            _download(url, dest)
        if dest.suffix.lower() == ".zip" and args.extract:
            target = out_dir / dest.stem
            with zipfile.ZipFile(dest) as zf:
                zf.extractall(target)
    print(f"Saved Split A to {out_dir}")
    return 0


def cmd_fetch_iiif(args: argparse.Namespace) -> int:
    out_dir = pathlib.Path(args.out)
    out_dir.mkdir(parents=True, exist_ok=True)
    raw_path = _download(args.manifest, out_dir / "raw_manifest.json")
    parsed = parse_iiif_manifest(json.loads(raw_path.read_text(encoding="utf-8")), args.max_height)
    canvases = parsed["canvases"]
    if args.pages:
        wanted = _select_folio_range(canvases, args.pages)
    else:
        wanted = canvases[: args.limit]

    saved_canvases = []
    for c in wanted:
        safe_label = re.sub(r"[^A-Za-z0-9._-]+", "_", c["label"]).strip("_") or str(c["index"])
        img_path = out_dir / "images" / f"{c['index']:04d}_{safe_label}.jpg"
        if c["image_url"] and (not img_path.exists() or args.force):
            print(f"Downloading folio {c['label']} -> {img_path.name}")
            _download(c["image_url"], img_path)
        saved_canvases.append({**c, "local_image": str(img_path)})

    summary = {
        **parsed,
        "split": classify_split(f"{args.manifest} {parsed['title']}", explicit=args.split),
        "downloaded_canvases": saved_canvases,
    }
    (out_dir / "manifest.json").write_text(json.dumps(summary, indent=2, ensure_ascii=False))
    print(
        f"Fetched {len(saved_canvases)} folios for '{parsed['title']}' "
        f"(split={summary['split']}) -> {out_dir}"
    )
    return 0


def _select_folio_range(canvases: list[dict[str, Any]], spec: str) -> list[dict[str, Any]]:
    """Select canvases matching a folio range such as '1r-5v' or comma list '1r,2v,12r'."""
    if "-" in spec and "," not in spec:
        start, end = [s.strip().lower() for s in spec.split("-", 1)]
        lo = next((i for i, c in enumerate(canvases) if c["label"].strip().lower() == start), None)
        hi = next((i for i, c in enumerate(canvases) if c["label"].strip().lower() == end), None)
        if lo is not None and hi is not None and lo <= hi:
            return canvases[lo : hi + 1]
    wanted = {s.strip().lower() for s in spec.split(",") if s.strip()}
    return [c for c in canvases if c["label"].strip().lower() in wanted]


def cmd_extract_gt(args: argparse.Namespace) -> int:
    xml_dir = pathlib.Path(args.xml_dir)
    out_jsonl = pathlib.Path(args.out)
    out_jsonl.parent.mkdir(parents=True, exist_ok=True)
    img_dir = pathlib.Path(args.images_dir) if args.images_dir else None
    crops_dir = pathlib.Path(args.crops_dir) if args.crops_dir else None

    xml_files = sorted(xml_dir.rglob("*.xml"))
    total = 0
    with out_jsonl.open("w", encoding="utf-8") as fh:
        for xf in xml_files:
            try:
                recs = parse_xml_gt(xf.read_text(encoding="utf-8"), source=str(xf))
            except (ET.ParseError, ValueError):
                continue
            page_image = None
            if recs and img_dir and crops_dir and recs[0].image:
                src_img = img_dir / recs[0].image
                if src_img.exists():
                    from PIL import Image

                    with Image.open(src_img) as source:
                        page_image = source.convert("RGB")
            for rec in recs:
                if args.source:
                    rec.source = args.source
                if args.split:
                    rec.split = args.split
                if not rec.text and not args.keep_empty:
                    continue
                if page_image is not None and crops_dir is not None:
                    crop_path = crops_dir / rec.folio / f"{rec.id}.png"
                    crop_line_image(page_image, rec, crop_path, mode=args.crop_mode)
                    rec.image = str(crop_path)
                fh.write(json.dumps(rec.to_dict(), ensure_ascii=False) + "\n")
                total += 1
    print(f"Extracted {total} ground-truth lines from {len(xml_files)} XML files -> {out_jsonl}")
    return 0


def _run_model(
    model_key: str, records: list[dict[str, Any]], device: str, weights: str | None, direction: str
) -> list[dict[str, Any]]:
    spec = MODELS[model_key]
    runner = spec["runner"]
    if runner == "kraken":
        return _run_kraken_ppocrv6(spec, records, device, weights, direction)
    if runner == "trocr":
        return _run_trocr(spec, records, device)
    if runner == "tridis":
        return _run_tridis(spec, records, device)
    if runner == "medusa":
        return _run_medusa(spec, records, device)
    raise ValueError(f"Unknown runner: {runner}")


def _run_kraken_ppocrv6(
    spec: dict[str, Any], records: list[dict[str, Any]], device: str, weights: str | None, direction: str
) -> list[dict[str, Any]]:
    import torch
    from kraken.configs import RecognitionInferenceConfig
    from kraken.containers import BBoxLine, Segmentation
    from kraken.ketos.util import to_ptl_device
    from kraken.tasks import RecognitionTaskModel
    from PIL import Image

    if weights is None:
        from huggingface_hub import hf_hub_download

        weights = hf_hub_download(repo_id=spec["repo"], filename=spec["file"])
    model = RecognitionTaskModel.load_model(pathlib.Path(weights))
    accelerator, devices = to_ptl_device("cuda:0" if device == "cuda" else device)
    config = model.resolve_config(RecognitionInferenceConfig(
        accelerator=accelerator, device=devices, batch_size=1, num_line_workers=0,
        bidi_reordering="R" if direction == "rtl" else "L",
    ))
    model.net.prepare_for_inference(config)
    text_direction = "horizontal-rl" if direction == "rtl" else "horizontal-lr"
    outputs = []
    with torch.inference_mode():
        for rec in records:
            t0 = time.perf_counter()
            with Image.open(rec["image"]) as source:
                img = source.convert("RGB")
            line = BBoxLine(id=rec["id"], bbox=(0, 0, img.width, img.height), text_direction=text_direction)
            segmentation = Segmentation(type="bbox", imagename=None, text_direction=text_direction,
                                        script_detection=False, lines=[line])
            prediction = next(model.net.predict(im=img, segmentation=segmentation)).prediction
            dt_ms = (time.perf_counter() - t0) * 1000.0
            outputs.append({**rec, "prediction": prediction, "latency_ms": round(dt_ms, 2)})
    return outputs


def _run_trocr(
    spec: dict[str, Any], records: list[dict[str, Any]], device: str
) -> list[dict[str, Any]]:
    import torch
    from PIL import Image
    from transformers import TrOCRProcessor, VisionEncoderDecoderModel

    processor = TrOCRProcessor.from_pretrained(spec["repo"])
    model = VisionEncoderDecoderModel.from_pretrained(spec["repo"]).to(device).eval()
    outputs = []
    with torch.no_grad():
        for rec in records:
            t0 = time.perf_counter()
            img = Image.open(rec["image"]).convert("RGB")
            px = processor(images=img, return_tensors="pt").pixel_values.to(device)
            ids = model.generate(px, max_new_tokens=160)
            pred = processor.batch_decode(ids, skip_special_tokens=True)[0].strip()
            dt_ms = (time.perf_counter() - t0) * 1000.0
            outputs.append({**rec, "prediction": pred, "latency_ms": round(dt_ms, 2)})
    return outputs


def _run_tridis(
    spec: dict[str, Any], records: list[dict[str, Any]], device: str
) -> list[dict[str, Any]]:
    import torch
    import torch.nn as nn
    from huggingface_hub import hf_hub_download
    from PIL import Image
    from safetensors.torch import load_file
    from transformers import TrOCRProcessor, VisionEncoderDecoderModel

    processor = TrOCRProcessor.from_pretrained(spec["repo"])
    safetensors_path = hf_hub_download(repo_id=spec["repo"], filename="model.safetensors")
    model = VisionEncoderDecoderModel.from_pretrained(spec["base_repo"])
    vocab_size = processor.tokenizer.vocab_size
    model.config.decoder.vocab_size = vocab_size
    model.config.vocab_size = vocab_size
    model.decoder.output_projection = nn.Linear(1024, vocab_size)
    model.decoder.embed_tokens = nn.Embedding(vocab_size, 1024, padding_idx=1)
    model.config.decoder_start_token_id = processor.tokenizer.cls_token_id
    model.config.pad_token_id = processor.tokenizer.pad_token_id
    model.config.eos_token_id = processor.tokenizer.sep_token_id
    model.config.max_length = 160
    model.config.early_stopping = True
    model.config.no_repeat_ngram_size = 3
    model.config.length_penalty = 2.0
    model.config.num_beams = 3
    model.load_state_dict(load_file(safetensors_path))
    model = model.to(device).eval()

    outputs = []
    with torch.no_grad():
        for rec in records:
            t0 = time.perf_counter()
            img = Image.open(rec["image"]).convert("RGB")
            px = processor(images=img, return_tensors="pt").pixel_values.to(device)
            ids = model.generate(px)
            pred = processor.batch_decode(ids, skip_special_tokens=True)[0].strip()
            dt_ms = (time.perf_counter() - t0) * 1000.0
            outputs.append({**rec, "prediction": pred, "latency_ms": round(dt_ms, 2)})
    return outputs


def _run_medusa(
    spec: dict[str, Any], records: list[dict[str, Any]], device: str
) -> list[dict[str, Any]]:
    import torch
    from PIL import Image
    from transformers import AutoModelForImageTextToText, AutoProcessor

    processor = AutoProcessor.from_pretrained(spec["repo"], max_pixels=spec["max_pixels"])
    model = AutoModelForImageTextToText.from_pretrained(
        spec["repo"], device_map="auto" if device == "cuda" else device
    ).eval()
    prompt = spec["prompt"]
    outputs = []
    with torch.no_grad():
        for rec in records:
            t0 = time.perf_counter()
            img = Image.open(rec["image"]).convert("RGB")
            messages = [
                {
                    "role": "user",
                    "content": [
                        {"type": "text", "text": prompt},
                        {"type": "image", "image": img},
                    ],
                }
            ]
            inputs = processor.apply_chat_template(
                [messages],
                tokenize=True,
                add_generation_prompt=True,
                return_dict=True,
                enable_thinking=False,
                return_tensors="pt",
            ).to(model.device)
            generated = model.generate(
                **inputs, max_new_tokens=spec["max_new_tokens"], do_sample=False
            )
            trimmed = generated[0][inputs["input_ids"].shape[1] :]
            pred = processor.decode(trimmed, skip_special_tokens=True).strip()
            dt_ms = (time.perf_counter() - t0) * 1000.0
            outputs.append({**rec, "prediction": pred, "latency_ms": round(dt_ms, 2)})
    return outputs


def _expand_openai_compat(
    records: list[dict[str, Any]],
    endpoint: str,
    model_name: str,
    api_key: str,
    with_crops: bool = False,
) -> list[dict[str, Any]]:
    """Optional BYOK second pass: expand abbreviations from diplomatic HTR."""
    sys_prompt = (
        "You are a medieval paleographer. Expand Latin or Middle High German scribal "
        "abbreviations in the provided diplomatic HTR line into standard spelling without "
        "adding commentary. Output ONLY the expanded line."
    )
    outputs = []
    for rec in records:
        draft = rec.get("prediction") or rec.get("text") or ""
        content: list[dict[str, Any]] = [{"type": "text", "text": f"Diplomatic HTR: {draft}"}]
        if with_crops and rec.get("image") and pathlib.Path(rec["image"]).exists():
            b64 = base64.b64encode(pathlib.Path(rec["image"]).read_bytes()).decode("ascii")
            content.append(
                {"type": "image_url", "image_url": {"url": f"data:image/png;base64,{b64}"}}
            )
        payload = {
            "model": model_name,
            "temperature": 0,
            "messages": [
                {"role": "system", "content": sys_prompt},
                {"role": "user", "content": content},
            ],
        }
        req = urllib.request.Request(
            endpoint,
            data=json.dumps(payload).encode("utf-8"),
            headers={
                "Content-Type": "application/json",
                "Authorization": f"Bearer {api_key}",
            },
        )
        t0 = time.perf_counter()
        with urllib.request.urlopen(req, timeout=60) as resp:
            body = json.loads(resp.read().decode("utf-8"))
        expanded = body["choices"][0]["message"]["content"].strip()
        dt_ms = (time.perf_counter() - t0) * 1000.0
        outputs.append({**rec, "prediction": expanded, "latency_ms": round(dt_ms, 2)})
    return outputs


def cmd_run(args: argparse.Namespace) -> int:
    if args.weights is not None and MODELS.get(args.model, {}).get("runner") != "kraken":
        raise ValueError("--weights is only supported by the Kraken runner")
    records = [
        json.loads(line)
        for line in pathlib.Path(args.gt).read_text(encoding="utf-8").splitlines()
        if line.strip()
    ]
    if args.limit:
        records = records[: args.limit]

    if args.model == "openai-compat":
        api_key = os.environ.get(args.api_key_env, "")
        if not api_key:
            print(f"Error: environment variable {args.api_key_env} is not set", file=sys.stderr)
            return 2
        preds = _expand_openai_compat(
            records,
            endpoint=args.endpoint,
            model_name=args.remote_model,
            api_key=api_key,
            with_crops=args.with_crops,
        )
    else:
        preds = _run_model(args.model, records, args.device, args.weights, args.direction)

    out_path = pathlib.Path(args.out)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    with out_path.open("w", encoding="utf-8") as fh:
        for row in preds:
            fh.write(json.dumps(row, ensure_ascii=False) + "\n")
    print(f"Wrote {len(preds)} predictions for {args.model} -> {out_path}")
    return 0


def format_markdown_table(results: dict[str, dict[str, Any]]) -> str:
    header = (
        "| Run | Split | Lines | CER NFD % | CER NFC % | CER Folded % | "
        "WER NFD % | Exact % | Halluc % | ms/line |\n"
        "|---|---|---:|---:|---:|---:|---:|---:|---:|---:|"
    )
    rows = [header]
    for run_name, splits in results.items():
        for split_name, m in splits.items():
            ms = f"{m['median_ms_per_line']:.1f}" if m["median_ms_per_line"] is not None else "—"
            rows.append(
                f"| {run_name} | {split_name} | {m['lines']} | {m['cer_nfd_pct']:.2f} | "
                f"{m['cer_nfc_pct']:.2f} | {m['cer_folded_pct']:.2f} | {m['wer_nfd_pct']:.2f} | "
                f"{m['exact_nfd_pct']:.2f} | {m['hallucination_pct']:.2f} | {ms} |"
            )
    return "\n".join(rows)


def index_lines(path: pathlib.Path) -> dict[tuple[str, str, str], dict[str, Any]]:
    indexed = {}
    with path.open(encoding="utf-8") as file:
        for number, line in enumerate(file, 1):
            if not line.strip():
                continue
            row = json.loads(line)
            source, folio, line_id = (row.get(field) for field in ("source", "folio", "id"))
            if not all(isinstance(part, str) and part.strip() for part in (source, folio, line_id)):
                raise ValueError(f"{path}:{number}: expected a source, folio, and line ID")
            key = (source, folio, line_id)
            if key in indexed:
                raise ValueError(f"{path}:{number}: duplicate line identity {key!r}")
            indexed[key] = row
    return indexed


def score_fixed_references(
    references: dict[tuple[str, str, str], dict[str, Any]],
    predictions: dict[tuple[str, str, str], dict[str, Any]],
    ref_field: str,
) -> dict[str, Any]:
    if extra := predictions.keys() - references.keys():
        raise ValueError(f"{len(extra)} predictions outside the reference panel, e.g. {min(extra)!r}")
    pairs = []
    missing: dict[str, int] = {}
    for key, reference in references.items():
        split = reference.get("split", "unverified")
        if not isinstance(split, str) or not split.strip() or split == "all":
            raise ValueError(f"{key!r}: invalid reference split {split!r}")
        text = reference.get(ref_field)
        if not isinstance(text, str) or not text.strip():
            raise ValueError(f"{key!r}: missing reference {ref_field}")
        prediction = predictions.get(key)
        if prediction is None:
            missing[split] = missing.get(split, 0) + 1
            pairs.append((split, text, "", None))
        else:
            output = prediction.get("prediction")
            if not isinstance(output, str):
                raise ValueError(f"{key!r}: prediction must be a string")
            pairs.append((split, text, output, prediction.get("latency_ms")))
    scored = score_predictions(pairs)
    for split, result in scored.items():
        result["missing_lines"] = sum(missing.values()) if split == "all" else missing.get(split, 0)
    return scored


def cmd_score(args: argparse.Namespace) -> int:
    ref_field = "expanded" if args.target == "expanded" else "text"
    all_results: dict[str, dict[str, Any]] = {}
    references = None
    if args.references:
        references = index_lines(pathlib.Path(args.references))
        if not references:
            raise ValueError("The reference panel has no lines")
    for pred_file in args.predictions:
        path = pathlib.Path(pred_file)
        if path.stem in all_results:
            raise ValueError(f"Duplicate run name: {path.stem}")
        if references is not None:
            all_results[path.stem] = score_fixed_references(references, index_lines(path), ref_field)
            continue
        rows = [
            json.loads(line)
            for line in path.read_text(encoding="utf-8").splitlines()
            if line.strip()
        ]
        pairs = [
            (
                r.get("split", "unverified"),
                r.get(ref_field) or r.get("text", ""),
                r.get("prediction", ""),
                r.get("latency_ms"),
            )
            for r in rows
        ]
        all_results[path.stem] = score_predictions(pairs)

    print(format_markdown_table(all_results))
    if references is not None:
        for run, metrics in all_results.items():
            print(f"{run}: {metrics['all']['missing_lines']}/{len(references)} reference lines missing, scored as deletions")
    if args.json_out:
        pathlib.Path(args.json_out).write_text(json.dumps(all_results, indent=2), encoding="utf-8")
    return 0


class _SelfTests(unittest.TestCase):
    def test_alto_v4_parsing(self) -> None:
        sample = """<?xml version="1.0" encoding="UTF-8"?>
        <alto xmlns="http://www.loc.gov/standards/alto/ns-v4#">
          <Description><sourceImageInformation><fileName>ONB_4135_001r.jpg</fileName></sourceImageInformation></Description>
          <Tags>
            <OtherTag ID="BT1" LABEL="MainZone"/>
            <OtherTag ID="BT2" LABEL="MarginTextZone"/>
          </Tags>
          <Layout><Page ID="p1">
            <PrintSpace>
              <TextBlock ID="b1" TAGREFS="BT1">
                <TextLine ID="l1" BASELINE="10 50 200 52" HPOS="10" VPOS="30" WIDTH="190" HEIGHT="25">
                  <Shape><Polygon POINTS="10 30 200 30 200 55 10 55"/></Shape>
                  <String CONTENT="In"/><SP/><String CONTENT="p̄ncipio"/>
                </TextLine>
              </TextBlock>
              <TextBlock ID="b2" TAGREFS="BT2">
                <TextLine ID="l2" BASELINE="220 50 300 50">
                  <String CONTENT="glossa"/>
                </TextLine>
              </TextBlock>
            </PrintSpace>
          </Page></Layout>
        </alto>"""
        recs = parse_alto_xml(sample, source="ONB Cod. 4135")
        self.assertEqual(len(recs), 2)
        self.assertEqual(recs[0].text, "In p̄ncipio")
        self.assertEqual(recs[0].region_type, "MainZone")
        self.assertEqual(recs[0].split, "in-domain")
        self.assertEqual(recs[0].bbox, (10, 30, 190, 25))
        self.assertEqual(recs[1].region_type, "MarginTextZone")
        self.assertEqual(recs[1].text, "glossa")

    def test_page_xml_parsing_with_reading_order(self) -> None:
        sample = """<?xml version="1.0" encoding="UTF-8"?>
        <PcGts xmlns="http://schema.primaresearch.org/PAGE/gts/pagecontent/2019-07-15">
          <Page imageFilename="melk_546_012r.jpg" imageWidth="2000" imageHeight="3000">
            <ReadingOrder><OrderedGroup id="ro1">
              <RegionRefIndexed index="1" regionRef="r2"/>
              <RegionRefIndexed index="0" regionRef="r1"/>
            </OrderedGroup></ReadingOrder>
            <TextRegion id="r2" custom="structure {type:MainZone-Col2;}">
              <TextLine id="l2">
                <Coords points="1000,100 1800,100 1800,140 1000,140"/>
                <Baseline points="1000,135 1800,135"/>
                <TextEquiv><Unicode>secunda columna</Unicode></TextEquiv>
              </TextLine>
            </TextRegion>
            <TextRegion id="r1" type="paragraph">
              <TextLine id="l1">
                <Coords points="100,100 900,100 900,140 100,140"/>
                <TextEquiv><Unicode>prima columna</Unicode></TextEquiv>
              </TextLine>
            </TextRegion>
          </Page>
        </PcGts>"""
        recs = parse_page_xml(sample, source="Melk Cod. 546")
        self.assertEqual([r.text for r in recs], ["prima columna", "secunda columna"])
        self.assertEqual(recs[0].split, "unverified")
        self.assertEqual(recs[1].region_type, "MainZone-Col2")

    def test_iiif_v2_and_v3_parsing(self) -> None:
        v2 = {
            "@id": "https://manuscripta.at/diglit/iiif/AT5000-1018/manifest.json",
            "label": "Klosterneuburg, Stiftsbibliothek, Cod. 1018",
            "license": "https://creativecommons.org/licenses/by-nc/4.0/",
            "sequences": [
                {
                    "canvases": [
                        {
                            "@id": "c1",
                            "label": "1r",
                            "width": 3000,
                            "height": 4200,
                            "images": [
                                {
                                    "resource": {
                                        "@id": "https://manuscripta.at/iiif/AT5000-1018/001r/full/full/0/default.jpg",
                                        "service": {
                                            "@id": "https://manuscripta.at/iiif/AT5000-1018/001r"
                                        },
                                    }
                                }
                            ],
                        }
                    ]
                }
            ],
        }
        p2 = parse_iiif_manifest(v2, max_height=2000)
        self.assertEqual(p2["title"], "Klosterneuburg, Stiftsbibliothek, Cod. 1018")
        self.assertEqual(
            p2["canvases"][0]["image_url"],
            "https://manuscripta.at/iiif/AT5000-1018/001r/full/,2000/0/default.jpg",
        )

        v3 = {
            "id": "https://example.org/iiif/ms1/manifest",
            "label": {"de": ["Melk Cod. 546"]},
            "items": [
                {
                    "id": "c1",
                    "label": {"none": ["12v"]},
                    "items": [
                        {
                            "items": [
                                {
                                    "body": {
                                        "id": "https://example.org/img/12v.jpg",
                                        "service": [{"id": "https://example.org/iiif/12v"}],
                                    }
                                }
                            ]
                        }
                    ],
                }
            ],
        }
        p3 = parse_iiif_manifest(v3, max_height=1800)
        self.assertEqual(p3["title"], "Melk Cod. 546")
        self.assertEqual(p3["canvases"][0]["label"], "12v")
        self.assertEqual(
            p3["canvases"][0]["image_url"],
            "https://example.org/iiif/12v/full/,1800/0/default.jpg",
        )

    def test_scoring_and_hallucination(self) -> None:
        # NFD vs NFC equivalence
        ref = unicodedata.normalize("NFC", "dñi xp̄i")
        pred = unicodedata.normalize("NFD", "dñi xp̄i")
        loop = "et in secula seculorum " * 6
        s = score_predictions(
            [
                ("in-domain", ref, pred, 12.0),
                ("held-out", "In principio erat", loop, 80.0),
            ]
        )
        self.assertEqual(s["in-domain"]["cer_nfd_pct"], 0.0)
        self.assertEqual(s["in-domain"]["exact_nfd_pct"], 100.0)
        self.assertEqual(s["held-out"]["hallucination_pct"], 100.0)
        self.assertEqual(s["all"]["lines"], 2)

    def test_fixed_references_ignore_prediction_gold_and_count_omissions(self) -> None:
        right = ("codex", "32v", "l01")
        left = ("codex", "32v", "l02")
        references = {right: {"text": "ab", "split": "held-out"}, left: {"text": "cd", "split": "held-out"}}
        predictions = {left: {"prediction": "cd", "text": "fake", "split": "in-domain"}}
        score = score_fixed_references(references, predictions, "text")
        self.assertEqual(score["held-out"]["missing_lines"], 1)
        self.assertEqual(score["all"]["cer_nfd_pct"], 50)
        self.assertNotIn("in-domain", score)
        with self.assertRaisesRegex(ValueError, "outside the reference panel"):
            score_fixed_references(references, {("other", "32v", "l02"): predictions[left]}, "text")
        with self.assertRaisesRegex(ValueError, "missing reference expanded"):
            score_fixed_references(references, predictions, "expanded")

    def test_index_lines_rejects_duplicate_identity(self) -> None:
        import tempfile

        with tempfile.TemporaryDirectory() as root:
            path = pathlib.Path(root) / "lines.jsonl"
            row = json.dumps({"source": "codex", "folio": "32v", "id": "l01"})
            path.write_text(f"{row}\n{row}\n", encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "duplicate line identity"):
                index_lines(path)


def cmd_self_test(_: argparse.Namespace) -> int:
    suite = unittest.defaultTestLoader.loadTestsFromTestCase(_SelfTests)
    res = unittest.TextTestRunner(verbosity=2).run(suite)
    return 0 if res.wasSuccessful() else 1


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(description="Medieval manuscript HTR benchmark harness (FH-0)")
    sub = p.add_subparsers(dest="command", required=True)

    pa = sub.add_parser("fetch-split-a", help="Download Zenodo 14524944 (ÖNB Cod. 4135 & 4680)")
    pa.add_argument("--out", required=True, help="Destination directory (keep outside git)")
    pa.add_argument("--extract", action="store_true", help="Unzip downloaded archives")
    pa.add_argument("--force", action="store_true", help="Re-download existing files")
    pa.set_defaults(func=cmd_fetch_split_a)

    pi = sub.add_parser("fetch-iiif", help="Fetch folio images from an IIIF v2/v3 manifest")
    pi.add_argument("manifest", help="IIIF manifest URL (e.g. manuscripta.at/diglit/iiif/...)")
    pi.add_argument("--out", required=True, help="Destination directory")
    pi.add_argument("--pages", default="", help="Folio range ('1r-5v') or comma list ('1r,2v')")
    pi.add_argument("--limit", type=int, default=10, help="Max folios when --pages is omitted")
    pi.add_argument("--max-height", type=int, default=2200, help="IIIF image height cap (px)")
    pi.add_argument("--split", choices=["in-domain", "held-out", "unverified"], default=None)
    pi.add_argument("--force", action="store_true")
    pi.set_defaults(func=cmd_fetch_iiif)

    pe = sub.add_parser("extract-gt", help="Convert ALTO v4 / PAGE XML to line-level GT JSONL")
    pe.add_argument("--xml-dir", required=True, help="Directory with ALTO or PAGE XML files")
    pe.add_argument("--out", required=True, help="Output JSONL path")
    pe.add_argument("--images-dir", default="", help="Optional directory with page images")
    pe.add_argument("--crops-dir", default="", help="Optional output directory for cropped lines")
    pe.add_argument("--crop-mode", choices=["band", "polygon-mask"], default="band")
    pe.add_argument("--source", help="Stable source ID when exporting annotations for one manuscript")
    pe.add_argument("--split", choices=["in-domain", "held-out", "unverified"], default=None)
    pe.add_argument("--keep-empty", action="store_true")
    pe.set_defaults(func=cmd_extract_gt)

    pr = sub.add_parser("run", help="Run a local HTR model or BYOK expansion pass on GT JSONL")
    pr.add_argument("--gt", required=True, help="Input line-level JSONL")
    pr.add_argument(
        "--model",
        required=True,
        choices=[*MODELS.keys(), "openai-compat"],
        help="Model key",
    )
    pr.add_argument("--out", required=True, help="Output predictions JSONL")
    pr.add_argument("--device", default="cpu", help="Torch/Kraken device (cpu, cuda, mps)")
    pr.add_argument("--weights", help="Local Kraken 7 model checkpoint, e.g. a Colab fine-tune")
    pr.add_argument("--direction", choices=["ltr", "rtl"], default="ltr", help="Kraken line text direction")
    pr.add_argument("--limit", type=int, default=0, help="Optional line cap for smoke tests")
    pr.add_argument("--endpoint", default="https://api.openai.com/v1/chat/completions")
    pr.add_argument("--remote-model", default="gpt-4o")
    pr.add_argument("--api-key-env", default="OPENAI_API_KEY")
    pr.add_argument("--with-crops", action="store_true", help="Send line image crop to BYOK VLM")
    pr.set_defaults(func=cmd_run)

    ps = sub.add_parser("score", help="Compute CER/WER/exact/hallucination table by split")
    ps.add_argument("predictions", nargs="+", help="One or more prediction JSONL files")
    ps.add_argument("--references", help="Frozen GT JSONL joined by source, folio and line ID")
    ps.add_argument("--target", choices=["diplomatic", "expanded"], default="diplomatic")
    ps.add_argument("--json-out", default="", help="Optional path for JSON metrics")
    ps.set_defaults(func=cmd_score)

    pt = sub.add_parser("self-test", help="Run offline unit tests for parsers and scoring")
    pt.set_defaults(func=cmd_self_test)

    return p


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    return int(args.func(args))


if __name__ == "__main__":
    raise SystemExit(main())
