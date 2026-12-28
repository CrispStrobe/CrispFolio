"""Audit and mirror a bounded LTA expansion; only explicitly approved XML, never images."""
import argparse
from collections import Counter
import json
from pathlib import Path
import re
import time
import urllib.request

from mirror_medieval_priority import materialize, publish, sha, xml, NS, NC, REPO, checked_tei
from mirror_medieval_texts import fetch

REGISTRY = Path(__file__).with_name("medieval_lta_expansion_audit.json")
BASE = "https://lta.bbaw.de/text/xml/"
GRANTS = {NC: "CC-BY-NC-4.0"}
LANG = "{http://www.w3.org/XML/1998/namespace}lang"
# The upstream Corpus Thomisticum pages claim all rights reserved for their
# editions. Do not equate an LTA export flag with clearance of this conflict.
HOLD = {
    "50508_al_inpol": "https://www.corpusthomisticum.org/xpo03.html",
    "50509_aq_sente": "https://www.corpusthomisticum.org/cpo.html",
    "5905_aq_dereg": "https://www.corpusthomisticum.org/",
}
WORK_IDS = {"50518_ro_tract": "de-ecclesiastica-potestate",
            "53933_le_decur": "de-cura-reipublicae-et-sorte-principantis"}
UNAMBIGUOUS = {"lta-unique-wf", "lta-multiple-wfs-unique-lemma"}


def norm(e):
    return " ".join("".join(e.itertext()).split()) if e is not None else ""


def fields(root):
    h = root.find(NS+"teiHeader")
    if h is None:
        raise ValueError("missing root header")
    stmt = h.find(".//"+NS+"titleStmt")
    authors = stmt.findall(NS+"author")
    if len(authors) != 1:
        raise ValueError("ambiguous author")
    author = authors[0]
    latin = next((norm(p) for p in author.findall(NS+"persName") if p.get(LANG) == "la"), None)
    titles = [norm(t) for t in stmt.findall(NS+"title") if t.get("type") == "main"]
    editions = [norm(t) for t in h.findall(".//"+NS+"biblStruct/"+NS+"monogr/"+NS+"title")
                if t.get("type") == "short"]
    if len(titles) != 1 or len(editions) != 1 or not latin:
        raise ValueError("missing edition identity")
    export = [norm(c) for c in h.findall(".//"+NS+"classCode")
              if c.get("scheme") == "https://lta.bbaw.de/schemes/LTA_Export"]
    if export != ["true"]:
        raise ValueError("LTA export not explicitly enabled")
    language = [l.get("ident") for l in h.findall(".//"+NS+"langUsage/"+NS+"language")]
    if language != ["la"]:
        raise ValueError("not a uniquely Latin edition")
    grants = [(l.get("target") or "").rstrip("/") for l in h.findall(".//"+NS+"licence")]
    if len(grants) != 1 or grants[0] not in GRANTS:
        raise ValueError("missing or unsupported edition-level grant")
    checked = dict(author=latin, title=titles[0], edition=editions[0], licence=GRANTS[grants[0]],
                   rights_uri=grants[0]+"/", export=True, author_ref=author.get("ref", ""),
                   editorial_decl=" ".join(norm(p) for p in h.findall(".//"+NS+"editorialDecl/"+NS+"p")),
                   source_refs=sorted({r.get("target") for r in h.findall(".//"+NS+"sourceDesc//"+NS+"ref")
                                       if r.get("target")}))
    words = [w for body in root.iter(NS+"body") for w in body.iter(NS+"w")]
    if not words:
        raise ValueError("missing source tokens")
    checked.update(words=len(words), annotation_status=dict(sorted(Counter(
        w.get("status", "unspecified") for w in words).items())),
        candidate_lemmas=sum(w.get("status") in UNAMBIGUOUS and
                             bool(re.fullmatch(r"[^@\s]+@[^@\s]+", w.get("info", ""))) for w in words),
        page_marks=sum(1 for _ in root.iter(NS+"pb")), column_marks=sum(1 for _ in root.iter(NS+"cb")),
        divisions=sum(1 for _ in root.iter(NS+"div")))
    return checked


def inspect(raw):
    # Reject unsafe XML, non-TEI, conflicting rights, and empty body.
    root = checked_tei(raw, NC)
    return fields(root)


def slug(s):
    v = re.sub(r"[^a-z0-9]+", "-", s.lower()).strip("-")
    if not v:
        raise ValueError("empty slug")
    return v


def audit(candidates, cached, existing):
    old = set()
    if existing:
        old = {json.loads(line).get("sha256") for line in existing.read_text().splitlines() if line}
    out, seen = [], set()
    for c in candidates:
        ident = c["id"]
        if not re.fullmatch(r"[a-zA-Z0-9_]+", ident) or ident in seen:
            raise ValueError("invalid or duplicate LTA identifier")
        seen.add(ident)
        raw = (cached/(ident+".xml")).read_bytes()
        details = inspect(raw)
        digest = sha(raw)
        decision = "publish-tier-b"
        if digest in old:
            decision = "duplicate-bytes"
        if ident in HOLD:
            decision = "hold-upstream-rights"
        row = dict(id=ident, author_id=c["author_id"], catalogue_author=c["author"],
                   catalogue_title=c["title"], record=c["record"], source_url=BASE+ident,
                   sha256=digest, bytes=len(raw), decision=decision,
                   work_id=WORK_IDS.get(ident, slug(details["title"])), **details)
        if ident in HOLD:
            row.update(hold_evidence=HOLD[ident],
                       hold_reason="Corpus Thomisticum source edition claims all rights reserved; reconcile LTA grant.")
        out.append(row)
        old.add(digest)
        print(ident, decision, details["words"], flush=True)
    return {"checked":"2026-12-28","catalogue":"https://lta.bbaw.de/list/by/author",
            "scope":"52 selected theological, mystical and scholastic/political editions; not all LTA.",
            "notes":"LTA word-form links are automatic or source-declared, not independently corrected. PL witnesses are analytical main readings, not diplomatic or full critical editions.",
            "editions":out}


def rows_from(registry, cached=None):
    seen = set()
    for e in registry["editions"]:
        if e["decision"] != "publish-tier-b":
            continue
        ident = e["id"]
        if (ident in HOLD or ident in seen or not re.fullmatch(r"[a-zA-Z0-9_]+", ident)
                or e["source_url"] != BASE+ident or e["rights_uri"] != NC+"/"
                or e["licence"] != GRANTS[NC] or not e["export"]
                or e["work_id"] != WORK_IDS.get(ident, slug(e["title"]))):
            raise ValueError("unapproved LTA entry: "+ident)
        seen.add(ident)
        raw = (cached/(ident+".xml")).read_bytes() if cached else fetch(BASE+ident, "lta.bbaw.de")
        if len(raw) != e["bytes"] or sha(raw) != e["sha256"]:
            raise ValueError("reviewed LTA payload changed: "+ident)
        details = inspect(raw)
        if any(e.get(k) != v for k,v in details.items()):
            raise ValueError("reviewed LTA header or counts changed: "+ident)
        # Preserve provider edition and distinguish from the underlying printed text.
        quality = "annotated-analytical-tei" if "does not replace" in e["editorial_decl"] else "annotated-edition-tei"
        note = ("LTA annotated reading, not a fully verified critical edition; "
                f'{e["words"]} source <w> elements, {e["candidate_lemmas"]} single-lemma status links. '
                "Automatic analyses may be wrong. See TEI header for editorial method and source coverage.")
        if quality == "annotated-analytical-tei":
            note += " PL-derived main reading; brackets, hyphenation and quotation marks removed by LTA."
        meta = dict(author_id=e["author_id"],author=e["author"],work=e["work_id"],title=e["title"],
                    source="lta-"+ident.replace("_","-"),edition=e["edition"],year="",
                    credit=f'{e["author"]}, {e["edition"]}; Latin Text Archive, BBAW, CC BY-NC 4.0',
                    source_url=e["record"],rights_uri=e["rights_uri"],rights_evidence=e["source_url"])
        common,v,data = materialize(meta,[(dict(variant="la-tei",format="xml",url=e["source_url"]),raw)],
                                    quality,e["licence"],note)[0]
        v.update(tier="B", language="la")
        print("Validated",ident,v["bytes"],flush=True)
        yield common,v,data


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--audit-candidates", type=Path)
    p.add_argument("--cached", type=Path)
    p.add_argument("--existing-variants", type=Path)
    p.add_argument("--publish",action="store_true")
    args = p.parse_args()
    if args.audit_candidates:
        if not args.cached:
            p.error("--audit-candidates requires --cached")
        result = audit(json.loads(args.audit_candidates.read_text()),args.cached,args.existing_variants)
        REGISTRY.write_text(json.dumps(result,indent=2,ensure_ascii=False)+"\n")
        return
    rows = list(rows_from(json.loads(REGISTRY.read_text()),args.cached))
    if not rows:
        raise ValueError("empty publication")
    if args.publish:
        from huggingface_hub.utils import HfHubHTTPError
        for attempt in range(3):
            try:
                revision = publish(rows,REGISTRY)
                break
            except HfHubHTTPError as exc:
                if attempt==2 or exc.response.status_code not in (409,412):
                    raise
                time.sleep(3*(attempt+1))
        # A separate no-credentials HTTPS download at the returned revision.
        for _,v,_ in rows:
            url=f'https://huggingface.co/datasets/{REPO}/resolve/{revision}/{v["path"]}'
            with urllib.request.urlopen(url,timeout=300) as f:
                data=f.read()
            if len(data)!=v["bytes"] or sha(data)!=v["sha256"]:
                raise ValueError("independent read-back mismatch "+v["path"])
        print("Independent verification passed",len(rows),revision,flush=True)


if __name__=="__main__":
    main()
