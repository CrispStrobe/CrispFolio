"""PAIR-04: 4-stage hierarchical SOTA stand-off aligner for CrispFolio packs.

Produces compact, digest-pinned gzipped AlignmentExchangeDocument (EVD-02)
files with three coordinated granularities:
  1. paragraph  -> side-by-side & per-passage alignment (preserving native refs + 1:0/0:1 omissions)
  2. sentence   -> per-sentence alignedLines beads (1:1, 1:2, 2:1, 2:2, 1:0, 0:1)
  3. word       -> per-word interlinear & hover links with calibrated confidence (sure vs '?')

Supports:
  - Semitic clitic normalization (ar, jrb, he) + Classical/Modern normalization (grc, la, en, de, fr, es, fa)
  - CrispFolio's 300-concept 11-language Philosophical Terminology Registry as semantic anchors
  - Optional multilingual sentence embeddings (--encoder labse|e5|bge-m3|auto|none)
  - Bidirectional IBM Model 1 + diagonal-prior HMM EM seeded with terminology & cognate priors
  - Strict token-bounds validation against exported Pack token arrays (offset-only, zero text copying)
"""
from __future__ import annotations

import argparse
import gzip
import hashlib
import json
import math
import re
import unicodedata
from collections import defaultdict
from pathlib import Path
from typing import Any

# ---------- Stage 1: Linguistic & Semitic Clitic Normalization ----------

_AR_DIACRITICS = re.compile(r"[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]")
_HE_DIACRITICS = re.compile(r"[\u0591-\u05C7]")
_PUNCT_ONLY = re.compile(r"^[\W_]+$", re.UNICODE)
_NON_WORD = re.compile(r"[^\w\u0590-\u05FF\u0600-\u06FF\u0370-\u03FF\u1F00-\u1FFF]+", re.UNICODE)

_AR_PREFIXES = ("وال", "فال", "بال", "كال", "لل", "ال", "وب", "ول", "فب", "فل", "و", "ف", "ب", "ك", "ل", "س")
_AR_SUFFIXES = ("هما", "هم", "هن", "كم", "كن", "نا", "ها", "ون", "ين", "ات", "ان", "ني", "ه", "ة", "ي")
_HE_PREFIXES = ("וה", "וב", "ול", "וכ", "ומ", "וש", "מה", "שה", "בה", "לה", "כה", "ו", "ה", "ב", "ك", "ל", "מ", "ש")
_HE_SUFFIXES = ("יהם", "יהן", "כם", "כן", "הם", "הן", "ים", "ות", "נו", "ה", "ו", "י")

_RAW_STOPWORDS = {
    "en": {"the", "of", "and", "to", "in", "a", "is", "that", "for", "it", "as", "was", "with", "be", "by", "on", "not", "he", "this", "are", "or", "from", "at", "which", "but", "have", "an", "they", "his", "all", "its", "their", "so", "if", "no", "we", "our", "you", "your", "i", "my", "me", "him", "her", "them", "been", "were", "has", "had", "into", "upon", "than", "then", "also", "more", "some", "any", "such", "may", "can", "will", "would", "should"},
    "de": {"der", "die", "das", "und", "in", "zu", "den", "von", "mit", "ist", "sich", "nicht", "ein", "eine", "dem", "auf", "auch", "es", "als", "für", "er", "sie", "im", "aus", "so", "wie", "oder", "aber", "nach", "bei", "um", "daß", "dass", "sind", "war", "wird", "werden", "nur", "noch", "über", "durch", "einer", "einem", "einen"},
    "gmh": {"der", "die", "diu", "daz", "das", "des", "dem", "den", "und", "unde", "unt", "in", "ze", "zuo", "zu", "von", "mit", "ist", "sich", "niht", "nicht", "ein", "eine", "einem", "einen", "einer", "eines", "uf", "auf", "ouch", "auch", "ez", "es", "als", "alse", "also", "er", "si", "sie", "im", "ime", "ir", "uz", "aus", "so", "wie", "swie", "oder", "aber", "nach", "bi", "umbe", "sint", "was", "wirt", "werdent", "wan", "wand", "wande", "noch", "uber", "durch", "da", "do", "hat", "hant", "sol", "mac", "muoz", "wil", "nu", "daran", "darinne", "darumbe", "hin", "her"},
    "fr": {"le", "la", "les", "de", "du", "des", "et", "en", "un", "une", "que", "qui", "dans", "est", "il", "ce", "ne", "pas", "plus", "par", "sur", "pour", "au", "aux", "avec", "son", "sa", "ses", "se", "ou", "comme", "mais", "cette", "ces", "sont", "ont", "leur", "leurs", "nous", "vous", "ils", "elles"},
    "la": {"et", "in", "est", "non", "ad", "ut", "cum", "per", "de", "ex", "sed", "si", "aut", "vel", "nec", "ab", "a", "e", "quod", "qui", "quae", "quam", "enim", "autem", "vero", "hoc", "id", "se", "sunt", "esse", "etiam", "tamen", "igitur", "ergo", "ita", "sicut", "quia", "nam", "velut"},
    "grc": {"και", "δε", "τε", "μεν", "γαρ", "ουν", "ο", "η", "το", "του", "της", "τω", "τη", "τον", "την", "οι", "αι", "τα", "των", "τοις", "ταις", "τους", "τας", "εν", "εις", "εκ", "εξ", "επι", "προς", "δια", "κατα", "περι", "υπο", "ου", "ουκ", "ουχ", "μη", "ως", "ει", "οτι", "αλλα", "αν", "αρα", "γε", "δη", "ειναι"},
    "ar": {"في", "من", "على", "إلى", "عن", "مع", "إن", "أن", "أنها", "أنه", "ما", "لا", "لم", "لن", "قد", "هو", "هي", "هم", "هذا", "هذه", "ذلك", "تلك", "التي", "الذي", "الذين", "كان", "كانت", "أو", "بل", "ثم", "فإن", "وإن", "ولا", "وما", "كما", "إذ", "إذا", "بين", "إليك", "إليه", "إليها", "عليه", "عليها", "عليهم", "منه", "منها", "منهم", "فيه", "فيها", "فيهم", "به", "بها", "بهم", "له", "لها", "لهم", "عنه", "عنها", "بعد", "قبل", "عند", "حيث", "حتى", "كل", "بعض", "غير", "مثل", "فقد", "وقد", "لما", "فلا", "إلا", "فأما", "أما", "أيضا", "هكذا"},
    "he": {"את", "של", "על", "אל", "מן", "עם", "כי", "לא", "אשר", "הוא", "היא", "הם", "זה", "זאת", "אלה", "כל", "גם", "או", "אם", "אבל", "רק", "כן", "לו", "לה", "בו", "בה", "בין", "אלא", "אין", "יש", "עוד", "אחר", "לפי", "כמו"},
}
_STOPWORDS: dict[str, set[str]] = {}

_GMH_TO_DE_LEX = {
    "got": "gott",
    "gote": "gott",
    "gotes": "gott",
    "gotheit": "gottheit",
    "sele": "seele",
    "selen": "seele",
    "geist": "geist",
    "geiste": "geist",
    "geistes": "geist",
    "warheit": "wahrheit",
    "vernunft": "vernunft",
    "vernunst": "vernunft",
    "bekantnisse": "erkenntnis",
    "bekennen": "erkennen",
    "minne": "liebe",
    "einikeit": "einheit",
    "einunge": "einheit",
    "abegescheidenheit": "abgeschiedenheit",
    "abgescheidenheit": "abgeschiedenheit",
    "luter": "lauter",
    "wille": "wille",
    "willen": "wille",
    "wesen": "wesen",
    "wesene": "wesen",
    "wesens": "wesen",
    "bilde": "bild",
    "bilte": "bild",
    "kreatur": "kreatur",
    "creatur": "kreatur",
    "nature": "natur",
    "ewikeit": "ewigkeit",
    "ewicheit": "ewigkeit",
    "zit": "zeit",
    "zite": "zeit",
    "tugent": "tugend",
    "gnade": "gnade",
    "genade": "gnade",
    "liht": "licht",
    "lieht": "licht",
    "sun": "sohn",
    "sune": "sohn",
    "vater": "vater",
    "mensche": "mensch",
    "menschen": "mensch",
    "werc": "werk",
    "werke": "werk",
    "worte": "wort",
    "wortes": "wort",
    "nihtes": "nichts",
    "niht": "nichts",
    "grunt": "grund",
    "grunde": "grund",
    "ursprunc": "ursprung",
    "kraft": "kraft",
    "krefte": "kraft",
}

_SENTENCE_END = re.compile(r"[.!?;؟؛·\u05C3]+[\"'»”’\)\]]*$")
_ABBREV = re.compile(r"^(?:mr|mrs|dr|st|cf|ed|vol|ch|chap|bk|lib|cap|prop|art|q|a|p|pp|ff|etc|viz|i\.e|e\.g|d\.h|z\.b|u\.a|vgl|s|nr|no|fig|art)\.$", re.I)


def strip_accents(text: str) -> str:
    nfd = unicodedata.normalize("NFD", text)
    return "".join(ch for ch in nfd if unicodedata.category(ch) != "Mn")


def normalize_token(raw: str, lang: str) -> str:
    s = raw.strip()
    if not s or _PUNCT_ONLY.match(s):
        return ""
    if lang in ("ar", "fa"):
        s = _AR_DIACRITICS.sub("", s)
        s = s.replace("أ", "ا").replace("إ", "ا").replace("آ", "ا").replace("ٱ", "ا")
        s = s.replace("ى", "ي").replace("ة", "ه").replace("ؤ", "و").replace("ئ", "ي")
        s = _NON_WORD.sub("", s)
        return s
    if lang in ("he", "jrb", "arc"):
        s = _HE_DIACRITICS.sub("", s)
        s = _NON_WORD.sub("", s)
        return s
    if lang == "grc":
        s = strip_accents(s).lower().replace("ς", "σ")
        s = _NON_WORD.sub("", s)
        return s
    s = strip_accents(s).lower()
    s = _NON_WORD.sub("", s)
    return s


def stem_token(norm: str, lang: str) -> str:
    if not norm:
        return ""
    if lang in ("ar", "fa"):
        w = norm
        for pre in _AR_PREFIXES:
            if w.startswith(pre) and len(w) - len(pre) >= 3:
                w = w[len(pre):]
                break
        for suf in _AR_SUFFIXES:
            if w.endswith(suf) and len(w) - len(suf) >= 3:
                w = w[:-len(suf)]
                break
        return w
    if lang in ("he", "jrb"):
        w = norm
        for pre in _HE_PREFIXES:
            if w.startswith(pre) and len(w) - len(pre) >= 3:
                w = w[len(pre):]
                break
        for suf in _HE_SUFFIXES:
            if w.endswith(suf) and len(w) - len(suf) >= 3:
                w = w[:-len(suf)]
                break
        return w
    if len(norm) > 5:
        if lang == "en":
            for suf in ("ations", "ation", "ments", "ment", "ities", "ness", "ings", "ing", "ies", "ied", "ed", "es", "ly", "s"):
                if norm.endswith(suf) and len(norm) - len(suf) >= 3:
                    return norm[:-len(suf)]
        elif lang == "la":
            for suf in ("ibus", "orum", "arum", "tion", "ment", "ntur", "atur", "etur", "itur", "is", "us", "um", "am", "em", "ae", "as", "os", "es"):
                if norm.endswith(suf) and len(norm) - len(suf) >= 3:
                    return norm[:-len(suf)]
        elif lang == "grc":
            for suf in ("ομενω", "ομενο", "ουσιν", "οντων", "οισιν", "εσθαι", "οντασ", "ων", "οσ", "ον", "ου", "οι", "ασ", "εσ", "ην", "ησ"):
                if norm.endswith(suf) and len(norm) - len(suf) >= 3:
                    return norm[:-len(suf)]
        elif lang == "gmh":
            for suf in ("ungen", "unge", "heit", "keit", "icheit", "ikeit", "lich", "liche", "lichen", "en", "er", "es", "em", "et", "te", "e", "s"):
                if norm.endswith(suf) and len(norm) - len(suf) >= 3:
                    return norm[:-len(suf)]
        elif lang in ("de", "fr"):
            for suf in ("ungen", "heit", "keit", "isch", "ment", "tion", "ique", "en", "er", "es", "em", "e", "s"):
                if norm.endswith(suf) and len(norm) - len(suf) >= 3:
                    return norm[:-len(suf)]
    return norm


def is_stopword(norm: str, lang: str) -> bool:
    if not norm or len(norm) == 1:
        return True
    bucket = _STOPWORDS.get(lang)
    if bucket is None:
        raw = _RAW_STOPWORDS.get(lang, ())
        bucket = {normalize_token(w, lang) for w in raw}
        _STOPWORDS[lang] = bucket
    return norm in bucket


def extract_numbers(tokens: list[str]) -> set[str]:
    nums: set[str] = set()
    for t in tokens:
        for m in re.findall(r"\d+", t):
            nums.add(m)
    return nums


# ---------- Terminology Registry Anchor Index ----------

class TerminologyIndex:
    """Maps normalized tokens/stems in any of 11 languages to canonical concept IDs."""

    def __init__(self, terms_path: Path | None) -> None:
        self.by_lang: dict[str, dict[str, set[str]]] = defaultdict(lambda: defaultdict(set))
        if terms_path is None or not terms_path.exists():
            return
        data = json.loads(terms_path.read_text(encoding="utf-8"))
        for concept in data.get("concepts", []):
            cid = concept["id"]
            for expr in concept.get("expressions", []):
                lang = expr.get("language", "")
                if expr.get("script") == "Hebr" and lang == "ar":
                    lang = "jrb"
                for form in expr.get("forms", []):
                    for raw_tok in form.split():
                        norm = normalize_token(raw_tok, lang)
                        if not norm or is_stopword(norm, lang):
                            continue
                        self.by_lang[lang][norm].add(cid)
                        st = stem_token(norm, lang)
                        if st and len(st) >= 3:
                            self.by_lang[lang][st].add(cid)

    def concepts_of(self, norm: str, stem: str, lang: str) -> set[str]:
        table = self.by_lang.get(lang)
        out: set[str] = set()
        if table:
            out.update(table.get(norm, ()))
            if stem:
                out.update(table.get(stem, ()))
        if lang == "gmh":
            de_table = self.by_lang.get("de")
            if de_table:
                out.update(de_table.get(norm, ()))
                if stem:
                    out.update(de_table.get(stem, ()))
                mapped = _GMH_TO_DE_LEX.get(norm) or _GMH_TO_DE_LEX.get(stem)
                if mapped:
                    out.update(de_table.get(mapped, ()))
                    m_stem = stem_token(mapped, "de")
                    if m_stem:
                        out.update(de_table.get(m_stem, ()))
        return out

    def span_concepts(self, tokens: list[str], lang: str) -> set[str]:
        out: set[str] = set()
        for raw in tokens:
            norm = normalize_token(raw, lang)
            if not norm:
                continue
            out.update(self.concepts_of(norm, stem_token(norm, lang), lang))
        return out


# ---------- Optional Dense Multilingual Embedding Backend ----------

class DenseEncoder:
    """Optional LaBSE / multilingual-e5 / BGE-M3 encoder; gracefully degrades to None."""

    MODEL_MAP = {
        "labse": "sentence-transformers/LaBSE",
        "e5": "intfloat/multilingual-e5-small",
        "bge-m3": "BAAI/bge-m3",
    }

    def __init__(self, mode: str) -> None:
        self.mode = mode
        self.model = None
        self.model_id = "lexical-terminology-hmm"
        if mode == "none":
            return
        try:
            from sentence_transformers import SentenceTransformer  # type: ignore
        except Exception:
            if mode != "auto":
                raise RuntimeError(f"--encoder {mode} requested but sentence-transformers is not installed")
            return
        target_name = self.MODEL_MAP.get(mode, self.MODEL_MAP["e5"] if mode == "auto" else mode)
        try:
            self.model = SentenceTransformer(target_name)
            self.model_id = target_name
        except Exception:
            if mode != "auto":
                raise

    @property
    def enabled(self) -> bool:
        return self.model is not None

    def encode(self, texts: list[str], batch_size: int = 64) -> list[list[float]] | None:
        if not self.enabled or not texts:
            return None
        prefix = "passage: " if "e5" in self.model_id.lower() else ""
        inputs = [prefix + t[:320] for t in texts]
        vecs = self.model.encode(
            inputs,
            batch_size=batch_size,
            normalize_embeddings=True,
            show_progress_bar=False,
        )
        return [v.tolist() for v in vecs]


def cosine_sim(a: list[float] | None, b: list[float] | None) -> float:
    if a is None or b is None:
        return 0.0
    return sum(x * y for x, y in zip(a, b))


def compute_csls_matrix(
    vecs_a: list[list[float]],
    vecs_b: list[list[float]],
    k: int = 8,
) -> tuple[list[list[float]], list[list[float]]]:
    """Return (raw_cosine_matrix, z_scaled_csls_matrix) eliminating embedding anisotropy.

    CSLS(i, j) = 2 * cos(i, j) - r_k(i) - c_k(j), where r_k(i) is the mean of
    the top-k cosines in row i and c_k(j) is the mean of the top-k cosines in
    column j, then z-scored across the matrix so true matches stand sharply
    positive while anisotropic off-diagonal pairs stay <= 0.
    """
    n, m = len(vecs_a), len(vecs_b)
    if n == 0 or m == 0:
        return [], []
    try:
        import numpy as np  # type: ignore

        mat = np.asarray(vecs_a, dtype=np.float32) @ np.asarray(vecs_b, dtype=np.float32).T
        kr = min(k, m)
        kc = min(k, n)
        r_k = np.sort(mat, axis=1)[:, -kr:].mean(axis=1, keepdims=True)
        c_k = np.sort(mat, axis=0)[-kc:, :].mean(axis=0, keepdims=True)
        csls = 2.0 * mat - r_k - c_k
        std = float(csls.std())
        if std > 1e-6:
            csls = (csls - float(csls.mean())) / std
        return mat.tolist(), csls.tolist()
    except Exception:
        mat_py = [[cosine_sim(va, vb) for vb in vecs_b] for va in vecs_a]
        kr = min(k, m)
        kc = min(k, n)
        r_k = [sum(sorted(row)[-kr:]) / kr for row in mat_py]
        c_k = [
            sum(sorted(mat_py[i][j] for i in range(n))[-kc:]) / kc
            for j in range(m)
        ]
        csls_py = [
            [2.0 * mat_py[i][j] - r_k[i] - c_k[j] for j in range(m)]
            for i in range(n)
        ]
        flat = [v for row in csls_py for v in row]
        mean = sum(flat) / len(flat)
        var = sum((v - mean) ** 2 for v in flat) / len(flat)
        std = math.sqrt(var)
        if std > 1e-6:
            csls_py = [[(v - mean) / std for v in row] for row in csls_py]
        return mat_py, csls_py


# ---------- Sentence Segmentation (exact [startToken, endToken) spans) ----------

def segment_sentences(tokens: list[str], after: list[str]) -> list[tuple[int, int]]:
    """Return half-open token spans [start, end) for sentences inside one passage."""
    n = len(tokens)
    if n == 0:
        return []
    spans: list[tuple[int, int]] = []
    start = 0
    for i in range(n):
        tok = tokens[i]
        aft = after[i] if i < len(after) else ""
        combined = tok + aft.strip()
        is_end = bool(_SENTENCE_END.search(combined)) and not bool(_ABBREV.match(tok))
        # Avoid breaking on tiny 1-2 token numbering prefixes like "1." or "I."
        if is_end and (i - start + 1) <= 2 and re.match(r"^(?:\d+|[IVXLCDM]+)\.$", tok, re.I):
            is_end = False
        if is_end or "\n" in aft:
            if i + 1 > start:
                spans.append((start, i + 1))
                start = i + 1
    if start < n:
        spans.append((start, n))
    # Cap overly fragmented passages by merging tiny 1-2 token stubs into neighbors
    if len(spans) > 1:
        merged: list[tuple[int, int]] = []
        for s, e in spans:
            if merged and (e - s) <= 2 and (merged[-1][1] - merged[-1][0]) < 25:
                merged[-1] = (merged[-1][0], e)
            else:
                merged.append((s, e))
        spans = merged
    return spans


# ---------- Stage 2 & 3: Monotone Banded DP (Gale–Church + Terminology + Embeddings) ----------

_GALE_CHURCH_PRIORS = {
    (1, 1): 0.0,
    (1, 0): 2.6,
    (0, 1): 2.6,
    (1, 2): 1.6,
    (2, 1): 1.6,
    (2, 2): 2.4,
    (1, 3): 3.0,
    (3, 1): 3.0,
}


def _length_cost(len_a: int, len_b: int, ratio: float) -> float:
    if len_a == 0 and len_b == 0:
        return 0.0
    expected_b = max(1.0, len_a * ratio)
    variance = max(12.0, 6.8 * expected_b)
    z = abs(len_b - expected_b) / math.sqrt(variance)
    return min(8.0, 0.45 * z * z)


def _cognate_overlap(norms_a: set[str], norms_b: set[str]) -> float:
    if not norms_a or not norms_b:
        return 0.0
    exact = {w for w in norms_a if len(w) >= 4} & norms_b
    hits = len(exact)
    long_a = {w[:5] for w in norms_a if len(w) >= 6 and w not in exact}
    if long_a:
        pre_b = {b[:5] for b in norms_b if len(b) >= 6}
        hits += len(long_a & pre_b)
    return hits / max(1, min(len(norms_a), len(norms_b)))


def monotone_bead_dp(
    items_a: list[dict[str, Any]],
    items_b: list[dict[str, Any]],
    ratio: float,
    band_radius: int = 24,
    allow_3_1: bool = True,
    vecs_a: list[list[float]] | None = None,
    vecs_b: list[list[float]] | None = None,
) -> list[tuple[list[int], list[int], float]]:
    """Align sequences items_a and items_b via banded monotone DP.

    Returns a list of (indices_a, indices_b, confidence) beads, explicitly
    emitting 1:0 and 0:1 omissions when content has no counterpart.
    """
    n, m = len(items_a), len(items_b)
    if n == 0 and m == 0:
        return []
    if n == 0:
        return [([], [j], 0.0) for j in range(m)]
    if m == 0:
        return [([i], [], 0.0) for i in range(n)]

    # A steep diagonal can jump over the entire search band in one row.
    # Run along the longer axis in that case, preserving omissions and scores.
    if m > 48 * n:
        return [
            (a, b, conf)
            for b, a, conf in monotone_bead_dp(
                items_b, items_a, 1 / ratio if ratio > 0 else 1.0,
                band_radius, allow_3_1, vecs_b, vecs_a,
            )
        ]

    moves = [(1, 1), (1, 0), (0, 1), (1, 2), (2, 1), (2, 2)]
    if allow_3_1:
        moves.extend([(1, 3), (3, 1)])

    INF = 1e18
    dp: dict[tuple[int, int], float] = {(0, 0): 0.0}
    back: dict[tuple[int, int], tuple[int, int, float]] = {}

    # Effective band bounded strictly so DP stays O(N) even on asymmetric texts
    eff_band = min(48, max(band_radius, abs(n - m) + 12))

    # Precompute CSLS-centered similarity matrix (eliminates E5/LaBSE anisotropy hubness)
    sim_matrix: list[list[float]] | None = None
    csls_matrix: list[list[float]] | None = None
    if vecs_a is not None and vecs_b is not None:
        sim_matrix, csls_matrix = compute_csls_matrix(vecs_a, vecs_b)

    def bead_cost(i0: int, i1: int, j0: int, j1: int) -> tuple[float, float]:
        da, db = i1 - i0, j1 - j0
        prior = _GALE_CHURCH_PRIORS[(da, db)]
        if da == 0 or db == 0:
            return prior + 1.2, 0.0
        len_a = sum(items_a[k]["chars"] for k in range(i0, i1))
        len_b = sum(items_b[k]["chars"] for k in range(j0, j1))
        l_cost = _length_cost(len_a, len_b, ratio)

        # Philosophical concept overlap bonus
        ca: set[str] = set()
        for k in range(i0, i1):
            ca.update(items_a[k]["concepts"])
        cb: set[str] = set()
        for k in range(j0, j1):
            cb.update(items_b[k]["concepts"])
        shared_concepts = len(ca & cb)
        concept_bonus = min(2.4, 0.75 * shared_concepts)

        # Number anchor bonus
        na: set[str] = set()
        for k in range(i0, i1):
            na.update(items_a[k]["numbers"])
        nb: set[str] = set()
        for k in range(j0, j1):
            nb.update(items_b[k]["numbers"])
        num_bonus = min(2.0, 1.0 * len(na & nb))

        # Cognate bonus
        wa: set[str] = set()
        for k in range(i0, i1):
            wa.update(items_a[k]["norms"])
        wb: set[str] = set()
        for k in range(j0, j1):
            wb.update(items_b[k]["norms"])
        cog_bonus = 1.6 * _cognate_overlap(wa, wb)

        # CSLS-centered multilingual embedding contrast (sharply distinguishes true matches from anisotropy)
        raw_sim = 0.0
        emb_bonus = 0.0
        if csls_matrix is not None and sim_matrix is not None:
            csls_sum = 0.0
            raw_sum = 0.0
            for ia in range(i0, i1):
                c_row = csls_matrix[ia]
                r_row = sim_matrix[ia]
                for jb in range(j0, j1):
                    csls_sum += c_row[jb]
                    raw_sum += r_row[jb]
            csls_val = csls_sum / (da * db)
            raw_sim = max(0.0, raw_sum / (da * db))
            # Positive CSLS z-score rewards strong matches; negative CSLS penalizes off-diagonal pairs
            emb_bonus = max(-2.5, min(6.0, 2.2 * csls_val))

        cost = prior + l_cost - concept_bonus - num_bonus - cog_bonus - emb_bonus
        raw_conf = 0.55 + 0.12 * min(2, shared_concepts) + 0.08 * min(2, len(na & nb)) + 0.35 * raw_sim - 0.08 * l_cost
        conf = round(max(0.35, min(0.98, raw_conf)), 4)
        return cost, conf

    for i in range(n + 1):
        center_j = int(round(i * m / max(1, n)))
        j_lo = max(0, center_j - eff_band)
        j_hi = min(m, center_j + eff_band)
        for j in range(j_lo, j_hi + 1):
            cur = dp.get((i, j))
            if cur is None:
                continue
            for da, db in moves:
                ni, nj = i + da, j + db
                if ni > n or nj > m:
                    continue
                ncenter = int(round(ni * m / max(1, n)))
                if abs(nj - ncenter) > eff_band:
                    continue
                step_cost, conf = bead_cost(i, ni, j, nj)
                cand = cur + step_cost
                if cand < dp.get((ni, nj), INF):
                    dp[(ni, nj)] = cand
                    back[(ni, nj)] = (da, db, conf)

    # Never discard passages or invent a link for an unreachable end state.
    if (n, m) not in back:
        return [([i], [], 0.0) for i in range(n)] + [([], [j], 0.0) for j in range(m)]

    beads: list[tuple[list[int], list[int], float]] = []
    ci, cj = n, m
    while ci > 0 or cj > 0:
        da, db, conf = back[(ci, cj)]
        beads.append((list(range(ci - da, ci)), list(range(cj - db, cj)), conf))
        ci -= da
        cj -= db
    beads.reverse()
    return beads


# ---------- Stage 4: Bidirectional IBM-1 + Diagonal-Prior EM Word Aligner ----------

def align_words_ibm1_hmm(
    sentence_pairs: list[tuple[list[tuple[str, int, str, str, set[str]]], list[tuple[str, int, str, str, set[str]]]]],
    src_lang: str,
    tgt_lang: str,
    em_iters: int = 5,
    min_score: float = 0.36,
) -> list[list[tuple[tuple[str, int], tuple[str, int], float]]]:
    """Bidirectional lexical + terminology + diagonal-prior EM word alignment.

    Each token entry is (ref, local_idx, norm, stem, concepts).
    Returns per-sentence list of ((src_ref, src_tok), (tgt_ref, tgt_tok), confidence).
    """
    # Filter to content-bearing tokens for EM lexical table; keep exact indices
    sent_stems: list[tuple[list[tuple[str, int, str, set[str]]], list[tuple[str, int, str, set[str]]]]] = []
    cooc: dict[str, set[str]] = defaultdict(set)
    rev_cooc: dict[str, set[str]] = defaultdict(set)

    for s_toks, t_toks in sentence_pairs:
        s_clean = [(r, idx, st, c) for (r, idx, norm, st, c) in s_toks if norm and not is_stopword(norm, src_lang)]
        t_clean = [(r, idx, st, c) for (r, idx, norm, st, c) in t_toks if norm and not is_stopword(norm, tgt_lang)]
        sent_stems.append((s_clean, t_clean))
        for _, _, sw, _ in s_clean:
            for _, _, tw, _ in t_clean:
                cooc[sw].add(tw)
                rev_cooc[tw].add(sw)

    def pair_prior(sw: str, sc: set[str], tw: str, tc: set[str]) -> float:
        bonus = 1.0
        if sc and tc and (sc & tc):
            bonus += 12.0 * len(sc & tc)
        if sw == tw and len(sw) >= 2:
            bonus += 8.0
        elif len(sw) >= 5 and len(tw) >= 5 and sw[:4] == tw[:4]:
            bonus += 4.0
        return bonus

    def run_em(forward: bool) -> dict[str, dict[str, float]]:
        # Initialize translation probabilities with terminology + cognate prior
        t_prob: dict[str, dict[str, float]] = {}
        vocab_map = cooc if forward else rev_cooc
        for a, bs in vocab_map.items():
            if not bs:
                continue
            unif = 1.0 / len(bs)
            t_prob[a] = {b: unif for b in bs}

        for _ in range(em_iters):
            counts: dict[str, dict[str, float]] = defaultdict(lambda: defaultdict(float))
            totals: dict[str, float] = defaultdict(float)
            for s_clean, t_clean in sent_stems:
                src_side = s_clean if forward else t_clean
                tgt_side = t_clean if forward else s_clean
                if not src_side or not tgt_side:
                    continue
                ls, lt = len(src_side), len(tgt_side)
                for j, (_, _, tw, tc) in enumerate(tgt_side):
                    rel_j = (j + 0.5) / lt
                    weights = []
                    z = 1e-6  # NULL alignment mass
                    for i, (_, _, sw, sc) in enumerate(src_side):
                        rel_i = (i + 0.5) / ls
                        diag = math.exp(-2.8 * abs(rel_i - rel_j))
                        prior = pair_prior(sw, sc, tw, tc)
                        w = t_prob.get(sw, {}).get(tw, 1e-4) * diag * prior
                        weights.append((sw, w))
                        z += w
                    for sw, w in weights:
                        c = w / z
                        counts[sw][tw] += c
                        totals[sw] += c
            for sw, tw_map in counts.items():
                tot = totals[sw]
                if tot > 0:
                    t_prob[sw] = {tw: v / tot for tw, v in tw_map.items()}
        return t_prob

    p_s2t = run_em(forward=True)
    p_t2s = run_em(forward=False)

    results: list[list[tuple[tuple[str, int], tuple[str, int], float]]] = []
    for s_clean, t_clean in sent_stems:
        if not s_clean or not t_clean:
            results.append([])
            continue
        ls, lt = len(s_clean), len(t_clean)
        # Compute posterior matrices P(s|t) and P(t|s) inside this sentence
        fwd_best: dict[int, tuple[int, float]] = {}
        rev_best: dict[int, tuple[int, float]] = {}

        fwd_post: list[list[float]] = []
        for j, (_, _, tw, tc) in enumerate(t_clean):
            rel_j = (j + 0.5) / lt
            row = []
            z = 1e-4
            for i, (_, _, sw, sc) in enumerate(s_clean):
                rel_i = (i + 0.5) / ls
                diag = math.exp(-2.5 * abs(rel_i - rel_j))
                val = p_s2t.get(sw, {}).get(tw, 1e-4) * diag * pair_prior(sw, sc, tw, tc)
                row.append(val)
                z += val
            row = [v / z for v in row]
            fwd_post.append(row)
            best_i = max(range(ls), key=lambda k: row[k])
            fwd_best[j] = (best_i, row[best_i])

        rev_post: list[list[float]] = []
        for i, (_, _, sw, sc) in enumerate(s_clean):
            rel_i = (i + 0.5) / ls
            row = []
            z = 1e-4
            for j, (_, _, tw, tc) in enumerate(t_clean):
                rel_j = (j + 0.5) / lt
                diag = math.exp(-2.5 * abs(rel_i - rel_j))
                val = p_t2s.get(tw, {}).get(sw, 1e-4) * diag * pair_prior(sw, sc, tw, tc)
                row.append(val)
                z += val
            row = [v / z for v in row]
            rev_post.append(row)
            best_j = max(range(lt), key=lambda k: row[k])
            rev_best[i] = (best_j, row[best_j])

        # Bidirectional agreement (intersection + strong terminology/unilateral rescue)
        links: list[tuple[tuple[str, int], tuple[str, int], float]] = []
        used_s: set[int] = set()
        used_t: set[int] = set()

        # Pass 1: reciprocal agreement (highest precision -> sure)
        for j, (i, pf) in fwd_best.items():
            rj, pr = rev_best[i]
            if rj == j:
                geom = math.sqrt(pf * pr)
                sc, tc = s_clean[i][3], t_clean[j][3]
                if sc and tc and (sc & tc):
                    geom = min(0.98, max(geom, 0.85))
                if geom >= min_score:
                    links.append(((s_clean[i][0], s_clean[i][1]), (t_clean[j][0], t_clean[j][1]), round(geom, 4)))
                    used_s.add(i)
                    used_t.add(j)

        # Pass 2: high-confidence non-reciprocal 1:2 / 2:1 (marked with calibrated confidence)
        for j, (i, pf) in fwd_best.items():
            if j in used_t:
                continue
            pr = rev_post[i][j]
            geom = math.sqrt(pf * pr)
            if geom >= 0.48:
                links.append(((s_clean[i][0], s_clean[i][1]), (t_clean[j][0], t_clean[j][1]), round(min(0.82, geom), 4)))
                used_t.add(j)

        results.append(links)
    return results


# ---------- Full 4-Stage Hierarchical Alignment Pipeline ----------

def _build_passage_features(passages: list[dict[str, Any]], lang: str, terms: TerminologyIndex) -> list[dict[str, Any]]:
    feats = []
    for p in passages:
        toks = p["tokens"]
        norms = {normalize_token(t, lang) for t in toks}
        norms = {w for w in norms if w and not is_stopword(w, lang)}
        feats.append({
            "ref": p["ref"],
            "chars": sum(len(t) for t in toks),
            "tokens": len(toks),
            "concepts": terms.span_concepts(toks, lang),
            "numbers": extract_numbers(toks),
            "norms": norms,
            "text": " ".join(toks[:200]),
        })
    return feats


def _detect_front_matter_offset(feats: list[dict[str, Any]], lang: str) -> int:
    """Detect obvious Gutenberg/editorial prefaces (metadata/TOC) to quarantine cleanly."""
    if len(feats) < 3:
        return 0
    limit = min(max(1, len(feats) // 4), 25)
    offset = 0
    front_pat = re.compile(
        r"^(?:preface|introduction|translator|contents|table of contents|foreword|editorial note|einleitung|vorwort|inhalt|préface|avertissement)\b",
        re.I,
    )
    for i in range(limit):
        txt = feats[i]["text"].strip()
        if not txt or front_pat.match(txt):
            offset = i + 1
        else:
            break
    return offset


def _is_structural_ref(ref: str) -> bool:
    """True for structural edition refs (section-4153, 1.1, I.2), False for plain 1..N integers."""
    return bool(re.search(r"[^0-9]", ref))


def _align_by_structural_refs(
    src_feats: list[dict[str, Any]],
    tgt_feats: list[dict[str, Any]],
) -> list[tuple[list[int], list[int], float]] | None:
    """Lock directly onto unique, monotone structural ref anchors when >=75% match."""
    n, m = len(src_feats), len(tgt_feats)
    if n == 0 or m == 0:
        return None
    src_refs = [f["ref"] for f in src_feats]
    tgt_refs = [f["ref"] for f in tgt_feats]
    # Require unique refs on each side
    if len(set(src_refs)) != n or len(set(tgt_refs)) != m:
        return None
    tgt_pos = {ref: j for j, ref in enumerate(tgt_refs)}
    # Collect matched pairs in source order and keep monotone anchors
    anchors: list[tuple[int, int]] = []
    last_j = -1
    structural_hits = 0
    for i, ref in enumerate(src_refs):
        j = tgt_pos.get(ref)
        if j is not None and j > last_j:
            anchors.append((i, j))
            last_j = j
            if _is_structural_ref(ref):
                structural_hits += 1
    min_len = min(n, m)
    if len(anchors) < max(3, int(0.75 * min_len)):
        return None
    if structural_hits < int(0.75 * len(anchors)):
        return None

    beads: list[tuple[list[int], list[int], float]] = []
    prev_i, prev_j = 0, 0
    for ai, aj in anchors:
        # Handle any unmatched gap before this anchor
        gap_a = list(range(prev_i, ai))
        gap_b = list(range(prev_j, aj))
        if gap_a and gap_b:
            ga_chars = max(1, sum(src_feats[k]["chars"] for k in gap_a))
            gb_chars = max(1, sum(tgt_feats[k]["chars"] for k in gap_b))
            sub = monotone_bead_dp(
                [src_feats[k] for k in gap_a],
                [tgt_feats[k] for k in gap_b],
                ratio=gb_chars / ga_chars,
                band_radius=12,
                allow_3_1=True,
            )
            for sa, sb, conf in sub:
                beads.append(([gap_a[k] for k in sa], [gap_b[k] for k in sb], conf))
        else:
            for k in gap_a:
                beads.append(([k], [], 0.0))
            for k in gap_b:
                beads.append(([], [k], 0.0))
        beads.append(([ai], [aj], 0.99))
        prev_i, prev_j = ai + 1, aj + 1

    # Trailing gap after last anchor
    for k in range(prev_i, n):
        beads.append(([k], [], 0.0))
    for k in range(prev_j, m):
        beads.append(([], [k], 0.0))
    return beads


def _coalesce_to_target_count(
    fine_feats: list[dict[str, Any]],
    coarse_feats: list[dict[str, Any]],
) -> tuple[list[dict[str, Any]], list[list[int]]]:
    """Coalesce finer-granularity passages into super-blocks guided by the coarse
    side's cumulative character profile so monotone_bead_dp can align texts with
    steep paragraph-granularity asymmetry (e.g. Plotinus 1:8 chapters vs short
    MacKenna paragraphs, or Spinoza Latin headings vs Elwes merged propositions)
    without exceeding the DP move radius (max 1:3) or dropping any passage."""
    n_c = len(coarse_feats)
    if not fine_feats or n_c == 0:
        return fine_feats, [[i] for i in range(len(fine_feats))]
    total_f = max(1, sum(f["chars"] for f in fine_feats))
    total_c = max(1, sum(f["chars"] for f in coarse_feats))
    cum_c: list[float] = []
    acc = 0
    for f in coarse_feats:
        acc += f["chars"]
        cum_c.append(acc / total_c)

    buckets: list[list[int]] = [[] for _ in range(n_c)]
    acc_f = 0
    ci = 0
    for j, f in enumerate(fine_feats):
        mid = (acc_f + 0.5 * f["chars"]) / total_f
        acc_f += f["chars"]
        while ci < n_c - 1 and mid > cum_c[ci]:
            ci += 1
        buckets[ci].append(j)

    groups = [g for g in buckets if g]
    merged: list[dict[str, Any]] = []
    for g in groups:
        concepts: set[str] = set()
        numbers: set[str] = set()
        norms: set[str] = set()
        texts: list[str] = []
        chars = 0
        for j in g:
            concepts.update(fine_feats[j]["concepts"])
            numbers.update(fine_feats[j]["numbers"])
            norms.update(fine_feats[j]["norms"])
            texts.append(fine_feats[j]["text"])
            chars += fine_feats[j]["chars"]
        merged.append({
            "ref": fine_feats[g[0]]["ref"],
            "chars": chars,
            "concepts": concepts,
            "numbers": numbers,
            "norms": norms,
            "text": " ".join(texts),
        })
    return merged, groups


def align_packs(
    src_data: dict[str, Any],
    tgt_data: dict[str, Any],
    terms: TerminologyIndex,
    encoder: DenseEncoder,
    *,
    quarantine_front_matter: bool = True,
    band_radius: int = 28,
    anchored_sections: list[tuple[list[int], list[int]]] | None = None,
) -> tuple[dict[str, Any], dict[str, Any]]:
    src_info = src_data["info"]
    tgt_info = tgt_data["info"]
    src_lang = src_info["language"]
    tgt_lang = tgt_info["language"]
    src_passages = [p for p in src_data["passages"] if p["tokens"]]
    tgt_passages = [p for p in tgt_data["passages"] if p["tokens"]]

    src_feats = _build_passage_features(src_passages, src_lang, terms)
    tgt_feats = _build_passage_features(tgt_passages, tgt_lang, terms)
    coalesced_side: str | None = None

    if anchored_sections is not None:
        src_off = 0
        tgt_off = 0
        src_total_chars = max(1, sum(src_feats[i]["chars"] for s_idxs, _ in anchored_sections for i in s_idxs))
        tgt_total_chars = max(1, sum(tgt_feats[j]["chars"] for _, t_idxs in anchored_sections for j in t_idxs))
        char_ratio = tgt_total_chars / src_total_chars
        p_beads: list[tuple[list[int], list[int], float]] = []
        covered_src: set[int] = set()
        covered_tgt: set[int] = set()
        for s_idxs, t_idxs in anchored_sections:
            s_valid = [i for i in s_idxs if 0 <= i < len(src_feats) and i not in covered_src]
            t_valid = [j for j in t_idxs if 0 <= j < len(tgt_feats) and j not in covered_tgt]
            if not s_valid or not t_valid:
                continue
            covered_src.update(s_valid)
            covered_tgt.update(t_valid)
            sub_s = [src_feats[i] for i in s_valid]
            sub_t = [tgt_feats[j] for j in t_valid]
            sec_ratio = max(1, sum(f["chars"] for f in sub_t)) / max(1, sum(f["chars"] for f in sub_s))
            s_groups: list[list[int]] | None = None
            t_groups: list[list[int]] | None = None
            dp_s, dp_t = sub_s, sub_t
            if min(len(sub_s), len(sub_t)) >= 1 and (max(len(sub_s), len(sub_t)) / min(len(sub_s), len(sub_t))) >= 1.6:
                if len(sub_t) > len(sub_s):
                    dp_t, t_groups = _coalesce_to_target_count(sub_t, sub_s)
                    coalesced_side = "target"
                else:
                    dp_s, s_groups = _coalesce_to_target_count(sub_s, sub_t)
                    coalesced_side = "source"
            vecs_a = encoder.encode([f["text"] for f in dp_s]) if encoder.enabled and len(dp_s) > 1 and len(dp_t) > 1 else None
            vecs_b = encoder.encode([f["text"] for f in dp_t]) if encoder.enabled and len(dp_s) > 1 and len(dp_t) > 1 else None
            sec_beads = monotone_bead_dp(
                dp_s,
                dp_t,
                ratio=sec_ratio,
                band_radius=max(band_radius, abs(len(dp_s) - len(dp_t)) + 4),
                allow_3_1=True,
                vecs_a=vecs_a,
                vecs_b=vecs_b,
            )
            for sa, sb, conf in sec_beads:
                exp_a = [s_valid[k] for i in sa for k in (s_groups[i] if s_groups is not None else [i])]
                exp_b = [t_valid[k] for j in sb for k in (t_groups[j] if t_groups is not None else [j])]
                p_beads.append((exp_a, exp_b, conf))
        for i in range(len(src_feats)):
            if i not in covered_src:
                p_beads.append(([i], [], 0.0))
        for j in range(len(tgt_feats)):
            if j not in covered_tgt:
                p_beads.append(([], [j], 0.0))
    else:
        # Fast path: when >=75% of passages share unique, monotone *structural* refs
        # (e.g. TEI section-XXXX or book.section IDs, never plain auto-numbered 1..N
        # paragraphs from independent plain-text splits), lock directly onto those
        # anchors and only run local DP on unmatched gaps.
        structural_beads = _align_by_structural_refs(src_feats, tgt_feats)
        if structural_beads is not None:
            src_off = 0
            tgt_off = 0
            src_total_chars = max(1, sum(f["chars"] for f in src_feats))
            tgt_total_chars = max(1, sum(f["chars"] for f in tgt_feats))
            char_ratio = tgt_total_chars / src_total_chars
            p_beads = structural_beads
        else:
            # Quarantine unmatched editorial front matter if one side has an obvious translator preface
            src_off = _detect_front_matter_offset(src_feats, src_lang) if quarantine_front_matter else 0
            tgt_off = _detect_front_matter_offset(tgt_feats, tgt_lang) if quarantine_front_matter else 0
            # Only quarantine if there is genuine asymmetry (don't strip both if both start with Preface)
            if src_off > 0 and tgt_off > 0:
                src_off = 0
                tgt_off = 0

            src_body_feats = src_feats[src_off:]
            tgt_body_feats = tgt_feats[tgt_off:]

            src_total_chars = max(1, sum(f["chars"] for f in src_body_feats))
            tgt_total_chars = max(1, sum(f["chars"] for f in tgt_body_feats))
            char_ratio = tgt_total_chars / src_total_chars

            n_src, n_tgt = len(src_body_feats), len(tgt_body_feats)
            src_groups: list[list[int]] | None = None
            tgt_groups: list[list[int]] | None = None
            dp_src_feats = src_body_feats
            dp_tgt_feats = tgt_body_feats
            if min(n_src, n_tgt) >= 12 and (max(n_src, n_tgt) / min(n_src, n_tgt)) >= 1.6:
                if n_tgt > n_src:
                    dp_tgt_feats, tgt_groups = _coalesce_to_target_count(tgt_body_feats, src_body_feats)
                    coalesced_side = "target"
                else:
                    dp_src_feats, src_groups = _coalesce_to_target_count(src_body_feats, tgt_body_feats)
                    coalesced_side = "source"

            vecs_a = encoder.encode([f["text"] for f in dp_src_feats]) if encoder.enabled else None
            vecs_b = encoder.encode([f["text"] for f in dp_tgt_feats]) if encoder.enabled else None

            # Stage 2: Passage alignment (paragraph granularity)
            raw_p_beads = monotone_bead_dp(
                dp_src_feats,
                dp_tgt_feats,
                ratio=char_ratio,
                band_radius=band_radius,
                allow_3_1=True,
                vecs_a=vecs_a,
                vecs_b=vecs_b,
            )
            p_beads = []
            for i in range(src_off):
                p_beads.append(([i], [], 0.0))
            for j in range(tgt_off):
                p_beads.append(([], [j], 0.0))
            for sa, sb, conf in raw_p_beads:
                exp_a = (
                    [k + src_off for i in sa for k in src_groups[i]]
                    if src_groups is not None
                    else [i + src_off for i in sa]
                )
                exp_b = (
                    [k + tgt_off for j in sb for k in tgt_groups[j]]
                    if tgt_groups is not None
                    else [j + tgt_off for j in sb]
                )
                p_beads.append((exp_a, exp_b, conf))

    units: list[dict[str, Any]] = []
    p_seq = 0
    s_seq = 0
    w_seq = 0

    all_sentence_token_pairs: list[
        tuple[list[tuple[str, int, str, str, set[str]]], list[tuple[str, int, str, str, set[str]]]]
    ] = []

    aligned_p_count = 0
    omitted_p_count = 0
    aligned_s_count = 0
    omitted_s_count = 0
    terminology_hits = 0

    # Pre-segment all aligned paragraph beads so sentence embeddings run in ONE batch per side
    bead_sents: dict[int, tuple[list[dict[str, Any]], list[dict[str, Any]]]] = {}
    all_src_sent_texts: list[str] = []
    all_tgt_sent_texts: list[str] = []
    src_sent_slices: dict[int, tuple[int, int]] = {}
    tgt_sent_slices: dict[int, tuple[int, int]] = {}

    for b_idx, (sa, sb, _p_conf) in enumerate(p_beads):
        if not sa or not sb:
            continue
        src_sents: list[dict[str, Any]] = []
        for i in sa:
            p = src_passages[i]
            for st, en in segment_sentences(p["tokens"], p["after"]):
                toks = p["tokens"][st:en]
                norms = {normalize_token(t, src_lang) for t in toks}
                norms = {w for w in norms if w and not is_stopword(w, src_lang)}
                src_sents.append({
                    "ref": p["ref"],
                    "start": st,
                    "end": en,
                    "tokens": toks,
                    "chars": sum(len(t) for t in toks),
                    "concepts": terms.span_concepts(toks, src_lang),
                    "numbers": extract_numbers(toks),
                    "norms": norms,
                    "text": " ".join(toks),
                })

        tgt_sents: list[dict[str, Any]] = []
        for j in sb:
            p = tgt_passages[j]
            for st, en in segment_sentences(p["tokens"], p["after"]):
                toks = p["tokens"][st:en]
                norms = {normalize_token(t, tgt_lang) for t in toks}
                norms = {w for w in norms if w and not is_stopword(w, tgt_lang)}
                tgt_sents.append({
                    "ref": p["ref"],
                    "start": st,
                    "end": en,
                    "tokens": toks,
                    "chars": sum(len(t) for t in toks),
                    "concepts": terms.span_concepts(toks, tgt_lang),
                    "numbers": extract_numbers(toks),
                    "norms": norms,
                    "text": " ".join(toks),
                })

        bead_sents[b_idx] = (src_sents, tgt_sents)
        if encoder.enabled and len(src_sents) > 1 and len(tgt_sents) > 1:
            s0 = len(all_src_sent_texts)
            all_src_sent_texts.extend(x["text"] for x in src_sents)
            src_sent_slices[b_idx] = (s0, len(all_src_sent_texts))
            t0 = len(all_tgt_sent_texts)
            all_tgt_sent_texts.extend(x["text"] for x in tgt_sents)
            tgt_sent_slices[b_idx] = (t0, len(all_tgt_sent_texts))

    all_src_sent_vecs = encoder.encode(all_src_sent_texts) if all_src_sent_texts else None
    all_tgt_sent_vecs = encoder.encode(all_tgt_sent_texts) if all_tgt_sent_texts else None

    # Emit paragraph units + run Stage 3 sentence alignment inside every aligned paragraph bead
    for b_idx, (sa, sb, p_conf) in enumerate(p_beads):
        p_seq += 1
        src_spans = [{"ref": src_passages[i]["ref"]} for i in sa]
        tgt_spans = [{"ref": tgt_passages[j]["ref"]} for j in sb]
        p_unit: dict[str, Any] = {
            "id": f"p{p_seq}",
            "granularity": "paragraph",
            "source": src_spans,
            "target": tgt_spans,
            "origin": "automatic",
        }
        if sa and sb:
            p_unit["confidence"] = p_conf
            aligned_p_count += 1
        else:
            omitted_p_count += 1
        units.append(p_unit)

        if not sa or not sb:
            # Also emit 1:0 / 0:1 sentence units for omitted passages so alignedLines stays honest
            for i in sa:
                p = src_passages[i]
                for st, en in segment_sentences(p["tokens"], p["after"]):
                    s_seq += 1
                    omitted_s_count += 1
                    units.append({
                        "id": f"s{s_seq}",
                        "granularity": "sentence",
                        "source": [{"ref": p["ref"], "startToken": st, "endToken": en}],
                        "target": [],
                        "origin": "automatic",
                    })
            continue

        src_sents, tgt_sents = bead_sents[b_idx]
        if all_src_sent_vecs is not None and b_idx in src_sent_slices:
            s0, s1 = src_sent_slices[b_idx]
            t0, t1 = tgt_sent_slices[b_idx]
            sv_a = all_src_sent_vecs[s0:s1]
            sv_b = all_tgt_sent_vecs[t0:t1] if all_tgt_sent_vecs is not None else None
        else:
            sv_a = None
            sv_b = None

        s_beads = monotone_bead_dp(
            src_sents,
            tgt_sents,
            ratio=char_ratio,
            band_radius=12,
            allow_3_1=True,
            vecs_a=sv_a,
            vecs_b=sv_b,
        )

        for s_idxs, t_idxs, s_conf in s_beads:
            s_seq += 1
            s_spans = [
                {"ref": src_sents[k]["ref"], "startToken": src_sents[k]["start"], "endToken": src_sents[k]["end"]}
                for k in s_idxs
            ]
            t_spans = [
                {"ref": tgt_sents[k]["ref"], "startToken": tgt_sents[k]["start"], "endToken": tgt_sents[k]["end"]}
                for k in t_idxs
            ]
            s_unit: dict[str, Any] = {
                "id": f"s{s_seq}",
                "granularity": "sentence",
                "source": s_spans,
                "target": t_spans,
                "origin": "automatic",
            }
            if s_idxs and t_idxs:
                s_unit["confidence"] = s_conf
                aligned_s_count += 1
                # Collect enriched token sequences for Stage 4 corpus-wide EM word aligner
                s_tok_seq = []
                for k in s_idxs:
                    item = src_sents[k]
                    for off, raw in enumerate(item["tokens"]):
                        norm = normalize_token(raw, src_lang)
                        st_w = stem_token(norm, src_lang)
                        cs = terms.concepts_of(norm, st_w, src_lang)
                        s_tok_seq.append((item["ref"], item["start"] + off, norm, st_w, cs))
                t_tok_seq = []
                for k in t_idxs:
                    item = tgt_sents[k]
                    for off, raw in enumerate(item["tokens"]):
                        norm = normalize_token(raw, tgt_lang)
                        st_w = stem_token(norm, tgt_lang)
                        cs = terms.concepts_of(norm, st_w, tgt_lang)
                        t_tok_seq.append((item["ref"], item["start"] + off, norm, st_w, cs))
                all_sentence_token_pairs.append((s_tok_seq, t_tok_seq))
                shared_c = {c for *_, cs in s_tok_seq for c in cs} & {c for *_, cs in t_tok_seq for c in cs}
                terminology_hits += len(shared_c)
            else:
                omitted_s_count += 1
            units.append(s_unit)

    # Stage 4: Corpus-wide IBM-1 + diagonal-prior EM word alignment across all aligned sentence beads
    word_alignments = align_words_ibm1_hmm(all_sentence_token_pairs, src_lang, tgt_lang)
    sure_words = 0
    doubtful_words = 0
    for sent_links in word_alignments:
        for (s_ref, s_idx), (t_ref, t_idx), w_conf in sent_links:
            w_seq += 1
            if w_conf >= 0.65:
                sure_words += 1
            else:
                doubtful_words += 1
            units.append({
                "id": f"w{w_seq}",
                "granularity": "word",
                "source": [{"ref": s_ref, "startToken": s_idx, "endToken": s_idx + 1}],
                "target": [{"ref": t_ref, "startToken": t_idx, "endToken": t_idx + 1}],
                "origin": "automatic",
                "confidence": w_conf,
            })

    # Strict bounds validation against original passages
    src_len_by_ref = {p["ref"]: len(p["tokens"]) for p in src_data["passages"]}
    tgt_len_by_ref = {p["ref"]: len(p["tokens"]) for p in tgt_data["passages"]}
    for u in units:
        for sp in u["source"]:
            assert sp["ref"] in src_len_by_ref, f"Invalid source ref {sp['ref']}"
            if "startToken" in sp:
                n_tok = src_len_by_ref[sp["ref"]]
                assert 0 <= sp["startToken"] < sp["endToken"] <= n_tok, f"Source span OOB: {sp} (len={n_tok})"
        for sp in u["target"]:
            assert sp["ref"] in tgt_len_by_ref, f"Invalid target ref {sp['ref']}"
            if "startToken" in sp:
                n_tok = tgt_len_by_ref[sp["ref"]]
                assert 0 <= sp["startToken"] < sp["endToken"] <= n_tok, f"Target span OOB: {sp} (len={n_tok})"

    doc = {
        "schemaVersion": 2,
        "provenance": {
            "direction": "source-to-target",
            "sourceEditionId": src_info["id"],
            "targetEditionId": tgt_info["id"],
            "sourceLanguage": src_lang,
            "targetLanguage": tgt_lang,
            "sourceRevision": src_info.get("revision", ""),
            "targetRevision": tgt_info.get("revision", ""),
            "modelId": f"pair04-hierarchical-csls:{encoder.model_id}",
            "modelRevision": "2027-01-01",
            "segmentation": "token",
            "settings": {
                "encoder": encoder.model_id,
                "similarity": "csls-zscore",
                "terminologyConcepts": len(terms.by_lang.get(src_lang, {})),
                "bandRadius": band_radius,
                "sureThreshold": 0.65,
            },
        },
        "units": units,
    }

    receipt = {
        "sourceEditionId": src_info["id"],
        "targetEditionId": tgt_info["id"],
        "sourceLanguage": src_lang,
        "targetLanguage": tgt_lang,
        "sourcePassages": len(src_passages),
        "targetPassages": len(tgt_passages),
        "sourceTokens": src_info["tokenCount"],
        "targetTokens": tgt_info["tokenCount"],
        "frontMatterQuarantined": {"source": src_off, "target": tgt_off},
        "coalescedSide": coalesced_side,
        "paragraphUnitsAligned": aligned_p_count,
        "paragraphUnitsUnaligned": omitted_p_count,
        "sentenceUnitsAligned": aligned_s_count,
        "sentenceUnitsUnaligned": omitted_s_count,
        "wordLinksTotal": w_seq,
        "wordLinksSure": sure_words,
        "wordLinksDoubtful": doubtful_words,
        "terminologyAnchorHits": terminology_hits,
        "encoder": encoder.model_id,
    }
    return doc, receipt


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--source", type=Path, required=True, help="Exported source pack JSON")
    ap.add_argument("--target", type=Path, required=True, help="Exported target pack JSON")
    ap.add_argument("--terms", type=Path, help="Exported philosophical terminology JSON")
    ap.add_argument("--encoder", default="auto", choices=("auto", "none", "labse", "e5", "bge-m3"))
    ap.add_argument("--out", type=Path, required=True, help="Output .align.json.gz (or .align.json)")
    ap.add_argument("--receipt", type=Path, help="Optional quality receipt JSON path")
    ap.add_argument("--band-radius", type=int, default=28)
    ap.add_argument("--no-quarantine", action="store_true")
    args = ap.parse_args()

    src_data = json.loads(args.source.read_text(encoding="utf-8"))
    tgt_data = json.loads(args.target.read_text(encoding="utf-8"))
    terms = TerminologyIndex(args.terms)
    encoder = DenseEncoder(args.encoder)

    doc, receipt = align_packs(
        src_data,
        tgt_data,
        terms,
        encoder,
        quarantine_front_matter=not args.no_quarantine,
        band_radius=args.band_radius,
    )
    payload = json.dumps(doc, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    args.out.parent.mkdir(parents=True, exist_ok=True)
    if args.out.suffix == ".gz":
        # Deterministic gzip (mtime=0) for reproducible SHA-256 hashes
        out_bytes = gzip.compress(payload, compresslevel=6, mtime=0)
    else:
        out_bytes = payload
    args.out.write_bytes(out_bytes)
    receipt["bytes"] = len(out_bytes)
    receipt["sha256"] = hashlib.sha256(out_bytes).hexdigest()
    if args.receipt:
        args.receipt.parent.mkdir(parents=True, exist_ok=True)
        args.receipt.write_text(json.dumps(receipt, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(receipt, ensure_ascii=False))


if __name__ == "__main__":
    main()
