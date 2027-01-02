"""Offline checks for a ChabadText Special:Export file. No download or publication.

    python tool/chabadtext_export.py titles --work torat-chaim
    python tool/chabadtext_export.py verify export.xml --work torat-chaim

Repeat --work or --page (exact body title) to combine selections. Omit both for
all titles. Paste the titles into the Hebrew export form without templates.
Verification checks declared origin and pins, not authenticity or rights.
The JSON receipt contains no text, edit history or contributor data.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
from urllib.parse import urlsplit
import xml.etree.ElementTree as ET

REQUEST = Path(__file__).with_name("chabadtext_request.json")
SITE = "https://text.chabadpedia.com/index.php"
MAX_BYTES = 64 * 1024 * 1024


def select(manifest, works=(), pages=()):
    """Return title -> revision in request order, including policy and indexes."""
    if manifest["site"] != SITE or manifest["language"] != "he":
        raise ValueError("unexpected source")
    groups = manifest["groups"]
    bodies = {p["title"] for group in groups for p in group["pages"]}
    if set(works) - {g["id"] for g in groups} or set(pages) - bodies:
        raise ValueError("unknown work or body page")
    selected = {}
    seen = set()
    revisions = set()

    def add(row, include):
        title, rid = row["title"], row["oldid"]
        if not title.strip() or title.splitlines() != [title] or title in seen:
            raise ValueError("invalid or duplicate request title")
        if type(rid) is not int or rid <= 0 or rid in revisions:
            raise ValueError("invalid or duplicate request revision")
        seen.add(title)
        revisions.add(rid)
        if include:
            selected[title] = rid

    add(manifest["policy"], True)
    for group in groups:
        whole = (not works and not pages) or group["id"] in works
        active = whole or any(p["title"] in pages for p in group["pages"])
        for index in [group, *group["indexes"]]:
            add(index, active)
        for page in group["pages"]:
            if not page["title"].startswith(group["title"] + "/"):
                raise ValueError("body page outside its work")
            add(page, whole or page["title"] in pages)
    return selected


class _BoundedTree(ET.TreeBuilder):
    depth = count = 0

    def doctype(self, *args):
        raise ValueError("DTDs are not allowed")

    def start(self, tag, attrs):
        self.depth += 1
        self.count += 1
        if self.depth > 32 or self.count > 250_000:
            raise ValueError("XML structure exceeds limits")
        return super().start(tag, attrs)

    def end(self, tag):
        self.depth -= 1
        return super().end(tag)


def _one(parent, name):
    elements = parent.findall(name)
    if len(elements) != 1:
        raise ValueError(f"expected exactly one {name}")
    return elements[0]


def _value(parent, name):
    node = _one(parent, name)
    if len(node) or not (node.text or "").strip():
        raise ValueError(f"missing or invalid {name}")
    return node.text


def _unique_id(element, seen):
    value = _value(element, "id")
    if not re.fullmatch(r"[1-9][0-9]{0,18}", value) or int(value) in seen:
        raise ValueError("invalid or duplicate identifier")
    seen.add(int(value))
    return int(value)


def _parse(raw):
    if len(raw) > MAX_BYTES:
        raise ValueError("export exceeds 64 MiB, use smaller selections")
    root = ET.fromstring(raw, parser=ET.XMLParser(target=_BoundedTree()))
    version = root.get("version")
    ns = "{http://www.mediawiki.org/xml/export-" + str(version) + "/}"
    if (version not in ("0.10", "0.11") or root.tag != ns + "mediawiki"
            or root.get("{http://www.w3.org/XML/1998/namespace}lang") != "he"):
        raise ValueError("expected Hebrew MediaWiki XML 0.10 or 0.11")
    for node in root.iter():
        if not node.tag.startswith(ns):
            raise ValueError("foreign XML namespace")
        node.tag = node.tag[len(ns):]
    info = _one(root, "siteinfo")
    base = urlsplit(_value(info, "base"))
    if (base.scheme != "https" or base.netloc != "text.chabadpedia.com"
            or _value(info, "sitename") != 'חב"דטקסט'):
        raise ValueError("wrong wiki origin")
    if any(n.tag not in ("siteinfo", "page") for n in root):
        raise ValueError("unexpected export data")
    return root


def verify(raw, works=(), pages=()):
    manifest = REQUEST.read_bytes()
    data = json.loads(manifest)
    expected = select(data, works, pages)
    page_ids, revision_ids, receipts = set(), set(), {}
    for page in _parse(raw).findall("page"):
        title = _value(page, "title")
        if title not in expected or title in receipts:
            raise ValueError("unexpected or duplicate title")
        ns = "4" if title == data["policy"]["title"] else "0"
        if _value(page, "ns") != ns or page.find("redirect") is not None:
            raise ValueError(f"wrong namespace or redirect at {title}")
        page_id = _unique_id(page, page_ids)
        # Allow older history for attribution. Reject a newer revision even if
        # the requested one is still present in the history.
        history = {_unique_id(r, revision_ids): r for r in page.findall("revision")}
        pin = expected[title]
        if max(history, default=0) != pin:
            raise ValueError(f"missing revision or drift at {title}")
        revision = history[pin]
        if (_value(revision, "model") != "wikitext"
                or _value(revision, "format") != "text/x-wiki"):
            raise ValueError(f"unsupported content at {title}")
        text = _one(revision, "text")
        if {"deleted", "location"} & text.attrib.keys():
            raise ValueError(f"unavailable content at {title}")
        body = _value(revision, "text").encode("utf-8")
        if text.get("bytes", str(len(body))) != str(len(body)):
            raise ValueError(f"byte count mismatch at {title}")
        receipts[title] = dict(title=title, page_id=page_id, oldid=pin,
                               text_sha256=hashlib.sha256(body).hexdigest(),
                               text_bytes=len(body))
    missing = expected.keys() - receipts.keys()
    if missing:
        raise ValueError("missing pages: " + ", ".join(sorted(missing)))
    return dict(site=SITE, status="pending-rights-and-text-review", publishable=False,
                full_request=expected == select(data), page_count=len(receipts),
                request_sha256=hashlib.sha256(manifest).hexdigest(),
                xml_sha256=hashlib.sha256(raw).hexdigest(),
                pages=[receipts[title] for title in expected])


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("command", choices=["titles", "verify"])
    parser.add_argument("xml", nargs="?", type=Path)
    parser.add_argument("--work", action="append", default=[],
                        choices=[g["id"] for g in json.loads(REQUEST.read_bytes())["groups"]])
    parser.add_argument("--page", action="append", default=[])
    args = parser.parse_args()
    if (args.command == "verify") != bool(args.xml):
        parser.error("only verify requires an XML file")
    try:
        if args.command == "titles":
            print(*select(json.loads(REQUEST.read_bytes()), args.work, args.page), sep="\n")
        else:
            with args.xml.open("rb") as stream:
                receipt = verify(stream.read(MAX_BYTES + 1), args.work, args.page)
            print(json.dumps(receipt, ensure_ascii=False, indent=2))
    except (OSError, ValueError, ET.ParseError, LookupError) as exc:
        parser.error(str(exc))


if __name__ == "__main__":
    main()
