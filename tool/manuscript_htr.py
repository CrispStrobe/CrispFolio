#!/usr/bin/env python3
"""Run Kraken manuscript HTR from a pinned page map or fetch-iiif inventory."""

import argparse
import base64
import dataclasses
import fcntl
from functools import partial
import hashlib
import importlib.metadata
import io
import json
import os
from pathlib import Path
import re
import tempfile
import unicodedata


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def page_map(path):
    data = json.loads(path.read_bytes())
    if "downloaded_canvases" in data:
        rights = data.get("rights")
        rows = [{
            "id": f"canvas-{row['index']:05}",
            "image": str(Path("images") / Path(row["local_image"]).name),
            "canvas": row["canvas_id"],
            "image_url": row["image_url"],
            "leaf": row["label"],
            "rights": rights,
            "attribution": data.get("attribution"),
        } for row in data["downloaded_canvases"]]
    else:
        rows = data["pages"]
    seen = set()
    for row in rows:
        page_id = row["id"]
        if not re.fullmatch(r"[a-zA-Z0-9][a-zA-Z0-9._-]*", page_id) or page_id in seen:
            raise ValueError(f"Invalid or duplicate page ID: {page_id!r}")
        seen.add(page_id)
        row["image"] = path.parent / row["image"]
        if row.get("layout_xml"):
            row["layout_xml"] = path.parent / row["layout_xml"]
    return rows


def line_report(primary, alternative, cutoff):
    def reading(record):
        return unicodedata.normalize("NFC", record.prediction)

    text = reading(primary)
    other = reading(alternative) if alternative is not None else None
    confidence = min(primary.confidences, default=None)
    reasons = []
    if not text.strip():
        reasons.append("empty")
    elif "[?]" in text:
        reasons.append("unclear")
    if confidence is not None and confidence < cutoff:
        reasons.append("low_confidence")
    if other is not None and text != other:
        reasons.append("disagreement")
    return {
        "id": primary.id, "text": text, "alternative": other,
        "baseline": [[int(x), int(y)] for x, y in primary.baseline],
        "polygon": [[int(x), int(y)] for x, y in primary.boundary],
        "min_character_confidence": float(confidence) if confidence is not None else None,
        "review": reasons,
    }


def resize_layout(layout, reduced_size, original_size):
    width, height = original_size
    sx, sy = width / reduced_size[0], height / reduced_size[1]

    def scale(points):
        return [(min(width - 1, max(0, round(x * sx))), min(height - 1, max(0, round(y * sy))))
                for x, y in points]

    lines = [dataclasses.replace(line, baseline=scale(line.baseline), boundary=scale(line.boundary))
             for line in layout.lines]
    regions = {role: [dataclasses.replace(region, boundary=scale(region.boundary)) for region in areas]
               for role, areas in (layout.regions or {}).items()}
    return dataclasses.replace(layout, lines=lines, regions=regions)


def layout_geometry_error(error):
    from shapely.errors import GEOSException

    return isinstance(error, GEOSException) or str(error).startswith((
        'Invalid bounding polygon computed:',
        'Multi-part geometries do not provide a coordinate sequence',
        'Sub-geometries may have coordinate sequences, but multi-part geometries do not',
    ))


def repair_kraken_layout(segment, image, *, allow_baseline_envelopes=False):
    from kraken.lib import segmentation
    from shapely import make_valid
    from shapely.errors import GEOSException

    union = segmentation.unary_union
    extract_patch = segmentation._extract_patch
    repairs = 0

    def checked_union(shapes):
        nonlocal repairs
        try:
            return union(shapes)
        except GEOSException:
            # Kraken combines two line envelopes before seam extraction. Keep its
            # detected baseline and repair only the invalid polygon inputs.
            if len(shapes) != 2 or not all(shape.geom_type == 'Polygon' for shape in shapes):
                raise
            fixed = union([shape if shape.is_valid else make_valid(shape) for shape in shapes])
            repairs += 1
            return fixed

    def checked_patch(env_up, env_bottom, baseline, offset_baseline, end_points,
                      direction, topline, offset, features, bounds):
        nonlocal repairs
        try:
            return extract_patch(env_up, env_bottom, baseline, offset_baseline, end_points,
                                 direction, topline, offset, features, bounds)
        except Exception as error:
            if not layout_geometry_error(error):
                raise
            import numpy as np
            from shapely.geometry import LineString, box

            # Use a narrow strip along the detected baseline. Keep the line in
            # its original order, and leave this approximate crop for review.
            clearance = np.median(np.linalg.norm(env_up - env_bottom, axis=1))
            half_height = float(np.clip(clearance / 4, 3, 12))
            shift = 0 if topline is None else (-0.6 if topline else 0.6) * half_height
            center = baseline + np.array((direction[1], -direction[0])) * shift
            strip = LineString(center).buffer(half_height, cap_style='flat')
            strip = strip.intersection(box(0, 0, *bounds))
            if strip.geom_type != 'Polygon' or strip.is_empty:
                raise
            repairs += 1
            return np.rint(np.asarray(strip.exterior.coords)).astype(int)

    # This worker performs layout sequentially. Limit the Kraken hook to one call.
    segmentation.unary_union = checked_union
    if allow_baseline_envelopes:
        segmentation._extract_patch = checked_patch
    try:
        return segment(image), repairs
    finally:
        segmentation.unary_union = union
        segmentation._extract_patch = extract_patch


class Kraken:
    def __init__(self, models, layout, device, threads, direction="rtl"):
        from kraken import binarization, serialization
        from PIL import Image
        import torch

        torch.set_num_threads(threads)
        self.image = Image
        self.binarize = binarization.nlbin
        self.serialize = serialization.serialize
        text_direction = "horizontal-rl" if direction == "rtl" else "horizontal-lr"
        bidi = "R" if direction == "rtl" else "L"
        major = int(importlib.metadata.version("kraken").split(".")[0])
        if major >= 7:
            from kraken.configs import RecognitionInferenceConfig, SegmentationInferenceConfig
            from kraken.ketos.util import to_ptl_device
            from kraken.tasks import RecognitionTaskModel, SegmentationTaskModel

            accelerator, devices = to_ptl_device(device)
            settings = dict(accelerator=accelerator, device=devices, num_threads=threads)
            if layout:
                segmenter = SegmentationTaskModel.load_model(layout)
                self.segment = partial(segmenter.predict, config=SegmentationInferenceConfig(
                    text_direction=text_direction, raise_on_error=True, **settings,
                ))
            cfg = RecognitionInferenceConfig(bidi_reordering=bidi, num_line_workers=0, **settings)
            networks = [RecognitionTaskModel.load_model(model) for model in models]
            self.recognizers = [(net.one_channel_mode, partial(net.predict, config=cfg))
                                for net in networks]
        else:
            from kraken import blla, rpred
            from kraken.lib import models as kraken_models, vgsl

            if layout:
                segmenter = vgsl.TorchVGSLModel.load_model(layout)
                self.segment = partial(blla.segment, text_direction=text_direction, model=segmenter,
                                       device=device, raise_on_error=True)
            networks = [kraken_models.load_any(model, device=device) for model in models]
            self.recognizers = [(net.nn.one_channel_mode, partial(rpred.rpred, net, bidi_reordering=bidi))
                                for net in networks]

    def recognize(self, raw, filename, cutoff, layout_xml):
        with self.image.open(io.BytesIO(raw)) as source:
            im = source.convert("RGB")
        geometry_repairs = 0
        if layout_xml:
            from kraken.lib.xml import XMLPage

            edited = XMLPage(layout_xml)
            if edited.image_size != im.size:
                raise ValueError("Reviewed layout dimensions differ from scan")
            layout = edited.to_container()
        else:
            from shapely.errors import GEOSException

            # Recompute rejected polygons at another scale, then project valid
            # baselines and polygons onto the original raster for recognition.
            factors = (1, 0.85, 1.15, 0.72)
            for factor in factors:
                derivative = im if factor == 1 else im.resize(
                    tuple(round(d * factor) for d in im.size), self.image.Resampling.BICUBIC,
                )
                try:
                    layout = self.segment(derivative)
                except Exception as error:
                    if not layout_geometry_error(error):
                        raise
                    if isinstance(error, GEOSException):
                        try:
                            layout, repairs = repair_kraken_layout(self.segment, derivative)
                        except Exception as retry_error:
                            if not layout_geometry_error(retry_error):
                                raise
                        else:
                            if layout.lines and repairs:
                                geometry_repairs = repairs
                                print(f'{filename}: repaired {repairs} line envelopes', flush=True)
                    if not geometry_repairs:
                        if factor != factors[-1]:
                            continue
                        layout, geometry_repairs = repair_kraken_layout(
                            self.segment, derivative, allow_baseline_envelopes=True,
                        )
                        if not geometry_repairs:
                            raise
                        print(f'{filename}: recovered {geometry_repairs} line envelopes for review',
                              flush=True)
                if layout.lines and factor != 1:
                    layout = resize_layout(layout, derivative.size, im.size)
                    print(f'{filename}: layout recovered at {derivative.width}×{derivative.height}', flush=True)
                if layout.lines:
                    break
        if not layout.lines:
            raise ValueError("No baselines detected")
        # A reviewed XML already has stable IDs that can be cited across reruns.
        if not layout_xml:
            layout = dataclasses.replace(layout, lines=[
                dataclasses.replace(line, id=f"l{index:04}")
                for index, line in enumerate(layout.lines, 1)
            ])
        binary = self.binarize(im) if any(mode == "1" for mode, _ in self.recognizers) else None
        readings = [list(predict(binary if mode == "1" else im, layout))
                    for mode, predict in self.recognizers]
        ids = [line.id for line in layout.lines]
        if any([line.id for line in result] != ids for result in readings):
            raise ValueError("Recognition did not preserve the segmented line IDs")
        primary = readings[0]
        alternative = readings[1] if len(readings) > 1 else [None] * len(primary)
        lines = [line_report(a, b, cutoff) for a, b in zip(primary, alternative, strict=True)]
        if geometry_repairs:
            for line in lines:
                line['review'].append('layout_repair')
        draft = dataclasses.replace(layout, imagename=filename, lines=primary)
        return self.serialize(draft, image_size=im.size, template="pagexml"), lines


def run_page(row, output, config, recognize):
    source = row["image"]
    raw = source.read_bytes()
    sha = hashlib.sha256(raw).hexdigest()
    if row.get("sha256") and row["sha256"].lower() != sha:
        raise ValueError("Source image failed its SHA-256 pin")
    reviewed = row.get("layout_xml")
    provenance = {k: v for k, v in row.items() if k not in ("image", "layout_xml")}
    provenance["image"] = source.name
    provenance["sha256"] = sha
    if reviewed:
        provenance["layout_xml"] = {"file": reviewed.name, "sha256": digest(reviewed)}
    destination = output / row["id"]
    # Only one process can publish this page. Incomplete work stays outside the page directory.
    with (output / f".{row['id']}.lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        if destination.exists():
            saved = json.loads((destination / "report.json").read_bytes())
            if saved["source"] != provenance or saved["config"] != config:
                raise ValueError("Cached page has different inputs. Use another output directory")
            if (digest(destination / "page.xml") != saved["page_sha256"]
                    or digest(destination / source.name) != sha):
                raise ValueError("Cached image or PAGE XML failed its SHA-256 pin")
            return "cached"
        xml, lines = recognize(raw, source.name, config["review_confidence"], reviewed)
        with tempfile.TemporaryDirectory(dir=output, prefix=".working-") as tmp:
            staged = Path(tmp) / "page"
            staged.mkdir()
            (staged / source.name).symlink_to(os.path.relpath(source.resolve(), destination.resolve()))
            page_xml = staged / "page.xml"
            page_xml.write_text(xml, encoding="utf-8")
            report = {"source": provenance, "config": config, "page_sha256": digest(page_xml),
                      "lines": lines, "status": "draft"}
            (staged / "report.json").write_text(json.dumps(report, ensure_ascii=False, indent=2),
                                                encoding="utf-8")
            staged.rename(destination)
        return f"{len(lines)} lines, {sum(bool(line['review']) for line in lines)} flagged"


def bounded_polygon_box(points, width, height):
    """Return a clamped (left, top, right, bottom) Pillow crop box for a line polygon."""
    pts = list(points)
    if len(pts) < 3 or width <= 0 or height <= 0:
        raise ValueError("Empty or invalid line polygon")
    xs, ys = zip(*pts)
    left = max(0, int(min(xs)))
    top = max(0, int(min(ys)))
    right = min(width, int(max(xs)) + 1)
    bottom = min(height, int(max(ys)) + 1)
    if right <= left or bottom <= top:
        raise ValueError("Out-of-bounds line polygon")
    return left, top, right, bottom


def vision_proposals(rows, out, budget, model, env_files):
    """Spend a bounded number of image requests on flagged lines."""
    from historical_ocr import chat_completion, extract_json_object, resolve_api_key
    from PIL import Image, ImageDraw

    api_key = None
    for row in rows:
        with (out / f".{row['id']}.lock").open("a") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            page = out / row["id"]
            report_path = page / "report.json"
            report_hash = digest(report_path)
            report = json.loads(report_path.read_bytes())
            proposals = page / "vision"
            proposals.mkdir(exist_ok=True)
            with Image.open(page / report["source"]["image"]) as image:
                for line in report["lines"]:
                    if not line["review"]:
                        continue
                    dest = proposals / f"{line['id']}.json"
                    if dest.exists():
                        saved = json.loads(dest.read_bytes())
                        if saved.get("report_sha256") != report_hash or saved.get("model") != model:
                            raise ValueError(f"{dest}: proposal inputs changed")
                        continue
                    if budget == 0:
                        return
                    left, top, right, bottom = bounded_polygon_box(
                        line.get("polygon") or (), image.width, image.height
                    )
                    points = line["polygon"]
                    crop = image.crop((left, top, right, bottom)).convert("RGB")
                    mask = Image.new("L", crop.size)
                    ImageDraw.Draw(mask).polygon([(x - left, y - top) for x, y in points], fill=255)
                    crop = Image.composite(crop, Image.new("RGB", crop.size, "white"), mask)
                    encoded = io.BytesIO()
                    crop.save(encoded, format="PNG")
                    img_url = "data:image/png;base64," + base64.b64encode(encoded.getvalue()).decode("ascii")
                    prompt = (
                        "Read the single Hebrew manuscript line in this image. Correct the OCR "
                        "only where the ink supports a change. Use logical Unicode order, keep "
                        "spelling and abbreviations, and never fill missing text from context. "
                        "Return JSON with text (one line, use [?] for unreadable letters) and "
                        "unclear (boolean). OCR candidates: "
                        + json.dumps([line["text"], line["alternative"]], ensure_ascii=False)
                    )
                    if api_key is None:
                        api_key = resolve_api_key(env_files, ["OPENROUTER_API_KEY4", "OPENROUTER_API_KEY"])
                    budget -= 1
                    text, meta = chat_completion(
                        model, [{"type": "text", "text": prompt},
                                {"type": "image_url", "image_url": {"url": img_url}}],
                        api_key, reasoning_effort="none", max_tokens=1024, timeout=90,
                    )
                    proposal = extract_json_object(text)
                    reading = proposal.get("text")
                    if (not isinstance(reading, str) or not reading.strip() or len(reading.splitlines()) != 1
                            or not isinstance(proposal.get("unclear"), bool)):
                        raise ValueError(f"{row['id']}/{line['id']}: invalid vision proposal")
                    receipt = {"report_sha256": report_hash, "model": model, "line": line["id"],
                               "text": reading, "unclear": proposal["unclear"], "metadata": meta}
                    with tempfile.TemporaryDirectory(dir=proposals) as tmp:
                        staged = Path(tmp) / "proposal.json"
                        staged.write_text(json.dumps(receipt, ensure_ascii=False, indent=2), encoding="utf-8")
                        staged.replace(dest)
                    print(f"{row['id']}/{line['id']}  vision proposal", flush=True)


def main():
    from historical_ocr import DEFAULT_REVIEW_MODEL

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("manifest", type=Path)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--model", type=Path, required=True)
    parser.add_argument("--compare", type=Path)
    parser.add_argument("--layout", type=Path, help="Kraken baseline model for pages without layout_xml")
    parser.add_argument("--device", default="cpu")
    parser.add_argument("--threads", type=int, default=2)
    parser.add_argument("--direction", choices=("ltr", "rtl"), default="rtl")
    parser.add_argument("--review-confidence", type=float, default=0.8)
    parser.add_argument("--start", type=int, default=1, help="1-based position in manifest order")
    parser.add_argument("--limit", type=int, help="maximum number of pages in this shard")
    parser.add_argument("--vision-lines", type=int, default=0,
                        help="send up to this many flagged line crops to OpenRouter")
    parser.add_argument("--vision-model", default=DEFAULT_REVIEW_MODEL)
    parser.add_argument("--env-file", type=Path, action="append", default=[])
    args = parser.parse_args()
    if (args.start < 1 or args.threads < 1 or args.limit is not None and args.limit < 1
            or not 0 <= args.review_confidence <= 1 or args.vision_lines < 0):
        parser.error("Use positive positions, limits and thread counts, and confidence in [0,1]")
    rows = page_map(args.manifest)
    rows = rows[args.start - 1:][:args.limit]
    if not rows:
        parser.error("No pages in the selected shard")
    if not args.layout and any(not row.get("layout_xml") for row in rows):
        parser.error("Pages without reviewed layout_xml need a --layout model")
    recognition_models = [args.model] + ([args.compare] if args.compare else [])
    config = {
        "schema_version": 1,
        "kraken": importlib.metadata.version("kraken"),
        "torch": importlib.metadata.version("torch"),
        "execution": {"device": args.device, "threads": args.threads},
        "layout": {"file": args.layout.name, "sha256": digest(args.layout)} if args.layout else None,
        "models": [{"file": p.name, "sha256": digest(p)} for p in recognition_models],
        "review_confidence": args.review_confidence,
    }
    if args.direction != "rtl":
        config["direction"] = args.direction
    args.out.mkdir(parents=True, exist_ok=True)
    engine = None

    def recognize(raw, filename, cutoff, layout_xml):
        nonlocal engine
        if engine is None:
            engine = Kraken(recognition_models, args.layout, args.device, args.threads, args.direction)
        return engine.recognize(raw, filename, cutoff, layout_xml)

    failures = 0
    for row in rows:
        try:
            result = run_page(row, args.out, config, recognize)
            print(f"{row['id']}  {result}", flush=True)
        except Exception as error:
            failures += 1
            print(f"{row['id']}  FAILED  {error}", flush=True)
    if not failures and args.vision_lines:
        try:
            vision_proposals(rows, args.out, args.vision_lines, args.vision_model, args.env_file)
        except (OSError, ValueError, RuntimeError) as error:
            print(f"Vision review failed  {error}", flush=True)
            return 1
    return int(bool(failures))


if __name__ == "__main__":
    raise SystemExit(main())
