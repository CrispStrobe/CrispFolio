"""Experimental short-window corroboration for three-edge boundary bridges.

No reference identifiers enter scoring. Raw and normalized views are two
representations of one model, not independent gold or calibrated confidence.
"""
from dataclasses import dataclass
import re
import unicodedata

import numpy as np


WIDTHS = (2, 4, 8)
CLAUSE_LIMIT = 12
# Do not split a token or use a punctuation-only token as a semantic window.
_CLAUSE_END = re.compile(r"[.!?;:،؛؟。！？][\"'’”»）)\]]*$")


@dataclass(frozen=True)
class Window:
    text: str
    span: tuple[int, int]


def boundary_windows(text):
    """Return full-width edge windows and bounded, complete edge clauses.

    A short unit does not masquerade as several widths. Spans are offsets in
    the immutable raw whitespace-token sequence. Punctuation is preserved.
    """
    tokens = text.split()
    n = len(tokens)
    out = {}
    if not n:
        raise ValueError("Empty unit")

    def add(edge, scale, start, end):
        selected = tokens[start:end]
        if sum(any(unicodedata.category(c).startswith(("L", "N")) for c in t)
               for t in selected) >= 2:
            out[(edge, scale)] = Window(" ".join(selected), (start, end))

    for width in WIDTHS:
        if n >= width:
            add("prefix", str(width), 0, width)
            add("suffix", str(width), n-width, n)
    cuts = [0] + [i+1 for i, t in enumerate(tokens) if _CLAUSE_END.search(t)]
    if cuts[-1] != n:
        cuts.append(n)
    if 2 <= cuts[1] <= CLAUSE_LIMIT:
        add("prefix", "clause", 0, cuts[1])
    if 2 <= n-cuts[-2] <= CLAUSE_LIMIT:
        add("suffix", "clause", cuts[-2], n)
    return out


@dataclass(frozen=True)
class EncodedWindow:
    vector: np.ndarray
    span: tuple[int, int]


class View:
    """Precompute comparable same-scale score tables, including all competitors."""

    def __init__(self, source, target, n, m):
        self.n, self.m = n, m
        self.tables = {}
        for scale in (*map(str, WIDTHS), "clause"):
            entries = []
            for side, size in ((source, n), (target, m)):
                keys = sorted(k for k in side if k[2] == scale)
                values = [side[k] for k in keys]
                for (i, edge, _), v in zip(keys, values):
                    if (not 0 <= i < size or edge not in ("prefix", "suffix")
                            or not 0 <= v.span[0] < v.span[1]
                            or v.vector.ndim != 1
                            or not np.isfinite(v.vector).all()
                            or abs(np.linalg.norm(v.vector)-1) > 1e-4):
                        raise ValueError("Invalid boundary vector")
                entries.append((keys, values))
            (ak, av), (bk, bv) = entries
            if ak and bk:
                matrix = np.stack([v.vector for v in av]) @ np.stack(
                    [v.vector for v in bv]).T
                self.tables[scale] = ({k[:2]: i for i, k in enumerate(ak)},
                                      {k[:2]: j for j, k in enumerate(bk)},
                                      matrix, av, bv)

    def evidence(self, edges, scale):
        """Return comparison features and actual matching span pair, or None."""
        left = sorted({i for i, _ in edges})
        right = sorted({j for _, j in edges})
        if (len(left) != 2 or len(right) != 2
                or left[1] != left[0]+1 or right[1] != right[0]+1
                or len(edges) != 3):
            raise ValueError("Not a consecutive three-edge bridge")
        i, k = left
        j, l = right
        forward = {(i, j), (k, l), (k, j)}
        reverse = {(i, j), (k, l), (i, l)}
        if edges == forward:
            a, b = (k, "prefix"), (j, "suffix")
            own_a, own_b = (i, "suffix"), (l, "prefix")
        elif edges == reverse:
            a, b = (i, "suffix"), (l, "prefix")
            own_a, own_b = (k, "prefix"), (j, "suffix")
        else:
            raise ValueError("Bridge has unsupported geometry")
        table = self.tables.get(scale)
        if table is None:
            return None
        ai, bi, matrix, av, bv = table
        # Both competing diagonal boundary choices and the opposite cross
        # must be measurable. Missing windows never act as negative scores.
        if a not in ai or own_a not in ai or b not in bi or own_b not in bi:
            return None
        x, y, ox, oy = ai[a], bi[b], ai[own_a], bi[own_b]
        score = float(matrix[x, y])
        outside = [float(matrix[x, c]) for key, c in bi.items() if key[0] not in right]
        outside += [float(matrix[r, y]) for key, r in ai.items() if key[0] not in left]
        features = dict(
            cosine=score,
            localMargin=min(score-float(matrix[x, oy]),
                            score-float(matrix[ox, y])),
            oppositeMargin=score-float(matrix[ox, oy]),
            outsideMargin=min((score-v for v in outside), default=float("inf")),
            globalLoss=max(float(matrix[x, :].max())-score,
                           float(matrix[:, y].max())-score),
        )
        return features, (av[x].span, bv[y].span)


@dataclass(frozen=True)
class Policy:
    cosine: float = .80
    local_margin: float = .015
    opposite_margin: float = .015
    global_loss: float = .025
    outside_margin: float = .005
    anchor_margin: float = .0
    gap_margin: float = -.015
    min_distinct: int = 2

    def __post_init__(self):
        if (not all(np.isfinite(v) for v in (self.cosine, self.local_margin,
                    self.opposite_margin, self.global_loss, self.outside_margin,
                    self.anchor_margin, self.gap_margin))
                or not -1 <= self.cosine <= 1
                or min(self.local_margin, self.opposite_margin,
                       self.global_loss, self.outside_margin, self.anchor_margin) < 0
                or type(self.min_distinct) is not int
                or not 1 <= self.min_distinct <= len(WIDTHS)+1):
            raise ValueError("Invalid policy")


def _supports(features, policy):
    return (features["cosine"] >= policy.cosine
            and features["localMargin"] > policy.local_margin
            and features["oppositeMargin"] > policy.opposite_margin
            and features["globalLoss"] <= policy.global_loss
            and features["outsideMargin"] > policy.outside_margin)


def _distinct(pairs):
    """Maximum support with distinct actual spans on BOTH sides.

    E.g. a two-word edge that is also the entire clause is one vote.
    At most four scales: exhaustively check the small bipartite matching.
    """
    from itertools import combinations
    for size in range(len(pairs), 0, -1):
        for group in combinations(pairs, size):
            if (len({a for a, _ in group}) == size
                    and len({b for _, b in group}) == size):
                return size
    return 0


def corroborate(base, previous, candidates, raw, normalized, policy):
    """Preserve prior links; add only unambiguous three-edge consensus.

    Candidates come from the existing anchor/closed-gap geometry generator.
    Its long-window semantic thresholds intentionally do not gate the short
    evidence. Missing-diagonal proposals still require trimmed interior support.
    """
    if not base <= previous:
        raise ValueError("Missing reciprocal baseline")
    if (raw.n, raw.m) != (normalized.n, normalized.m):
        raise ValueError("View shape mismatch")
    eligible = {}
    for edges, geometry in candidates:
        edges = frozenset(edges)
        if edges <= previous:
            continue
        if geometry["anchorMargin"] <= policy.anchor_margin:
            continue
        if geometry["closedGap"] and geometry["gapMargin"] <= policy.gap_margin:
            continue
        left = {i for i, _ in edges}
        right = {j for _, j in edges}
        if any((i in left or j in right) and (i, j) not in edges
               for i, j in previous):
            continue
        # The two representations must agree at the SAME scale and on the
        # SAME raw spans; consensus across unrelated scales is not evidence.
        votes = []
        for scale in (*map(str, WIDTHS), "clause"):
            r = raw.evidence(edges, scale)
            n = normalized.evidence(edges, scale)
            if r is not None and n is not None:
                if r[1] != n[1]:
                    raise ValueError("Raw and normalized span mismatch")
                if _supports(r[0], policy) and _supports(n[0], policy):
                    votes.append(r[1])
        if _distinct(votes) >= policy.min_distinct:
            eligible[edges] = (left, right)
    out = set(previous)
    for edges, (left, right) in eligible.items():
        if not any(other != edges and (left & a or right & b)
                   for other, (a, b) in eligible.items()):
            out.update(edges)
    return out
