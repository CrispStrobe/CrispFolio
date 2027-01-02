#!/usr/bin/env python3
"""Remote compute evaluation of Ancient Greek models against documented
scholarly references (`docs/ANCIENT_GREEK_MODELS.md`, `PLAN.md` item 4).

Evaluates two open verification lanes without publishing any new reader weights:
  1. Word alignment: `open-greek/dragoman` (CC-BY-4.0, pinned rev d99cc149eb0c)
     vs `intfloat/multilingual-e5-small` (MIT) on pinned Ugarit
     `Alignment-Gold-Standards` (rev 71ecd92479ae, CC-BY-SA-4.0) across
     grc-en, grc-la, and grc-pt, including FP32 vs Q8_0 intermediate checks
     prior to quantization.
  2. Printed polytonic Greek OCR on real Patrologia Graeca scans:
     `cruziii/ppocr-historical-ocr-onnx` (Apache-2.0, FP32 vs FP16 intermediates)
     and `loay/pg-ocr-greek-v1` (Apache-2.0, FP16 vs INT8) on the 59 real line
     crops of PG Vol. 142 p. 300 (`tool/greek/check.json`) compared against the
     documented CLLG-3 reference transcription.

Holds:
  - MMS Ancient Greek voices are held for human listening checks (not scored here).
  - 12B translation model (`pyaegean-grc-gemma4-12b-gguf`) is explicitly deferred.
"""
import argparse
import difflib
import hashlib
import json
import math
import os
import subprocess
import sys
import time
import unicodedata
import urllib.request
from pathlib import Path

UGARIT_REPO = "https://github.com/UgaritAlignment/Alignment-Gold-Standards"
UGARIT_REV = "71ecd92479ae7025a6d3a3b340edf14ffe148281"
UGARIT_LICENSE = (20132, "f68d5a3f2bcfd9d310380132048d079898d0b67c7e457bfc3ee60397b6a3c8bd")
UGARIT_SUITES = [
    ("eng", "en", 167981, "20f274234b87e05aa04b43f3f7f4a3069e24d792856bfd01f0c5cc5622e2ce45", 274, 6036, 1388),
    ("lat", "la", 51376, "281ba6e9b0e49d08c21d0b3b303b76c700dda9f8c098579521395a102a362978", 100, 1380, 213),
    ("por", "pt", 98184, "0bf5c871f19f520efe92195f29760a7f91ea5377ed31c5a11352bd1a9d49c595", 183, 3028, 864),
]
DRAGOMAN_REPO = "open-greek/dragoman"
DRAGOMAN_REV = "d99cc149eb0ca45ab5f6fd7ab715acaa4efe816f"
PPOCR_REPO = "cruziii/ppocr-historical-ocr-onnx"
PPOCR_REV = "96698c7c463b"
PGOCR_REPO = "loay/pg-ocr-greek-v1"
PGOCR_REV = "607f4869ad21"


def ensure_deps():
    pkgs = ["huggingface_hub", "onnxruntime", "Pillow", "transformers", "safetensors"]
    for pkg in pkgs:
        mod = "PIL" if pkg == "Pillow" else pkg
        try:
            __import__(mod)
        except ImportError:
            subprocess.check_call([sys.executable, "-m", "pip", "install", "-q", pkg])


def sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def strip_diacritics(s: str) -> str:
    return "".join(c for c in unicodedata.normalize("NFD", s) if unicodedata.category(c) != "Mn")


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


# ---------------- Lane 1: Dragoman on Ugarit Alignment Gold Standards ----------------

def fetch_ugarit(work_dir: Path) -> dict[str, list[dict]]:
    import re

    u_dir = work_dir / "ugarit"
    if not u_dir.exists():
        subprocess.check_call(["git", "clone", "--quiet", UGARIT_REPO, str(u_dir)])
        subprocess.check_call(["git", "-C", str(u_dir), "checkout", "--quiet", UGARIT_REV])
    lic_bytes = (u_dir / "LICENSE-CC-BY-SA.md").read_bytes()
    assert len(lic_bytes) == UGARIT_LICENSE[0], f"Unexpected licence byte length: {len(lic_bytes)}"
    assert sha256_bytes(lic_bytes) == UGARIT_LICENSE[1]

    link_re = re.compile(r"^(0|[1-9][0-9]*)-(0|[1-9][0-9]*)([SP])$")
    suites = {}
    for u_lang, r_lang, exp_bytes, exp_sha, exp_rows, exp_sure, exp_poss in UGARIT_SUITES:
        p = u_dir / f"grc-{u_lang}" / f"grc-{u_lang}-goldstandards.json"
        raw = p.read_bytes()
        assert len(raw) == exp_bytes, f"grc-{u_lang} bytes {len(raw)} != {exp_bytes}"
        assert sha256_bytes(raw) == exp_sha, f"grc-{u_lang} sha mismatch"
        rows = json.loads(raw.decode("utf-8"))
        parsed = []
        tot_sure = 0
        tot_poss = 0
        for r in rows:
            src = r["grc"].split()
            tgt = r[u_lang].split()
            sure = set()
            poss_only = set()
            for tok in r["alignment"].split():
                m = link_re.match(tok)
                assert m, f"Malformed link: {tok}"
                pair = (int(m.group(1)), int(m.group(2)))
                if m.group(3) == "S":
                    sure.add(pair)
                else:
                    poss_only.add(pair)
            tot_sure += len(sure)
            tot_poss += len(poss_only)
            parsed.append({
                "source": src,
                "target": tgt,
                "sure": sure,
                "possible": sure | poss_only,
            })
        assert len(parsed) == exp_rows, f"grc-{u_lang} rows {len(parsed)} != {exp_rows}"
        assert tot_sure == exp_sure, f"grc-{u_lang} sure {tot_sure} != {exp_sure}"
        assert tot_poss == exp_poss, f"grc-{u_lang} possible {tot_poss} != {exp_poss}"
        suites[r_lang] = parsed
        print(f"[ugarit] grc-{u_lang} (grc-{r_lang}): {len(parsed)} rows, {tot_sure} sure, {tot_poss} possible, sha256={exp_sha[:12]}...")
    return suites


def grouped_split(rows: list[dict]):
    """Deterministic duplicate-grouped 30/70 dev/test split (disjoint by source sentence)."""
    groups: dict[str, list[int]] = {}
    for idx, r in enumerate(rows):
        key = " ".join(r["source"]).lower()
        groups.setdefault(key, []).append(idx)
    dev, test = [], []
    for g_idx, key in enumerate(sorted(groups.keys())):
        if g_idx % 10 < 3:
            dev.extend(groups[key])
        else:
            test.extend(groups[key])
    return [rows[i] for i in sorted(dev)], [rows[i] for i in sorted(test)]


def simulate_q8_0_tensor(t):
    import torch
    flat = t.detach().float().reshape(-1)
    pad = (-flat.numel()) % 32
    if pad:
        flat = torch.cat([flat, torch.zeros(pad, dtype=flat.dtype, device=flat.device)])
    blocks = flat.reshape(-1, 32)
    scales = blocks.abs().amax(dim=1, keepdim=True) / 127.0
    scales_safe = torch.where(scales == 0, torch.ones_like(scales), scales)
    q = torch.clamp(torch.round(blocks / scales_safe), -127, 127)
    deq = (q * scales).reshape(-1)
    if pad:
        deq = deq[:-pad]
    return deq.reshape(t.shape)


def word_vectors(model, tokenizer, words: list[str], layer_idx: int, device: str):
    import torch
    import torch.nn.functional as F

    enc = tokenizer(
        words,
        is_split_into_words=True,
        return_tensors="pt",
        truncation=True,
        max_length=256,
    )
    word_ids = enc.word_ids(batch_index=0)
    enc = {k: v.to(device) for k, v in enc.items()}
    with torch.inference_mode():
        out = model(**enc, output_hidden_states=True)
        h = out.hidden_states[layer_idx][0]  # (seq_len, dim)
    dim = h.shape[-1]
    vecs = torch.zeros((len(words), dim), dtype=torch.float32, device=device)
    counts = torch.zeros((len(words), 1), dtype=torch.float32, device=device)
    for tok_i, w_i in enumerate(word_ids):
        if w_i is not None and 0 <= w_i < len(words):
            vecs[w_i] += h[tok_i].float()
            counts[w_i] += 1.0
    counts = counts.clamp(min=1.0)
    return vecs / counts


def score_alignment(preds_list: list[set[tuple[int, int]]], gold: list[dict]) -> dict:
    a_cap_s = 0
    a_cap_p = 0
    total_a = 0
    total_s = 0
    for pred, row in zip(preds_list, gold):
        a_cap_s += len(pred & row["sure"])
        a_cap_p += len(pred & row["possible"])
        total_a += len(pred)
        total_s += len(row["sure"])
    prec = a_cap_p / total_a if total_a else 0.0
    rec = a_cap_s / total_s if total_s else 0.0
    f1 = (2 * prec * rec / (prec + rec)) if (prec + rec) else 0.0
    aer = 1.0 - (a_cap_p + a_cap_s) / (total_a + total_s) if (total_a + total_s) else 1.0
    return {
        "precision": round(prec, 4),
        "recall": round(rec, 4),
        "f1": round(f1, 4),
        "aer": round(aer, 4),
        "predictions": total_a,
        "gold_sure": total_s,
    }


def eval_aligner_model(repo: str, rev: str, layer_idx: int, suites: dict, device: str, check_q8: bool = False):
    import copy
    import torch
    from transformers import AutoModel, AutoTokenizer

    print(f"[align] loading {repo}@{rev} (layer={layer_idx}) ...")
    tok = AutoTokenizer.from_pretrained(repo, revision=rev, use_fast=True)
    model = AutoModel.from_pretrained(repo, revision=rev).to(device).eval()

    interm_report = None
    q8_model = None
    if check_q8:
        # Compare FP32 vs Q8_0 intermediate layer-8 activations BEFORE reporting quantized metrics
        q8_model = copy.deepcopy(model)
        with torch.no_grad():
            for name, p in q8_model.named_parameters():
                if p.ndim >= 2:
                    p.copy_(simulate_q8_0_tensor(p))
        probe_rows = suites["en"][:20]
        max_abs_diffs = []
        cosines = []
        for r in probe_rows:
            v_fp32 = word_vectors(model, tok, r["source"], layer_idx, device)
            v_q8 = word_vectors(q8_model, tok, r["source"], layer_idx, device)
            max_abs_diffs.append(float((v_fp32 - v_q8).abs().max().item()))
            n32 = torch.nn.functional.normalize(v_fp32, p=2, dim=-1)
            n8 = torch.nn.functional.normalize(v_q8, p=2, dim=-1)
            cosines.append(float((n32 * n8).sum(dim=-1).mean().item()))
        interm_report = {
            "probe_sentences": len(probe_rows),
            "layer": layer_idx,
            "max_abs_diff_max": round(max(max_abs_diffs), 6),
            "max_abs_diff_mean": round(sum(max_abs_diffs) / len(max_abs_diffs), 6),
            "mean_token_cosine": round(sum(cosines) / len(cosines), 6),
        }
        print(f"[align] {repo} FP32 vs Q8_0 intermediate check: {interm_report}")

    def run_variant(m, variant_name: str):
        thresholds = [0.05, 0.10, 0.15, 0.20, 0.25, 0.30, 0.35, 0.40, 0.50]
        pair_out = {}
        for lang, rows in suites.items():
            dev, test = grouped_split(rows)

            def matrices(split):
                mats = []
                for r in split:
                    sv = word_vectors(m, tok, r["source"], layer_idx, device)
                    tv = word_vectors(m, tok, r["target"], layer_idx, device)
                    sim = sv @ tv.T
                    fwd = torch.softmax(sim, dim=1)
                    bwd = torch.softmax(sim, dim=0)
                    mats.append((fwd.cpu(), bwd.cpu(), (fwd * bwd).cpu()))
                return mats

            dev_mats = matrices(dev)
            test_mats = matrices(test)

            # Tune method + threshold strictly on dev split
            best_cfg = None
            best_dev_aer = 2.0
            for method in ("softmax_inter", "softmax_prod"):
                for thr in thresholds:
                    preds = []
                    for fwd, bwd, prod in dev_mats:
                        if method == "softmax_inter":
                            mask = (fwd >= thr) & (bwd >= thr)
                        else:
                            mask = prod >= thr
                        idx_pairs = set(map(tuple, mask.nonzero(as_tuple=False).tolist()))
                        preds.append(idx_pairs)
                    sc = score_alignment(preds, dev)
                    if sc["predictions"] >= 30 and sc["aer"] < best_dev_aer:
                        best_dev_aer = sc["aer"]
                        best_cfg = (method, thr, sc)

            method, thr, dev_sc = best_cfg
            test_preds = []
            for fwd, bwd, prod in test_mats:
                mask = ((fwd >= thr) & (bwd >= thr)) if method == "softmax_inter" else (prod >= thr)
                test_preds.append(set(map(tuple, mask.nonzero(as_tuple=False).tolist())))
            test_sc = score_alignment(test_preds, test)
            pair_out[f"grc-{lang}"] = {
                "dev_rows": len(dev),
                "test_rows": len(test),
                "selected_method": method,
                "selected_threshold": thr,
                "dev": dev_sc,
                "test": test_sc,
            }
            print(
                f"[align] {repo} ({variant_name}) grc-{lang}: "
                f"method={method}@{thr} test AER={test_sc['aer']} F1={test_sc['f1']} "
                f"(P={test_sc['precision']} R={test_sc['recall']})"
            )
        return pair_out

    res = {
        "repo": repo,
        "revision": rev,
        "layer": layer_idx,
        "fp32": run_variant(model, "fp32"),
    }
    if q8_model is not None:
        res["fp32_vs_q8_0_intermediates"] = interm_report
        res["q8_0_simulated"] = run_variant(q8_model, "q8_0")
    return res


# ---------------- Lane 2: Ancient Greek OCR on real PG 142 p. 300 scan ----------------

def load_pg142_crops(check_json_path: Path, work_dir: Path):
    from PIL import Image

    check = json.loads(check_json_path.read_text(encoding="utf-8"))
    scan = check["scan"]
    page = check["page"]
    img_path = work_dir / f"{scan}_n{page}_w2400.jpg"
    if not img_path.exists():
        url = f"https://archive.org/download/{scan}/page/n{page}_w2400.jpg"
        print(f"[ocr] downloading real scan {url} ...")
        req = urllib.request.Request(url, headers={"User-Agent": "CrispFolio-Eval/1.0"})
        with urllib.request.urlopen(req, timeout=60) as r:
            img_path.write_bytes(r.read())
    img = Image.open(img_path).convert("RGB")
    orig_w, orig_h = check["lines"][0], check["lines"][1]
    sx, sy = img.width / orig_w, img.height / orig_h
    crops = []
    for box in check["lines"][2:]:
        l, t, r, b = box
        # Small vertical padding matching line crop practice
        pad_y = max(2, int((b - t) * 0.08))
        crop = img.crop((
            max(0, int(l * sx)),
            max(0, int((t - pad_y) * sy)),
            min(img.width, int(r * sx)),
            min(img.height, int((b + pad_y) * sy)),
        ))
        crops.append(crop)
    refs = check["text"]
    assert len(crops) == len(refs), f"crops={len(crops)} != refs={len(refs)}"
    print(f"[ocr] loaded {len(crops)} real line crops from PG 142 n{page} ({img.width}x{img.height})")
    return crops, refs


def eval_ppocr_greek(crops, refs):
    import numpy as np
    import onnxruntime as ort
    from huggingface_hub import hf_hub_download
    from PIL import Image

    dict_path = hf_hub_download(PPOCR_REPO, "greek/greek_dict.txt", revision=PPOCR_REV)
    fp32_path = hf_hub_download(PPOCR_REPO, "greek/ppocrv6_greek_fp32.onnx", revision=PPOCR_REV)
    fp16_path = hf_hub_download(PPOCR_REPO, "greek/ppocrv6_greek_fp16.onnx", revision=PPOCR_REV)

    chars = ["blank"] + [l.rstrip("\r\n") for l in Path(dict_path).read_text(encoding="utf-8").splitlines()] + [" "]

    def prep(im: Image.Image):
        h = 48
        w = max(16, int(round(im.width * h / max(1, im.height))))
        arr = np.asarray(im.resize((w, h), Image.BICUBIC), dtype=np.float32)
        arr = arr[:, :, ::-1]  # RGB -> BGR
        arr = (arr / 255.0 - 0.5) / 0.5  # [-1, 1]
        arr = np.transpose(arr, (2, 0, 1))[None, :, :, :]
        return arr

    def decode_ctc(logits):
        ids = logits[0].argmax(axis=-1)
        out = []
        prev = 0
        for idx in ids:
            idx = int(idx)
            if idx != 0 and idx != prev and idx < len(chars):
                out.append(chars[idx])
            prev = idx
        return unicodedata.normalize("NFC", "".join(out)).strip()

    sess_fp32 = ort.InferenceSession(fp32_path, providers=["CPUExecutionProvider"])
    sess_fp16 = ort.InferenceSession(fp16_path, providers=["CPUExecutionProvider"])
    in_name32 = sess_fp32.get_inputs()[0].name
    in_name16 = sess_fp16.get_inputs()[0].name
    in_type16 = sess_fp16.get_inputs()[0].type

    fp32_texts, fp16_texts = [], []
    logit_max_diffs = []
    t0 = time.time()
    for im in crops:
        x32 = prep(im)
        o32 = sess_fp32.run(None, {in_name32: x32})[0].astype(np.float32)
        fp32_texts.append(decode_ctc(o32))
    dt32 = time.time() - t0

    t1 = time.time()
    for i, im in enumerate(crops):
        x32 = prep(im)
        x16 = x32.astype(np.float16) if "float16" in in_type16 else x32
        o16 = sess_fp16.run(None, {in_name16: x16})[0].astype(np.float32)
        fp16_texts.append(decode_ctc(o16))
        if i < 15:
            o32 = sess_fp32.run(None, {in_name32: x32})[0].astype(np.float32)
            logit_max_diffs.append(float(np.max(np.abs(o32 - o16))))
    dt16 = time.time() - t1

    def metrics_vs_ref(preds):
        ed_nfc = sum(edit_distance(unicodedata.normalize("NFC", p), unicodedata.normalize("NFC", r)) for p, r in zip(preds, refs))
        tot_nfc = sum(len(unicodedata.normalize("NFC", r)) for r in refs)
        ed_base = sum(edit_distance(strip_diacritics(p), strip_diacritics(r)) for p, r in zip(preds, refs))
        tot_base = sum(len(strip_diacritics(r)) for r in refs)
        return {
            "cer_vs_cllg3_nfc": round(ed_nfc / max(1, tot_nfc), 4),
            "cer_vs_cllg3_base": round(ed_base / max(1, tot_base), 4),
            "sample_lines": preds[:3],
        }

    exact_fp_agree = sum(1 for a, b in zip(fp32_texts, fp16_texts) if a == b)
    res = {
        "repo": PPOCR_REPO,
        "revision": PPOCR_REV,
        "licence": "Apache-2.0",
        "lines": len(crops),
        "fp32_vs_fp16_intermediates": {
            "probe_lines": len(logit_max_diffs),
            "max_abs_logit_diff_max": round(max(logit_max_diffs), 5),
            "exact_line_agreement": f"{exact_fp_agree}/{len(crops)}",
        },
        "fp32": {**metrics_vs_ref(fp32_texts), "cpu_lines_per_sec": round(len(crops) / max(dt32, 0.001), 2)},
        "fp16": {**metrics_vs_ref(fp16_texts), "cpu_lines_per_sec": round(len(crops) / max(dt16, 0.001), 2)},
    }
    print(f"[ocr] PP-OCR Historical Greek: {res['fp32_vs_fp16_intermediates']} fp32={res['fp32']['cer_vs_cllg3_nfc']} fp16={res['fp16']['cer_vs_cllg3_nfc']}")
    return res


def eval_pgocr_greek(crops, refs):
    from huggingface_hub import snapshot_download

    model_dir = Path(snapshot_download(PGOCR_REPO, revision=PGOCR_REV))
    shared_dir = Path(snapshot_download("loay/pg-ocr-shared-v1"))
    sys.path.insert(0, str(shared_dir))
    from pg_ocr.ctc_model import OnnxLineReader

    out = {"repo": PGOCR_REPO, "revision": PGOCR_REV, "licence": "Apache-2.0", "lines": len(crops)}
    preds_by_prec = {}
    for prec, onnx_name in (("fp16", "model_fp16.onnx"), ("int8", "model_int8.onnx")):
        reader = OnnxLineReader(str(model_dir / onnx_name), str(model_dir / "vocab.json"), num_threads=2)
        t0 = time.time()
        preds = []
        for im in crops:
            txt = reader.read_line(im)
            preds.append(unicodedata.normalize("NFC", txt).strip())
        dt = time.time() - t0
        preds_by_prec[prec] = preds
        ed_nfc = sum(edit_distance(p, unicodedata.normalize("NFC", r)) for p, r in zip(preds, refs))
        tot_nfc = sum(len(unicodedata.normalize("NFC", r)) for r in refs)
        ed_base = sum(edit_distance(strip_diacritics(p), strip_diacritics(r)) for p, r in zip(preds, refs))
        tot_base = sum(len(strip_diacritics(r)) for r in refs)
        out[prec] = {
            "cer_vs_cllg3_nfc": round(ed_nfc / max(1, tot_nfc), 4),
            "cer_vs_cllg3_base": round(ed_base / max(1, tot_base), 4),
            "cpu_lines_per_sec": round(len(crops) / max(dt, 0.001), 2),
            "sample_lines": preds[:3],
        }
        print(f"[ocr] PG-OCR Greek ({prec}): cer_nfc={out[prec]['cer_vs_cllg3_nfc']} cer_base={out[prec]['cer_vs_cllg3_base']} speed={out[prec]['cpu_lines_per_sec']}/s")
    agree = sum(1 for a, b in zip(preds_by_prec["fp16"], preds_by_prec["int8"]) if a == b)
    out["fp16_vs_int8_exact_line_agreement"] = f"{agree}/{len(crops)}"
    return out


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--check-json", required=True, help="Path to tool/greek/check.json")
    parser.add_argument("--out", default="ancient_greek_eval_receipt.json")
    args = parser.parse_args()

    ensure_deps()
    import torch

    device = "cuda" if torch.cuda.is_available() else "cpu"
    print(f"[env] device={device}")
    work_dir = Path("greek_eval_work")
    work_dir.mkdir(exist_ok=True)

    receipt = {
        "evaluated_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "device": device,
        "gpu": torch.cuda.get_device_name(0) if device == "cuda" else None,
        "policy_holds": {
            "mms_grc_pronunciation": "Held for informed human listening checks (no synthetic listening scores).",
            "pyaegean_12b_translation": "Explicitly deferred per PLAN.md item 4.",
            "published_weights": "None — read-only remote evaluation receipt only.",
        },
    }

    # Lane 1: Word Alignment (Dragoman vs multilingual-e5-small on Ugarit)
    suites = fetch_ugarit(work_dir)
    receipt["alignment_ugarit"] = {
        "dataset": f"{UGARIT_REPO}/tree/{UGARIT_REV}",
        "licence": "CC-BY-SA-4.0",
        "dragoman": eval_aligner_model(DRAGOMAN_REPO, DRAGOMAN_REV, layer_idx=8, suites=suites, device=device, check_q8=True),
        "e5_small_baseline": eval_aligner_model("intfloat/multilingual-e5-small", "main", layer_idx=-1, suites=suites, device=device, check_q8=False),
    }

    # Lane 2: Real PG 142 p. 300 scan OCR comparison
    crops, refs = load_pg142_crops(Path(args.check_json), work_dir)
    receipt["ocr_pg142_p300"] = {
        "reference": "tool/greek/check.json (CLLG-3 polytonic Greek transcription on PG 142 n300; note CLLG-3 itself is an automated reference, not human-proofread ground truth)",
        "reference_sample_lines": refs[:3],
        "ppocr_historical_greek": eval_ppocr_greek(crops, refs),
    }
    try:
        receipt["ocr_pg142_p300"]["pg_ocr_greek_v1"] = eval_pgocr_greek(crops, refs)
    except Exception as e:
        receipt["ocr_pg142_p300"]["pg_ocr_greek_v1_error"] = str(e)
        print(f"[ocr] PG-OCR Greek error: {e}")

    Path(args.out).write_text(json.dumps(receipt, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"[done] wrote {args.out}")


if __name__ == "__main__":
    main()
