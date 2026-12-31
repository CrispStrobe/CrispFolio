"""Convert four reviewed ILC4CLARIN Qāmūs sections to a separate Arabic TEI."""
import argparse
from hashlib import sha256
from pathlib import Path
from xml.etree import ElementTree as ET
from zipfile import ZipFile

from dictionary_tei import write_tei

# Keyed by persistent ILC identifier. Only the exact reviewed ZIPs are parsed.
SECTIONS = {
    98: ("4faf3bfe-cfe9-4351-8832-30f2fa4db2a2", "2e07d348aa8b91d93680d37fb484364f123f8007ede186723e9354e418a300ce"),
    110: ("7b850669-91a0-4f16-8d89-30e900c52e47", "525591b9f9d36847583976b6a9d1734ce2b7fc5c7ef272261027e3be22b6513e"),
    115: ("0a7d6e5a-f6d9-4341-b68d-69f1233d7c49", "9139db5f46bd991cc1c2072222a702abfc270f1995c1e85a697fe9492410cfb6"),
    128: ("3168bffb-229e-47dd-8143-8525f84c0a6d", "d4519eaf7242e9c4b4aa8cc3324d04ef2a085d34e00728552b5a61a553e74837"),
}
BASE = "https://dspace-clarin-it.ilc.cnr.it/server/api/core/bitstreams/"
CREDIT = ("al-Qāmūs al-muḥīṭ · O. Nahli, A. Zarghili, M. Khalfi · Arabic XML excerpts, "
          "reformatted · CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/")


def article(item, section, source, ordinal):
    """Keep distinct homographs. A root or a translation cannot supply a missing lemma."""
    word, root, pos, text = ((item.findtext(key) or "").strip()
                             for key in ("lemma", "root", "pos", "plain_text"))
    if any(v.lower() in ("", "null") for v in (word, root, pos, text)):
        return None
    ref = f"https://hdl.handle.net/20.500.11752/ILC-{section} · {source} #{ordinal}"
    return ref, word, f"{word} · {pos} · {root}\n{text}\n{CREDIT}\n{ref}"


def entries(folder, counts):
    for section, (_, digest) in SECTIONS.items():
        path = folder / f"{section}.zip"
        if path.stat().st_size > 1_000_000 or sha256(path.read_bytes()).hexdigest() != digest:
            raise ValueError(f"Unexpected Qāmūs archive for ILC-{section}")
        with ZipFile(path) as archive:
            files = sorted(n for n in archive.namelist()
                           if n.endswith("_tr_Sal.xml") and not n.startswith("__MACOSX/"))
            if len(files) != 3:
                raise ValueError(f"Unexpected file layout for ILC-{section}")
            for name in files:
                tree = ET.fromstring(archive.read(name))
                for i, item in enumerate(tree.iter("lexical_entry"), 1):
                    row = article(item, section, Path(name).name, i)
                    counts[section][int(row is None)] += 1
                    if row is not None:
                        yield row


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--download", action="store_true", help="Fetch missing reviewed sections")
    args = parser.parse_args()
    if args.download:
        from urllib.request import urlopen
        args.folder.mkdir(parents=True, exist_ok=True)
        for section, (uuid, digest) in SECTIONS.items():
            dest = args.folder / f"{section}.zip"
            if dest.exists():
                continue
            with urlopen(f"{BASE}{uuid}/content", timeout=60) as response:
                data = response.read(1_000_001)
            if sha256(data).hexdigest() != digest:
                raise ValueError(f"Unexpected download for ILC-{section}")
            with dest.open("xb") as out:
                out.write(data)
    counts = {section: [0, 0] for section in SECTIONS}
    total = write_tei(args.output, "ar", entries(args.folder, counts))
    for section, (saved, skipped) in counts.items():
        print(f"ILC-{section} · {saved} saved, {skipped} incomplete")
    print(f"{total} articles · {CREDIT}")


if __name__ == "__main__":
    main()
