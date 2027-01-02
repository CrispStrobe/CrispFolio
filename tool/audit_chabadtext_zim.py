"""Audit only the pinned March 2026 ChabadText ZIM. No text export.

Run with Python and libzim 4.1.0 in a separate audit environment. The app
and the downloader have no ZIM dependency. Compare the archived footer of
each body page with the live page inventory. Omit media and contributor data.
"""
import argparse
from collections import Counter
import hashlib
import html
import json
from pathlib import Path
import re
from urllib.parse import parse_qs, unquote, urlsplit

HERE = Path(__file__).resolve().parent
SOURCE = "https://drive.google.com/file/d/1ZHMofhyfnODrSRanXHfDns7syW0ZJmMU/view"
INDEX = 'https://text.chabadpedia.com/index.php?title=חב%22דטקסט:אופליין&oldid=27352'
PIN = "aa6809c2102347ecff9870166b92c97985619eda1912f033826fcc4bc6058eb2"
REPORT = HERE / "chabadtext_zim_review.json"
GNU = "https://www.gnu.org/copyleft/fdl.html"


def inspect_footer(raw, title):
    parts = raw.decode("utf-8").split('class="zim-footer"')
    if len(parts) != 2:
        raise ValueError("missing or ambiguous archived footer")
    footer = parts[1].split("</div>", 1)[0]
    links = [html.unescape(s) for s in re.findall(r'href="([^"]+)"', footer)]
    if (len(links) != 2 or links[1] != GNU or "גרסה 1.3 או חדשה יותר" not in footer
            or "creativecommons" in footer.casefold()):
        raise ValueError("unrecognized archive rights notice")
    uri = urlsplit(links[0])
    params = parse_qs(uri.query, strict_parsing=True)
    ids = params.get("oldid", [])
    if (uri.scheme != "https" or uri.netloc != "text.chabadpedia.com"
            or uri.path.rstrip("/") != "/index.php" or len(ids) != 1
            or not re.fullmatch("[1-9][0-9]*", ids[0])
            or params.get("title") != [title.replace(" ", "_")]):
        raise ValueError("archive attribution mismatch: " + title)
    return int(ids[0])


def report(path):
    if path.stat().st_size != 16420315 or hashlib.sha256(path.read_bytes()).hexdigest() != PIN:
        raise ValueError("unreviewed ZIM file")
    from libzim.reader import Archive
    archive = Archive(str(path))
    if not archive.check() or archive.get_metadata("Source") != b"text.chabadpedia.com":
        raise ValueError("invalid archive")
    request = json.loads((HERE / "chabadtext_request.json").read_bytes())
    wanted = {p["title"]: (g["id"], p["oldid"]) for g in request["groups"] for p in g["pages"]}
    prefixes = tuple(g["title"] + "/" for g in request["groups"])
    if len(wanted) != 79:
        raise ValueError("review the changed scope")
    found, extra = {}, []
    for i in range(archive.all_entry_count):
        entry = archive.get_entry_by_id(i)
        title = unquote(entry.path).replace("_", " ")
        if entry.is_redirect or not title.startswith(prefixes):
            continue
        if title not in wanted:
            extra.append(title)
            continue
        if title in found:
            raise ValueError("duplicate " + title)
        raw = bytes(entry.get_item().content)
        rev = inspect_footer(raw, title)
        group, live = wanted[title]
        found[title] = dict(work=group, title=title, archive_oldid=rev, requested_oldid=live,
                            same_revision=rev == live, html_sha256=hashlib.sha256(raw).hexdigest())
    if found.keys() != wanted.keys():
        raise ValueError("incomplete page inventory")
    return dict(status="withheld", source=SOURCE, source_page=INDEX, sha256=PIN,
                date=archive.get_metadata("Date").decode(), bytes=path.stat().st_size,
                archive_footer="GFDL-1.3-or-later", archive_footer_url=GNU,
                live_contribution_notice=request["policy"]["contributor_licence"],
                scope="All requested body pages only. Same revision ID does not imply identical rendered bytes or a grant for imported material. Archive and live notices differ. Review contributor history, titles, embedded material, rights and obligations before any release. No archived text or images included.",
                matched_revision_count=sum(r["same_revision"] for r in found.values()),
                different_by_work=dict(Counter(r["work"] for r in found.values() if not r["same_revision"])),
                unrequested_related_titles=sorted(extra), pages=[found[t] for t in wanted])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args()
    output = report(args.archive)
    data = (json.dumps(output, ensure_ascii=False, indent=2) + "\n").encode()
    if args.write:
        REPORT.write_bytes(data)
    elif data != REPORT.read_bytes():
        raise ValueError("archived review changed")
    print(len(output["pages"]), "withheld,", output["matched_revision_count"], "matching IDs")
