"""Generate Arabic and Hebrew/Aramaic reader entries from the HQ registries.

Call rows('hq-arabic'|'hq-hebrew', repository_root) from generate_works.py,
or directly to emit the two Dart row files. The original TEI is preserved in
the dataset but the reader lists Galen's checked plain-text reading variant once.
"""
import hashlib
import json
from pathlib import Path
import re
import sys
import runpy

ROOT = Path(__file__).resolve().parent.parent

def rows(collection, root=ROOT):
    ar = collection == "hq-arabic"
    if not ar and collection != "hq-hebrew":
        raise ValueError("unknown HQ collection")
    if ar:
        r = json.loads((root / "tool/hq_etext_works.json").read_text())
        extra = json.loads((root / "tool/hq_arabic_prose_supplement.json").read_text())
        registry = (root / "tool/hq_arabic_classical_supplement.json").read_bytes()
        pin = json.loads((root / "tool/hq_arabic_classical_revision.json").read_text())
        if (hashlib.sha256(registry).hexdigest() != pin["registry_sha256"] or
                not re.fullmatch(r"[0-9a-f]{40}", pin["revision"])):
            raise ValueError("unverified classical Arabic supplement pin")
        classical = [dict(x, revision=pin["revision"]) for x in json.loads(registry)["books"]]
        dense_registry = (root / "tool/hq_arabic_dense_supplement.json").read_bytes()
        dense_pin = json.loads((root / "tool/hq_arabic_dense_revision.json").read_text())
        if (hashlib.sha256(dense_registry).hexdigest() != dense_pin["registry_sha256"] or
                not re.fullmatch(r"[0-9a-f]{40}", dense_pin["revision"])):
            raise ValueError("unverified dense Arabic supplement pin")
        dense = [dict(x, revision=dense_pin["revision"]) for x in json.loads(dense_registry)["books"]]
        source = r["books"] + [x for x in r["tei"] if x["format"] == "txt"] + extra["books"] + classical + dense
    else:
        source = json.loads((root / "tool/hq_hebrew_works.json").read_text())["works"]
        rights = runpy.run_path(str(ROOT / "tool" / "judaica_rights_holds.py"))
        held = rights["holds"](root / "tool")
        source = [x for x in source if not rights["pinned_held"](held, "hq-hebrew." + x["id"], x)]
    for x in source:
        if ar:
            if "booknr" in x:
                title = x["source_title"]
                edition = f"{x['metadata']['author']} · Hindawi / Arabic E-Book Corpus v1"
                if not x["work"].startswith("hindawi-"):
                    edition += " · " + x["work_title"]
                credit = ("Hindawi Foundation; Andreas Hallberg, The Arabic E-Book Corpus v1 (2024), "
                          "https://doi.org/10.5878/7rbh-gy93, CC BY 4.0.")
                if x["metadata"]["translation"] == "TRUE":
                    if not x.get("translator") or not x.get("reviewer") or not x.get("credit"):
                        raise ValueError("reader translation attribution missing")
                    edition += " · Modern Arabic translation"
                    credit = x["credit"]
                elif x.get("credit"):
                    credit = x["credit"]
                ident = x["booknr"]
                group = x["metadata"]["category.main"]
            else:
                title = x["work_title"]
                edition = "Graeco-Arabic Studies (2017), scholarly reading text"
                credit = ("Galen; Peter E. Pormann, Kamran I. Karimullah, Nicola Carpentieri, Taro Mimura, "
                          "Emily Selove, Aileen Das, Hammood Obaid (transcription/correction); "
                          "Uwe Vagelpohl (XML tagging); University of Manchester, CC BY 4.0.")
                ident = "galen-aphorisms"
                group = "medicine"
            licence, lang, url = "CC-BY-4.0", "ar", x["source_url"]
            description = "Edited e-text; partial or unverified vowel marks. Original source preserved."
            if "historical_scope" in x:
                description += " " + x["historical_scope"]
        else:
            title, edition = x["title"], x["heTitle"] + " · " + x["source"]["versionTitle"]
            credit = f"{x['author_name']}, {title}, {edition}; Sefaria and edition contributors, public domain."
            ident, group = x["id"], x["categories"][0]
            licence, lang, url = "LicenseRef-Public-Domain", x["language"], x["source"]["url"]
            description = x["heTitle"] + ("; predominantly Aramaic, with Hebrew sections." if lang == "arc" else "; version-verified digital edition.")
        cells = [f"{collection}.{ident}", lang, max(1, round(x["bytes"]/1000)), x["author_name"],
                 title, edition, "|".join([x["path"],x["sha256"]]+([x["revision"]] if "revision" in x else [])), licence, credit,
                 "plain", "", "", group, description, url]
        cells = [re.sub(r"[\s\x00-\x1f\x7f-\x9f\u202a-\u202e]+", " ", str(c)).strip() for c in cells]
        if "'''" in "\t".join(cells):
            raise ValueError("unsafe Dart index row")
        yield cells
    if ar:
        for x in json.loads((root / "tool/arabic_plain_index.json").read_text()):
            yield ["hq-arabic." + x["id"].replace("/", "."), "ar", str(max(1, round(x["bytes"]/1000))),
                   x["author"], x["title"], "Thaqalayn", "|".join([x["path"], x["sha256"], x["revision"]]),
                   x["licence"], x["credit"], "plain", "", "", "thaqalayn", x["notes"], x["source_url"]]
    if ar and (root / "tool/hallberg_scta_reader.json").is_file():
        yield from runpy.run_path(str(root / "tool/hallberg_reader_index.py"))["rows"]("hq-arabic", root)


def main():
    source=Path(sys.argv[1]) if len(sys.argv)>1 else ROOT
    target=Path(sys.argv[2]) if len(sys.argv)>2 else ROOT
    out=target/"packages/folio_import/lib/src/works"
    out.mkdir(parents=True,exist_ok=True)
    for name in ("hq-arabic","hq-hebrew"):
        file=out/(name.replace("-","_")+".g.dart")
        body="\n".join("\t".join(row) for row in rows(name,source))
        file.write_text("// Made by tool/generate_works.py. Do not change by hand.\n\nconst rows = r'''\n"+body+"\n''';\n",encoding="utf-8")
        print(name,len(body.splitlines()),"reader entries")
if __name__=="__main__":main()
