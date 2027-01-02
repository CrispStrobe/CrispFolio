"""Rank possible parallels. Scores are retrieval evidence, never attribution."""
from collections import Counter
import math
import re
import unicodedata
import numpy as np


def tokens(text):
    s = unicodedata.normalize("NFKD", text.casefold())
    s = "".join(c for c in s if not unicodedata.combining(c))
    return re.findall(r"[^\W\d_]+", s.translate(str.maketrans({"v":"u","j":"i","æ":"ae","œ":"oe"})))


class PassageIndex:
    """Exact scan reference implementation. A source may have multiple windows."""
    def __init__(self, ids, texts, vectors):
        if len(ids) != len(texts) or len(ids) != len(vectors) or not ids:
            raise ValueError("Missing or misordered source rows")
        self.ids = ids
        self.vectors = vectors
        self.texts = texts
        self.words = [tokens(t) for t in texts]
        df = Counter(w for row in self.words for w in set(row))
        self.weights = {w:math.log((len(ids)+1)/(n+1)) for w,n in df.items()}

    def rank(self, query, vector, limit=5, method="hybrid"):
        words = tokens(query)
        if not words or limit < 1:
            return []
        query_set = set(words)
        pairs = set(zip(words, words[1:]))
        weights = {w:self.weights.get(w, math.log(len(self.ids)+1)) for w in query_set}
        total = sum(weights.values()) or 1
        cosine = self.vectors @ vector
        hits = {}
        for i, row in enumerate(self.words):
            shared = query_set.intersection(row)
            coverage = sum(weights[w] for w in sorted(shared))/total
            ordered = len(pairs.intersection(zip(row,row[1:])))/max(1,len(pairs)) if shared else 0
            lex = .7*coverage + .3*ordered
            semantic = float(cosine[i])
            score = {"semantic":semantic, "lexical":lex, "hybrid":semantic+.25*lex}[method]
            key = self.ids[i]
            if key not in hits or score > hits[key]["score"]:
                hits[key] = dict(source=key, window=i, score=score, cosine=semantic,
                                 shared=sorted(shared), coverage=coverage, bigrams=ordered)
        return sorted(hits.values(),key=lambda h:-h["score"])[:limit]


def competing_sources(query, vector, primary, alternative, encode_text, limit=3):
    """Show direct and mediated candidates. No inference of borrowing direction."""
    direct = alternative.rank(query, vector, limit)
    ids = {h["source"] for h in direct}
    paths = []
    for hit in primary.rank(query, vector, limit):
        i = hit["window"]
        parallel = alternative.rank(primary.texts[i], primary.vectors[i], limit)
        common = ids.intersection(h["source"] for h in parallel)
        shared = set().union(*(set(h["shared"]) for h in direct if h["source"] in common))
        shared.intersection_update(primary.words[i])
        residual = " ".join(w for w in tokens(query) if w not in shared)
        reranked = None
        if common and len(tokens(residual)) >= 4:
            reranked = primary.rank(residual, encode_text(residual), limit)
        paths.append(dict(candidate=hit, sharedSources=sorted(common),
                          maskedWords=sorted(shared), residualHits=reranked))
    return dict(alternatives=direct, paths=paths)


if __name__ == "__main__":
    import argparse
    import json
    from pathlib import Path
    from reuse_encoder import encode

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("index", type=Path)
    parser.add_argument("model", type=Path)
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--build", type=Path, help="Local JSONL rows with id and text")
    group.add_argument("--query", help="Unattributed passage")
    parser.add_argument("--limit", type=int, default=5)
    args = parser.parse_args()
    if args.build:
        rows = [json.loads(line) for line in args.build.read_text(encoding="utf-8").splitlines()]
        ids, texts = [], []
        for row in rows:
            words = row["text"].split()
            for i in range(0,len(words),16):
                ids.append(str(row["id"]))
                texts.append(" ".join(words[i:i+32]))
                if i+32 >= len(words):
                    break
        if not ids:
            parser.error("No source passages")
        vectors = encode(texts, args.model)
        with args.index.open("xb") as f:
            np.savez(f, ids=ids, texts=texts, vectors=vectors)
    else:
        with np.load(args.index, allow_pickle=False) as data:
            index = PassageIndex(data["ids"].tolist(),data["texts"].tolist(),data["vectors"])
            for hit in index.rank(args.query,encode([args.query],args.model)[0],args.limit):
                print(json.dumps(dict(hit, status="candidate"), ensure_ascii=False))
