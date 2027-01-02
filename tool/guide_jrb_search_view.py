"""Produce an auxiliary Arabic-script search view; keep the Judeo-Arabic edition unchanged."""

import json, re, sys, unicodedata
from pathlib import Path

src = "אבגדהוזחטיךכלםמןנסעףפץצקרשת"
dst = "ابجدهوزحطيككلممننسعففصصقرست"
assert len(src) == len(dst)
base = str.maketrans(src, dst)
marked = {
    "ג": "غ",
    "ד": "ذ",
    "ז": "ظ",
    "ט": "ظ",
    "כ": "خ",
    "ך": "خ",
    "צ": "ض",
    "ץ": "ض",
    "ש": "ش",
    "ת": "ث",
}


def translit(s):
    s = "".join(
        c for c in unicodedata.normalize("NFKD", s) if not unicodedata.combining(c)
    )
    s = re.sub(r"([גדזטכךצץשת])['׳’]", lambda match: marked[match[1]], s)
    return s.translate(base)


def main():
    if len(sys.argv) != 2:
        raise SystemExit("Usage: guide_jrb_search_view.py openings.json")
    corpus = json.loads(Path(sys.argv[1]).read_text())
    for rows in corpus["jrb"].values():
        for row in rows:
            print(translit(row["opening"]))


if __name__ == "__main__":
    main()
