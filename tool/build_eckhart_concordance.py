#!/usr/bin/env python3
"""Compile pure factual bibliographic concordance for Meister Eckhart's German works.

Maps canonical Quint/Steer DW numbers (DW 1-4,2: Pr. 1-117; DW 5: treatises),
Franz Pfeiffer (1857), Philipp Strauch Paradisus anime intelligentis (1919),
Franz Jostes (1895), Eduard Sievers (1872), Claud Field (1909), and C. de B. Evans
(1924/1931) together with Vulgate theme verses, biblical references, and DW
authenticity strata.

Only non-copyrightable factual bibliographic identifiers and medieval Vulgate/MHG
theme incipits are recorded; no modern commentary or translations are copied.
"""
from __future__ import annotations

import json
import re
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "tool" / "eckhart_concordance.json"
UA = {"User-Agent": "CrispFolio scholarly bibliography compiler/1.0"}

# Verified Paradisus anime intelligentis (Strauch 1919) -> DW mapping (all 32 Eckhart sermons)
PARADISUS_TO_DW: dict[int, str] = {
    1: "87", 4: "38", 8: "88", 10: "89", 15: "90", 16: "91",
    19: "7", 20: "19", 21: "37", 22: "43", 24: "20b", 26: "56",
    27: "92", 28: "70", 33: "9", 34: "32", 36: "60", 37: "93",
    42: "94", 46: "95", 47: "96", 48: "82", 49: "33", 50: "97",
    51: "72", 55: "98", 56: "115", 57: "84", 58: "85", 59: "80",
    60: "116", 61: "57",
}

# Text-verified Claud Field (1909, English Wikisource eckhart-sermons-field-en) -> canonical mapping
# Cross-checked directly against field_1909.txt opening lines and Pfeiffer 1857 / DW incipits:
#   I.   Joh 6,44  ("The Attractive Power of God")   -> Pf. 68 ("Nemo potest ad me venire")
#   II.  Lk 21,31  ("The Nearness of the Kingdom")   -> DW 68 / Pf. 69 ("Scitote, quia prope est regnum dei")
#   III. Lk 1,28   ("The Angel's Greeting")          -> DW 22 / Pf. 88 ("Ave, gratia plena")
#   IV.  Sir 24,30 ("True Hearing")                  -> DW 12 / Pf. 96 ("Qui audit me")
#   VI.  Lk 10,42  ("Sanctification")                -> DW V treatise Von abegescheidenheit / Pf. Tr. IX
#        ("I have read many writings both of heathen philosophers and inspired prophets...")
#   (Field V and VII are abridged/composite 19th-c. selections and remain deliberately unlinked until collated.)
FIELD_1909_META: list[dict[str, str]] = [
    {"field": "I", "title": "The Attractive Power of God", "bible_ref": "Joh 6,44", "pfeiffer": "68"},
    {"field": "II", "title": "The Nearness of the Kingdom", "bible_ref": "Lk 21,31", "dw": "68"},
    {"field": "III", "title": "The Angel's Greeting", "bible_ref": "Lk 1,28", "dw": "22"},
    {"field": "IV", "title": "True Hearing", "bible_ref": "Sir 24,30", "dw": "12"},
]

# Authentic German Treatises (DW V)
DW5_TREATISES: list[dict[str, object]] = [
    {
        "id": "eckhart.tr.dw5.bgt",
        "kind": "treatise",
        "canonical_title": "Daz buoch der götlîchen trœstunge (Liber Benedictus I)",
        "dw": "DW V, 3-61",
        "dw_volume": "DW 5",
        "dw_editor": "Quint",
        "pfeiffer": "Tr. V (419-461)",
        "evans": "Tr. V",
        "field_1909": None,
        "bible_ref": "2 Kor 1,3",
        "latin_lemma": "Benedictus Deus et pater domini nostri Iesu Christi",
        "authenticity": "DW 5 (attested in Responsio & In agro dominico)",
    },
    {
        "id": "eckhart.tr.dw5.vem",
        "kind": "treatise",
        "canonical_title": "Von dem edlen menschen (Liber Benedictus II)",
        "dw": "DW V, 109-119",
        "dw_volume": "DW 5",
        "dw_editor": "Quint",
        "pfeiffer": "Tr. V (461-470)",
        "evans": "Tr. V (part 2)",
        "field_1909": None,
        "bible_ref": "Lk 19,12",
        "latin_lemma": "Homo quidam nobilis abiit in regionem longinquam",
        "authenticity": "DW 5 (attested in Responsio & In agro dominico)",
    },
    {
        "id": "eckhart.tr.dw5.rdu",
        "kind": "treatise",
        "canonical_title": "Die rede der underscheidunge (Erfurter Reden)",
        "dw": "DW V, 185-309",
        "dw_volume": "DW 5",
        "dw_editor": "Quint",
        "pfeiffer": "Tr. XVII (543-578)",
        "evans": "Tr. XVII",
        "field_1909": None,
        "bible_ref": "",
        "latin_lemma": "Daz sint die rede, die der vicarius von türingen...",
        "authenticity": "DW 5 (59 manuscript witnesses; Erfurt priorate 1294-1298)",
    },
    {
        "id": "eckhart.tr.dw5.vab",
        "kind": "treatise",
        "canonical_title": "Von abegescheidenheit",
        "dw": "DW V, 400-434",
        "dw_volume": "DW 5",
        "dw_editor": "Quint",
        "pfeiffer": "Tr. IX (483-493)",
        "evans": "Tr. IX",
        "field_1909": "VI",
        "bible_ref": "",
        "latin_lemma": "Ich hân vil geschrift gelesen beidiu von heidenischen meistern und von prophêten",
        "authenticity": "DW 5 (32 manuscript witnesses; authenticity debated by some scholars)",
    },
]


def fetch(url: str) -> str:
    return urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=30).read().decode("utf-8", errors="replace")


def strip_tags(s: str) -> str:
    return re.sub(r"\s+", " ", re.sub(r"<[^>]+>", " ", s)).strip()


def parse_pfeiffer_sermons(raw_pf: str) -> list[dict[str, str]]:
    for tbl in re.findall(r"<table[^>]*>(.*?)</table>", raw_pf, flags=re.S | re.I):
        if "Dum medium silentium" not in tbl:
            continue
        tds = re.findall(r"<t[dh][^>]*>(.*?)</t[dh]>", tbl, flags=re.S | re.I)
        nrs = [strip_tags(x) for x in re.split(r"<br\s*/?>", tds[8], flags=re.I)]
        txts = [strip_tags(x) for x in re.split(r"<br\s*/?>", tds[9], flags=re.I)]
        pgs = [strip_tags(x) for x in re.split(r"<br\s*/?>", tds[10], flags=re.I)]
        arr_m = re.search(r"new Array\((.*?)\)", tds[11], flags=re.S)
        tokens = re.findall(r"'([^']*)'|(\b1\b)", arr_m.group(1))
        dw_rows: list[str] = []
        cur: list[str] = []
        for s, sep in tokens:
            if sep == "1":
                dw_rows.append(" / ".join(cur))
                cur = []
            else:
                cur.append(s)
        if cur:
            dw_rows.append(" / ".join(cur))
        out = []
        for i, nr_raw in enumerate(nrs):
            nr = nr_raw.strip("() ")
            if not nr:
                continue
            dw = dw_rows[i] if i < len(dw_rows) else ""
            out.append({
                "pfeiffer": nr,
                "theme": txts[i] if i < len(txts) else "",
                "pfeiffer_pages": pgs[i] if i < len(pgs) else "",
                "dw_raw": dw,
            })
        return out
    raise RuntimeError("Could not locate Pfeiffer sermons table")


def parse_dw_sermons(raw_pr: str) -> dict[str, dict[str, object]]:
    # Matches <br><b>Q 1</b> - <b>...</b>, <br><a href="...">Q 2</a> - <b>...</b>,
    # and multi-redaction entries like <br><b>S 90</b> (A,B) - <b>...</b> or <b>Q 54a/54b</b>
    pat = re.compile(
        r"<br>\s*(?:<b>|<a[^>]*>)\s*(?:<a[^>]*>)?([QS])\s+(\d+[ab]?(?:/\d+[ab]?)?)(?:</a>)?\s*(?:</b>|</a>)(?:\s*\([A-D,\s]+\))?\s*-\s*<b[^>]*>(.*?)</b>",
        flags=re.S,
    )
    matches = list(pat.finditer(raw_pr))
    out: dict[str, dict[str, object]] = {}
    for idx, m in enumerate(matches):
        ed, num, hdr_html = m.group(1), m.group(2), m.group(3)
        end = matches[idx + 1].start() if idx + 1 < len(matches) else len(raw_pr)
        block = raw_pr[m.start():min(end, m.start() + 1800)]
        hdr = strip_tags(hdr_html)
        pf_m = re.search(r"Pf\.\s*([0-9]+(?:,[12])?(?:[ab])?)", hdr)
        par_m = re.search(r"Par\.\s*an\.\s*(\d+)", hdr)
        jost_m = re.search(r"Jostes\s*(\d+)", hdr)
        siev_m = re.search(r"Sievers\s*(\d+)", hdr)
        dw_vol_m = re.search(r"DW\s*([1-4](?:,[12])?)", hdr)
        lat_m = re.search(r"<p>&nbsp;&nbsp;<i>(.*?)</i>", block, flags=re.S)
        latin_lemma = strip_tags(lat_m.group(1)) if lat_m else ""
        bib_m = re.search(r"\(([1-4]?\s*[A-ZÄÖÜ][a-zäöü]+\.?\s*\d+[,.:]\s*\d+(?:[-–]\d+)?)\)", block[:1300])
        bible_ref = bib_m.group(1).strip() if bib_m else ""
        base_n = int(re.match(r"(\d+)", num).group(1))
        if base_n <= 16:
            stratum = "DW Abt. 1 (attested in Responsio)"
        elif base_n <= 24:
            stratum = "DW Abt. 2 (paralleled in Latin Opus sermonum)"
        elif base_n <= 59:
            stratum = "DW Abt. 3 (linked to DW 1/5 and LW)"
        elif base_n <= 86:
            stratum = "DW Abt. 4 (cross-referenced / stylistically attested)"
        else:
            stratum = "DW Abt. 5 (Steer DW IV transmission-historical)"
        out[num] = {
            "dw": num,
            "dw_editor": "Quint" if ed == "Q" else "Steer",
            "dw_volume": f"DW {dw_vol_m.group(1)}" if dw_vol_m else ("DW 4,1" if 87 <= base_n <= 105 else "DW 4,2" if base_n >= 106 else ""),
            "pfeiffer": pf_m.group(1) if pf_m else None,
            "paradisus": int(par_m.group(1)) if par_m else None,
            "jostes": int(jost_m.group(1)) if jost_m else None,
            "sievers": int(siev_m.group(1)) if siev_m else None,
            "latin_lemma": latin_lemma,
            "bible_ref": bible_ref,
            "authenticity": stratum,
        }
    return out


def dw_sort_key(dw: str) -> tuple[int, str]:
    m = re.match(r"^(\d+)([ab]?)$", dw)
    return (int(m.group(1)), m.group(2)) if m else (9999, dw)


def pf_sort_key(pf: str) -> tuple[int, int]:
    m = re.match(r"^(\d+)(?:,(\d+))?", pf)
    return (int(m.group(1)), int(m.group(2) or 0)) if m else (9999, 0)


def main() -> None:
    raw_pf = fetch("http://www.eckhart.de/pfeiffer.htm")
    raw_pr = fetch("http://www.eckhart.de/predigt.htm")
    pf_list = parse_pfeiffer_sermons(raw_pf)
    dw_map = parse_dw_sermons(raw_pr)

    # Backfill Paradisus mapping where verified
    for par_num, dw_id in PARADISUS_TO_DW.items():
        if dw_id in dw_map and not dw_map[dw_id].get("paradisus"):
            dw_map[dw_id]["paradisus"] = par_num

    # Build lookup from DW -> Pfeiffer entry
    pf_by_dw: dict[str, dict[str, str]] = {}
    pf_only: list[dict[str, str]] = []
    for row in pf_list:
        dw_raw = row["dw_raw"].strip()
        if dw_raw:
            # e.g. 'S101' or 'Q5b'
            m = re.match(r"^[QS](\d+[ab]?)$", dw_raw)
            if m:
                dw_id = m.group(1)
                pf_by_dw[dw_id] = row
                if dw_id in dw_map and not dw_map[dw_id].get("pfeiffer"):
                    dw_map[dw_id]["pfeiffer"] = row["pfeiffer"]
            else:
                pf_only.append(row)
        else:
            pf_only.append(row)

    # Map Field 1909 sermons
    field_by_dw = {f["dw"]: f for f in FIELD_1909_META if "dw" in f}
    field_by_pf = {f["pfeiffer"]: f for f in FIELD_1909_META if "pfeiffer" in f}

    sermons: list[dict[str, object]] = []
    # 1. All canonical DW sermons (1..117)
    for dw_id in sorted(dw_map.keys(), key=dw_sort_key):
        e = dw_map[dw_id]
        pf_num = e.get("pfeiffer")
        pf_row = pf_by_dw.get(dw_id)
        f_meta = field_by_dw.get(dw_id) or (field_by_pf.get(str(pf_num)) if pf_num else None)
        sermons.append({
            "id": f"eckhart.pr.dw{dw_id}",
            "kind": "sermon",
            "dw": dw_id,
            "dw_volume": e["dw_volume"],
            "dw_editor": e["dw_editor"],
            "pfeiffer": pf_num,
            "pfeiffer_pages": pf_row["pfeiffer_pages"] if pf_row else None,
            "evans": pf_num if pf_num else None,
            "paradisus": e.get("paradisus"),
            "jostes": e.get("jostes"),
            "sievers": e.get("sievers"),
            "field_1909": f_meta["field"] if f_meta else None,
            "latin_lemma": e["latin_lemma"] or (pf_row["theme"] if pf_row else ""),
            "bible_ref": e["bible_ref"] or (f_meta["bible_ref"] if f_meta else ""),
            "authenticity": e["authenticity"],
        })

    # 2. Pfeiffer-only sermons (not admitted to DW 1-4,2; retained as historical Pfeiffer witnesses)
    represented_pf = {str(s["pfeiffer"]) for s in sermons if s.get("pfeiffer")}
    for row in sorted(pf_list, key=lambda r: pf_sort_key(r["pfeiffer"])):
        pf_num = row["pfeiffer"]
        if pf_num in represented_pf:
            continue
        f_meta = field_by_pf.get(pf_num)
        sermons.append({
            "id": f"eckhart.pr.pf{pf_num.replace(',', '_')}",
            "kind": "sermon",
            "dw": None,
            "dw_volume": None,
            "dw_editor": None,
            "pfeiffer": pf_num,
            "pfeiffer_pages": row["pfeiffer_pages"],
            "evans": pf_num,
            "paradisus": None,
            "jostes": None,
            "sievers": None,
            "field_1909": f_meta["field"] if f_meta else None,
            "latin_lemma": row["theme"],
            "bible_ref": f_meta["bible_ref"] if f_meta else "",
            "authenticity": "Pfeiffer 1857 historical attribution (not in DW 1-4,2)",
        })

    payload = {
        "schema": "crispfolio.eckhart-concordance.v1",
        "description": (
            "Factual multi-edition bibliographic concordance for Meister Eckhart's "
            "Middle High German sermons and treatises across Quint/Steer (DW), "
            "Franz Pfeiffer (1857), Philipp Strauch Paradisus anime intelligentis (1919), "
            "Franz Jostes (1895), Eduard Sievers (1872), Claud Field (1909), and "
            "C. de B. Evans (1924/1931)."
        ),
        "licence": "CC0-1.0",
        "sources_cited": [
            "Franz Pfeiffer, Deutsche Mystiker des vierzehnten Jahrhunderts II: Meister Eckhart (Leipzig 1857)",
            "Philipp Strauch, Paradisus anime intelligentis, DTM 30 (Berlin 1919)",
            "Franz Jostes, Meister Eckhart und seine Jünger (Freiburg i. Ü. 1895)",
            "Eduard Sievers, Predigten von Meister Eckhart, ZfdA 15 (1872)",
            "Josef Quint & Georg Steer, Meister Eckhart: Die deutschen Werke, Bd. I-V (Stuttgart 1936-2024)",
            "Claud Field, Meister Eckhart's Sermons (London 1909)",
            "Cross-checked against bibliographic indices at eckhart.de (factual numbering only)",
        ],
        "counts": {
            "total_entries": len(sermons) + len(DW5_TREATISES),
            "dw_sermons": sum(1 for s in sermons if s["dw"] is not None),
            "pfeiffer_only_sermons": sum(1 for s in sermons if s["dw"] is None),
            "pfeiffer_mapped_total": sum(1 for s in sermons if s["pfeiffer"] is not None),
            "paradisus_mapped": sum(1 for s in sermons if s["paradisus"] is not None),
            "field_1909_mapped": sum(1 for s in sermons if s["field_1909"] is not None),
            "treatises": len(DW5_TREATISES),
        },
        "sermons": sermons,
        "treatises": DW5_TREATISES,
    }
    OUT.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print("Wrote", OUT)
    print("Counts:", json.dumps(payload["counts"], indent=2))


if __name__ == "__main__":
    main()

