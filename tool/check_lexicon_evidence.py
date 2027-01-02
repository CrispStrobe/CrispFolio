"""Audit local scan fixtures. Use --sources to list filenames and publisher URLs."""

import argparse
from hashlib import sha256
from html import unescape
import json
from pathlib import Path

DATA = Path(__file__).with_name("data") / "lexicon_evidence.json"


def sources(data):
    g = data["georges-1843"]
    for volume in g["volumes"]:
        ident = volume["id"]
        yield f"{ident}.html", f"https://www.e-rara.ch/zut/content/titleinfo/{ident}", None
        yield f"{ident}.txt", f"https://www.e-rara.ch/zut/download/ftpack/plain/{ident}", volume["sha256"]
        yield f"{ident}.json", f"https://www.e-rara.ch/i3f/v20/{ident}/manifest", None
    yield "creo.jpg", g["region"], g["region_sha256"]
    for item in data["hatch-redpath"]["images"]:
        name = item["file"]
        yield name + ".html", "https://commons.wikimedia.org/wiki/File:" + name, None
        yield name, item["url"], item["sha256"]


def verify(folder, data):
    for name, _, digest in sources(data):
        if digest and sha256((folder / name).read_bytes()).hexdigest() != digest:
            raise ValueError(f"{name}: source changed, review before updating the snapshot")

    g = data["georges-1843"]
    for volume in g["volumes"]:
        ident = volume["id"]
        record = (folder / f"{ident}.html").read_text(encoding="utf-8")
        if "creativecommons.org/publicdomain/mark/1.0/" not in record or 'rel="license"' not in record:
            raise ValueError(f"{ident}: check rights statement")
        manifest = json.loads((folder / f"{ident}.json").read_bytes())
        pages = manifest["sequences"][0]["canvases"]
        if len(pages) != volume["canvases"]:
            raise ValueError(f"{ident}: unexpected number of images")
        if ident == g["volumes"][0]["id"]:
            page, = [p for p in pages if p["@id"] == g["canvas"]]
            service = page["images"][0]["resource"]["service"]["@id"]
            if not g["region"].startswith(service + "/") or page["label"] != "989-990":
                raise ValueError("Wrong page for the Georges sample")
            lines = (folder / f"{ident}.txt").read_text(encoding="utf-8").split("\n")
            for entry in g["entries"]:
                if not lines[entry["ocr_line"] - 1].startswith(entry["ocr_start"]):
                    raise ValueError(f"{entry['id']}: OCR anchor mismatch")
        print(f"ETH {ident}: {len(pages)} images, OCR digest and rights marker verified")

    for item in data["hatch-redpath"]["images"]:
        record = unescape((folder / (item["file"] + ".html")).read_text(encoding="utf-8"))
        if item["url"] not in record or 'licensetpl_short">Public domain<' not in record:
            raise ValueError(f"{item['file']}: check image and rights statement")
    print("Three page image digests verified. Transcription requires editorial review.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    args = parser.add_mutually_exclusive_group(required=True)
    args.add_argument("--folder", type=Path)
    args.add_argument("--sources", action="store_true")
    options = parser.parse_args()
    evidence = json.loads(DATA.read_text(encoding="utf-8"))
    if options.sources:
        for filename, url, _ in sources(evidence):
            print(filename, url, sep="\t")
    else:
        verify(options.folder, evidence)
