#!/usr/bin/env python3
"""Convert the LiLa RDF/Turtle Neulateinische Wortliste into compact JSON Lines.

The upstream Turtle file is pinned in tool/mirror_lexicon_sources.py. This reader
only handles the Turtle subset used by the generated LiLa export; it preserves
headwords, ordered senses, German definitions, citation abbreviations and
attestation quotations.
"""
from __future__ import annotations

import argparse
import json
import re
from pathlib import Path

PREFIXES: dict[str, str] = {}


class Lexer:
    def __init__(self, text: str):
        self.s = text
        self.i = 0
        self.n = len(text)

    def skip(self) -> None:
        while self.i < self.n:
            c = self.s[self.i]
            if c in " \t\r\n":
                self.i += 1
            elif c == "#":
                j = self.s.find("\n", self.i)
                self.i = self.n if j < 0 else j + 1
            else:
                break

    def token(self) -> str:
        self.skip()
        if self.i >= self.n:
            return ""
        c = self.s[self.i]
        if c in ".;,":
            self.i += 1
            return c
        if c == "<":
            j = self.s.find(">", self.i + 1)
            tok = self.s[self.i + 1:j]
            self.i = j + 1
            return "<" + tok + ">"
        if c == '"':
            out = []
            self.i += 1
            while self.i < self.n:
                c = self.s[self.i]
                if c == "\\":
                    self.i += 1
                    e = self.s[self.i] if self.i < self.n else ""
                    out.append({"n": "\n", "r": "\r", "t": "\t"}.get(e, e))
                elif c == '"':
                    self.i += 1
                    break
                else:
                    out.append(c)
                self.i += 1
            return '"' + "".join(out) + '"'
        j = self.i
        while j < self.n and self.s[j] not in " \t\r\n;,.()[<>]":
            j += 1
        tok = self.s[self.i:j]
        self.i = j
        return tok


def expand(tok: str) -> str:
    if tok.startswith("<") and tok.endswith(">"):
        return tok[1:-1]
    if tok.startswith('"'):
        return tok[1:-1]
    if ":" in tok:
        prefix, local = tok.split(":", 1)
        if prefix in PREFIXES:
            return PREFIXES[prefix] + local
    return tok


def parse_turtle(text: str) -> dict[str, dict[str, list[str]]]:
    global PREFIXES
    PREFIXES = {}
    lex = Lexer(text)
    triples: dict[str, dict[str, list[str]]] = {}
    while True:
        tok = lex.token()
        if not tok:
            break
        if tok == "@prefix":
            p = lex.token()
            iri = lex.token()
            lex.token()  # .
            PREFIXES[p[:-1]] = iri[1:-1]
            continue
        if tok.startswith("@"):
            # @base or other directive: skip to period
            while lex.token() not in ("", "."):
                pass
            continue
        subject = expand(tok)
        block = triples.setdefault(subject, {})
        while True:
            pred = expand(lex.token())
            objs = block.setdefault(pred, [])
            while True:
                o = lex.token()
                if o in ("", ".", ";"):
                    break
                if o == ",":
                    continue
                objs.append(expand(o))
                sep = lex.token()
                if sep in ("", ".", ";"):
                    if sep in ("", "."):
                        if sep == ".":
                            break
                        return triples
                    break
                if sep == ",":
                    continue
                # unexpected; put back not possible, treat as continuation
            sep = lex.token() if sep not in ("", ".", ";") else sep
            if sep == ";":
                continue
            if sep == ".":
                break
            if not sep:
                return triples
    return triples


def make_rows(triples: dict[str, dict[str, list[str]]]) -> list[dict]:
    def first(block: dict[str, list[str]], key: str) -> str:
        values = block.get(key) or []
        return values[0] if values else ""

    base = "http://lila-erc.eu/data/lexicalResources/NLW/id/"
    entries = []
    for subject, block in triples.items():
        if not subject.startswith(base + "LexicalEntry/"):
            continue
        headword = first(block, "http://www.w3.org/2000/01/rdf-schema#label")
        senses = []
        for sense_uri in block.get("http://www.w3.org/ns/lemon/ontolex#sense", []):
            sb = triples.get(sense_uri, {})
            definition = first(sb, "http://www.w3.org/2004/02/skos/core#definition")
            label = first(sb, "http://www.w3.org/2000/01/rdf-schema#label")
            if not definition:
                definition = label
            citations = []
            for c in sb.get("http://www.w3.org/nl/lemon/frac#citation", []):
                cb = triples.get(c, {})
                citation = first(cb, "http://www.w3.org/2000/01/rdf-schema#label") or first(
                    cb, "http://www.w3.org/2004/02/skos/core#definition"
                )
                if citation and citation not in citations:
                    citations.append(citation)
            attestations = []
            for a in sb.get("http://www.w3.org/nl/lemon/frac#attestation", []):
                ab = triples.get(a, {})
                quotation = first(ab, "http://www.w3.org/2004/02/skos/core#definition") or first(
                    ab, "http://www.w3.org/2000/01/rdf-schema#label"
                )
                if quotation:
                    attestations.append(quotation)
            senses.append(
                {
                    "definition": definition,
                    "label": label if label != definition else "",
                    "citations": citations,
                    "attestations": attestations,
                }
            )
        if not headword or not senses:
            continue
        rid = subject.rsplit("/", 1)[-1]
        entries.append(
            {
                "id": rid,
                "headword": headword,
                "senses": senses,
            }
        )
    entries.sort(key=lambda r: (int(re.sub(r"\D", "", r["id"]) or 0), r["id"]))
    return entries


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("turtle", type=Path)
    ap.add_argument("output", type=Path)
    args = ap.parse_args()
    text = args.turtle.read_text(encoding="utf-8")
    triples = parse_turtle(text)
    rows = make_rows(triples)
    with args.output.open("w", encoding="utf-8") as f:
        for row in rows:
            f.write(json.dumps(row, ensure_ascii=False, separators=(",", ":")) + "\n")
    print(f"{len(rows)} entries, {sum(len(r['senses']) for r in rows)} senses -> {args.output}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
