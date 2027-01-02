"""Experimental scores. Use only input vectors and text, never reference IDs."""
from collections import Counter
import re
import unicodedata

import numpy as np

from benchmark_parallel_robustness import normalized, balanced
from benchmark_tatoeba_retrieval import csls, mutual
from benchmark_window_chain import whiten


def refine(a, b, iterations=2, ridge=2.):
    """Orthogonal Procrustes shrunk toward identity in the joint row space."""
    _, _, basis = np.linalg.svd(np.vstack([a, b]), full_matrices=False)
    x, y = a @ basis.T, b @ basis.T
    z = x
    for _ in range(iterations):
        anchors = sorted(mutual(csls(z @ y.T), margin=.015))
        if len(anchors) < 3:
            break
        left, right = zip(*anchors)
        cross = x[list(left)].T @ y[list(right)]
        u, _, vt = np.linalg.svd(cross + ridge*np.eye(len(cross)))
        z = x @ (u @ vt)
    return z @ y.T


def context(x):
    return normalized(np.array([2*row+x[max(0,i-1)]+x[min(len(x)-1,i+1)]
                                for i,row in enumerate(x)]))


def semantic_scores(v, left, right):
    def pack(groups):
        lengths = [len(g) for g in groups]
        bounds = np.cumsum([0]+lengths)
        return v[np.concatenate(groups)], [list(range(i,j)) for i,j in zip(bounds, bounds[1:])]
    a, ag = pack(left)
    b, bg = pack(right)
    def pool(x, groups):
        return normalized(np.array([x[g].mean(0) for g in groups]))
    aa, bb = pool(a, ag), pool(b, bg)
    x, y = normalized(a-a.mean(0)), normalized(b-b.mean(0))
    u, w = whiten(a, b)
    raw = a @ b.T
    late = balanced(raw, ag, bg)
    scores = dict(pooled=aa @ bb.T, maxsim=late, csls=csls(late),
                  context=csls(context(aa) @ context(bb).T),
                  centered=csls(balanced(x @ y.T, ag, bg)),
                  whitened=csls(balanced(u @ w.T, ag, bg)),
                  procrustes=csls(balanced(refine(x, y), ag, bg)))
    return scores


# Small development lexicon, including proper names and structural terms.
VOCAB = {
    "ptolemy": ("بطلميوس", "ptolome", "ptholome"),
    "hipparchus": ("ابرخس", "abrach", "hipparch"),
    "aristotle": ("ارسط", "aristotel"),
    "chapter": ("فصل", "capitul"), "proof": ("برهان", "demonstrat"),
    "proposition": ("قضيه", "proposit"), "book": ("كتاب", "libr"),
    "sun": ("شمس", "solis", "sole", "sol"),
    "sphere": ("كره", "فلك", "spher", "speram", "orbis"),
    "eclipse": ("كسوف", "خسوف", "eclips"),
    "circle": ("دايره", "circul"), "line": ("خطوط", "linea"),
    "point": ("نقط", "punct"), "angle": ("زاوي", "angul"),
    "degree": ("درج", "gradu"), "year": ("سنه", "سنين", "annu", "anni"),
    "water": ("ماء", "aqua"), "fire": ("نار", "ignis"),
    "air": ("هواء", "aer"), "earth": ("ارض", "terr"),
}


def tokens(text):
    text = ''.join(c for c in unicodedata.normalize("NFKD", text.lower())
                   if not unicodedata.combining(c)).replace("ة", "ه")
    return set(re.findall(r"[^\W\d_]{3,}", text))


def evidence(texts, left, right, anchors):
    def features(groups):
        out = []
        for g in groups:
            text = ' '.join(texts[k] for k in g)
            words = tokens(text)
            nums = {str(int(n)) for n in re.findall(r"\d{1,8}", text)}
            for value, stems in (("1/2", ("نصف", "medietat", "dimidi")),
                                 ("1/4", ("ربع", "quart")), ("100", ("مايه", "مائه", "centum")),
                                 ("300", ("ثلاثمايه", "trecent"))):
                if any(stem in word for stem in stems for word in words):
                    nums.add(value)
            keys = {k for k, stems in VOCAB.items() if any(
                any(stem in word for stem in stems) for word in words)}
            out.append((nums, keys, words))
        return out
    a, b = features(left), features(right)
    names = {"ptolemy", "hipparchus", "aristotle"}
    structure = {"chapter", "book", "proof", "proposition"}
    geometry = {"circle", "line", "point", "angle", "degree", "year"}
    out = {k:np.zeros((len(a),len(b))) for k in
           ("numbers","names","structure","terms","geometry","induced")}
    for i, j in np.ndindex(len(a),len(b)):
        common = a[i][1] & b[j][1]
        for key, hits in (("numbers", a[i][0] & b[j][0]), ("names", common & names),
                          ("structure", common & structure), ("geometry", common & geometry),
                          ("terms", common-names-structure-geometry)):
            out[key][i,j] = min(2, len(hits))
        # Estimate bilingual pairs only on anchors disjoint from both endpoints.
        train = [(p,q) for p,q in anchors if p != i and q != j]
        if len(train) < 4:
            continue
        def signatures(side, words, index):
            masks = Counter()
            for word in words:
                mask = tuple(k for k, pair in enumerate(train) if word in side[pair[index]][2])
                if 2 <= len(mask) <= len(train)//2:
                    masks[mask] += 1
            return masks
        source = signatures(a, a[i][2], 0)
        target = signatures(b, b[j][2], 1)
        out["induced"][i,j] = min(2, len(source.keys() & target.keys()))
    return out
