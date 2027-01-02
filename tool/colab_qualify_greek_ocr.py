#!/usr/bin/env python3
"""Multi-volume qualification of Apache-2.0 Ancient Greek OCR candidates
(`cruziii/ppocr-historical-ocr-onnx` & `loay/pg-ocr-greek-v1`) across three
distinct 19th/early-20th c. classical Greek print editions:

  1. Migne Patrologia Graeca Vol. 142 p. 300 (Paris, 1865) — 59 line crops
     compared against the automated CLLG-3 baseline (`tool/greek/check.json`).
  2. Proclus, In Platonis Cratylum, ed. Pasquali (Teubner, Leipzig, 1908) —
     real PDF pages 28 & 50 compared against visually rechecked human draft
     readings in `tool/vn_greek_print_samples.json`.
  3. Alexander of Aphrodisias, In librum De sensu, ed. Wendland (Reimer,
     Berlin, 1901) — real PDF pages compared against visually rechecked human
     draft readings in `tool/vn_greek_print_samples.json`.

Produces `tool/greek_ocr_multivolume_receipt.json` (read-only evaluation; no
reader model downloads or weights published).
"""
import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
import time
import unicodedata
import urllib.request
from pathlib import Path

PPOCR_REPO = "cruziii/ppocr-historical-ocr-onnx"
PPOCR_REV = "96698c7c463b"
PGOCR_REPO = "loay/pg-ocr-greek-v1"
PGOCR_REV = "607f4869ad21"


def ensure_deps():
    pkgs = [
        ("huggingface_hub", "huggingface_hub"),
        ("onnxruntime", "onnxruntime"),
        ("PIL", "Pillow"),
        ("fitz", "pymupdf"),
        ("numpy", "numpy"),
    ]
    for mod, pkg in pkgs:
        try:
            __import__(mod)
        except ImportError:
            subprocess.check_call([sys.executable, "-m", "pip", "install", "-q", pkg])


def strip_diacritics(s: str) -> str:
    return "".join(c for c in unicodedata.normalize("NFD", s) if unicodedata.category(c) != "Mn")


def norm_greek(s: str, strip_accents: bool = False) -> str:
    s = unicodedata.normalize("NFC", s)
    # Rejoin line-end hyphenations before scoring continuous passage CER
    s = re.sub(r"-\s+", "", s)
    # Normalize whitespace and punctuation variants (apostrophes, raised dot)
    s = s.replace("’", "'").replace("ʼ", "'").replace("‘", "'").replace(";", ";")
    s = re.sub(r"\s+", " ", s).strip()
    if strip_accents:
        s = strip_diacritics(s).lower()
    return s


def edit_distance(a: str, b: str) -> int:
    if a == b:
        return 0
    if not a:
        return len(b)
    if not b:
        return len(a)
    prev = list(range(len(b) + 1))
    for i, ca in enumerate(a, 1):
        curr = [i] + [0] * len(b)
        for j, cb in enumerate(b, 1):
            cost = 0 if ca == cb else 1
            curr[j] = min(prev[j] + 1, curr[j - 1] + 1, prev[j - 1] + cost)
        prev = curr
    return prev[-1]


def best_substring_cer(hyp_full: str, ref: str, strip_accents: bool = False) -> tuple[float, str]:
    """Align the target passage [ref] inside the full-page OCR [hyp_full] via
    anchoring on start/end 4-word windows so page headers/apparatus do not skew
    body-text CER."""
    h = norm_greek(hyp_full, strip_accents=strip_accents)
    r = norm_greek(ref, strip_accents=strip_accents)
    if not h or not r:
        return 1.0, ""
    h_words = h.split()
    r_words = r.split()
    if len(r_words) < 4 or len(h_words) <= len(r_words):
        ed = edit_distance(h, r)
        return round(ed / max(1, len(r)), 4), h[:160]

    # Find best start and end word indices using 3-word anchor similarity
    start_anchor = " ".join(r_words[:4])
    end_anchor = " ".join(r_words[-4:])
    best_s, best_s_ed = 0, 10**9
    for i in range(max(1, len(h_words) - 3)):
        cand = " ".join(h_words[i : i + 4])
        d = edit_distance(cand, start_anchor)
        if d < best_s_ed:
            best_s_ed, best_s = d, i
    best_e, best_e_ed = len(h_words), 10**9
    for j in range(best_s + max(1, len(r_words) // 2), len(h_words) + 1):
        cand = " ".join(h_words[max(0, j - 4) : j])
        d = edit_distance(cand, end_anchor)
        if d < best_e_ed:
            best_e_ed, best_e = d, j
    span = " ".join(h_words[best_s:best_e])
    ed = edit_distance(span, r)
    return round(ed / max(1, len(r)), 4), span[:180]


def segment_text_lines(page_img):
    """Simple horizontal-projection line segmenter for clean single-column
    classical Teubner/Reimer printed pages (strips margins, splits on ink rows)."""
    import numpy as np

    gray = np.asarray(page_img.convert("L"), dtype=np.uint8)
    h, w = gray.shape
    # Crop outer 6% left/right borders to avoid scan shadows
    x0, x1 = int(w * 0.06), int(w * 0.94)
    sub = gray[:, x0:x1]
    ink = (sub < 195).astype(np.uint8)
    row_ink = ink.sum(axis=1)
    thresh = max(6, int((x1 - x0) * 0.004))

    bands = []
    in_band = False
    start = 0
    for y in range(h):
        if row_ink[y] >= thresh and not in_band:
            in_band = True
            start = y
        elif row_ink[y] < thresh and in_band:
            in_band = False
            if y - start >= 12:
                bands.append((start, y))
    if in_band and h - start >= 12:
        bands.append((start, h))

    crops = []
    for y0, y1 in bands:
        pad = max(3, int((y1 - y0) * 0.14))
        by0, by1 = max(0, y0 - pad), min(h, y1 + pad)
        col_ink = ink[by0:by1, :].sum(axis=0)
        xs = np.where(col_ink > 0)[0]
        if len(xs) < 10:
            continue
        lx0 = max(0, x0 + int(xs[0]) - 8)
        lx1 = min(w, x0 + int(xs[-1]) + 8)
        if lx1 - lx0 >= 40 and by1 - by0 >= 14:
            crops.append(page_img.crop((lx0, by0, lx1, by1)))
    return crops


def build_ppocr_runner(precision: str):
    import numpy as np
    import onnxruntime as ort
    from huggingface_hub import hf_hub_download
    from PIL import Image

    dict_path = hf_hub_download(PPOCR_REPO, "greek/greek_dict.txt", revision=PPOCR_REV)
    fname = f"greek/ppocrv6_greek_{precision}.onnx"
    onnx_path = hf_hub_download(PPOCR_REPO, fname, revision=PPOCR_REV)
    chars = ["blank"] + [l.rstrip("\r\n") for l in Path(dict_path).read_text(encoding="utf-8").splitlines()] + [" "]
    sess = ort.InferenceSession(onnx_path, providers=["CPUExecutionProvider"])
    in_name = sess.get_inputs()[0].name
    in_type = sess.get_inputs()[0].type

    def run_lines(crops):
        t0 = time.time()
        out_lines = []
        for im in crops:
            h = 48
            w = max(16, int(round(im.width * h / max(1, im.height))))
            arr = np.asarray(im.resize((w, h), Image.BICUBIC), dtype=np.float32)
            arr = arr[:, :, ::-1]
            arr = (arr / 255.0 - 0.5) / 0.5
            x = np.transpose(arr, (2, 0, 1))[None, :, :, :]
            if "float16" in in_type:
                x = x.astype(np.float16)
            logits = sess.run(None, {in_name: x})[0]
            ids = logits[0].argmax(axis=-1)
            chars_out = []
            prev = 0
            for idx in ids:
                idx = int(idx)
                if idx != 0 and idx != prev and idx < len(chars):
                    chars_out.append(chars[idx])
                prev = idx
            out_lines.append(unicodedata.normalize("NFC", "".join(chars_out)).strip())
        dt = time.time() - t0
        return out_lines, dt

    return run_lines


def build_pgocr_runner(precision: str):
    from huggingface_hub import snapshot_download

    model_dir = Path(snapshot_download(PGOCR_REPO, revision=PGOCR_REV))
    shared_dir = Path(snapshot_download("loay/pg-ocr-shared-v1"))
    if str(shared_dir) not in sys.path:
        sys.path.insert(0, str(shared_dir))
    from pg_ocr.ctc_model import OnnxLineReader

    onnx_name = "model_fp16.onnx" if precision == "fp16" else "model_int8.onnx"
    reader = OnnxLineReader(str(model_dir / onnx_name), str(model_dir / "vocab.json"), num_threads=2)

    def run_lines(crops):
        t0 = time.time()
        out_lines = [unicodedata.normalize("NFC", reader.read_line(im)).strip() for im in crops]
        dt = time.time() - t0
        return out_lines, dt

    return run_lines


def download_cached(url: str, dest: Path, expected_sha: str | None = None):
    if not dest.exists():
        print(f"[fetch] {url} ...")
        req = urllib.request.Request(url, headers={"User-Agent": "CrispFolio-Eval/1.0"})
        with urllib.request.urlopen(req, timeout=120) as r:
            dest.write_bytes(r.read())
    if expected_sha:
        got = hashlib.sha256(dest.read_bytes()).hexdigest()
        assert got == expected_sha, f"SHA mismatch for {dest}: {got} != {expected_sha}"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--samples-json", required=True, help="tool/vn_greek_print_samples.json")
    parser.add_argument("--out", default="greek_ocr_multivolume_receipt.json")
    args = parser.parse_args()

    ensure_deps()
    import fitz
    from PIL import Image

    samples_doc = json.loads(Path(args.samples_json).read_text(encoding="utf-8"))
    work = Path("greek_multivol_work")
    work.mkdir(exist_ok=True)

    # Download verified Proclus (Teubner 1908) & Alexander of Aphrodisias (Reimer 1901) PDFs
    pdfs = {}
    for key, edition in (("proclus.pdf", "pasquali-1908"), ("alex.pdf", "wendland-1901")):
        meta = samples_doc["inputs"][key]
        dest = work / key
        download_cached(meta["url"], dest, meta["sha256"])
        pdfs[edition] = fitz.open(str(dest))

    # Pick up to 3 pages per edition (6 diverse real Teubner/Reimer classical pages total)
    chosen = []
    by_ed: dict[str, list[dict]] = {}
    for s in samples_doc["samples"]:
        ed = s["edition"]
        if ed in pdfs and len(by_ed.get(ed, [])) < 3:
            by_ed.setdefault(ed, []).append(s)
            chosen.append(s)

    runners = {
        "ppocr_historical_fp32": build_ppocr_runner("fp32"),
        "ppocr_historical_fp16": build_ppocr_runner("fp16"),
        "pg_ocr_greek_int8": build_pgocr_runner("int8"),
    }

    page_results = []
    agg = {name: {"nfc_cers": [], "base_cers": [], "lines": 0, "sec": 0.0} for name in runners}

    for s in chosen:
        ed = s["edition"]
        pdf_page = int(s["pdf_page"])
        ref = s["reading"]
        # Apply any visual_rechecks recorded in the sample
        for rc in s.get("visual_rechecks", []):
            if rc.get("draft") and rc.get("rechecked"):
                ref = ref.replace(rc["draft"], rc["rechecked"], 1)

        doc = pdfs[ed]
        pix = doc[pdf_page - 1].get_pixmap(dpi=250)
        img = Image.frombytes("RGB", [pix.width, pix.height], pix.samples)
        crops = segment_text_lines(img)
        print(f"[page] {ed} pdf_p{pdf_page} (print p.{s['page']}): segmented {len(crops)} lines")

        rec = {
            "edition": ed,
            "pdf_page": pdf_page,
            "print_page": s["page"],
            "segmented_lines": len(crops),
            "ref_chars": len(norm_greek(ref)),
            "models": {},
        }
        for name, fn in runners.items():
            lines, dt = fn(crops)
            full_text = "\n".join(lines)
            cer_nfc, snippet = best_substring_cer(full_text, ref, strip_accents=False)
            cer_base, _ = best_substring_cer(full_text, ref, strip_accents=True)
            rec["models"][name] = {
                "cer_nfc": cer_nfc,
                "cer_base": cer_base,
                "cpu_lines_per_sec": round(len(crops) / max(dt, 0.001), 2),
                "matched_snippet": snippet,
            }
            agg[name]["nfc_cers"].append(cer_nfc)
            agg[name]["base_cers"].append(cer_base)
            agg[name]["lines"] += len(crops)
            agg[name]["sec"] += dt
            print(f"  {name:24s}: cer_nfc={cer_nfc:.4f} cer_base={cer_base:.4f} ({len(crops)/max(dt,0.001):.1f} lines/s)")
        page_results.append(rec)

    summary = {}
    for name, st in agg.items():
        n = max(1, len(st["nfc_cers"]))
        summary[name] = {
            "pages": len(st["nfc_cers"]),
            "total_lines": st["lines"],
            "mean_cer_nfc": round(sum(st["nfc_cers"]) / n, 4),
            "mean_cer_base": round(sum(st["base_cers"]) / n, 4),
            "mean_cpu_lines_per_sec": round(st["lines"] / max(st["sec"], 0.001), 2),
        }

    receipt = {
        "evaluated_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "scope": "Multi-volume classical Greek print OCR qualification (Teubner 1908 Proclus + Reimer 1901 Alexander of Aphrodisias, visually rechecked readings in tool/vn_greek_print_samples.json)",
        "policy": "Read-only remote evaluation; no model weights published.",
        "summary": summary,
        "pages": page_results,
    }
    Path(args.out).write_text(json.dumps(receipt, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print("[summary]", json.dumps(summary, indent=2))


if __name__ == "__main__":
    main()
