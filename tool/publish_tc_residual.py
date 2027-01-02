"""Publish the paired Dicta and Sefaria batches plus the attribution erratum."""
import argparse
import json
from pathlib import Path

import mirror_torahcloud_discovery as sefaria
import otzar_publish as otz
from otzar_acquire import dump, sha
from tc_dicta_ocr import REGISTRY as DICTA
from tc_rights import migrate

ROOT = Path(__file__).resolve().parent
CHABAD = ROOT / "chabadtext_witnesses.json"


def prepare(rows, output, remote, commit_dir, registry):
    tables = {t: otz.read_table(remote(f"catalog/{t}.jsonl")) for t in otz.TABLES}
    manifest = otz.read_table(remote("manifest.jsonl"))
    correction = dump(migrate(tables, manifest))
    chabad = json.loads(CHABAD.read_bytes())["works"]
    otz.merge(tables, manifest, rows)
    sefaria.merge(tables, manifest, chabad)
    out = {f"catalog/{t}.jsonl": otz.table_bytes(tables[t]) for t in otz.TABLES}
    out["manifest.jsonl"] = otz.table_bytes(manifest)
    for name, blob in (("tc_rights", correction), ("chabadtext", CHABAD.read_bytes()),
                       ("otzar_independent", registry.read_bytes())):
        out[f"audit/{name}_{sha(blob)}.json"] = blob
    for r in rows + chabad:
        raw = (output / r["path"]).read_bytes()
        otz.verify_bytes(r, raw)
        out[r["path"]] = raw
    for path, raw in out.items():
        dest = commit_dir / path
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(raw)
    return out


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--output", type=Path, required=True)
    p.add_argument("--commit-dir", type=Path, required=True)
    op = p.add_mutually_exclusive_group(required=True)
    op.add_argument("--publish", action="store_true")
    op.add_argument("--remote-dir", type=Path)
    args = p.parse_args()
    rows = json.loads(DICTA.read_bytes())["works"]
    if args.publish:
        otz.publish(rows, args.output, args.commit_dir, DICTA, prepare_files=prepare)
        receipt = json.loads((args.output / "receipt.json").read_bytes())
        count = len(json.loads(CHABAD.read_bytes())["works"])
        if receipt["verified_files"] != len(rows) + count + 8:
            raise ValueError("incomplete combined publication")
        for name, reg, size in (("tc_dicta_ocr", DICTA, len(rows)),
                                ("chabadtext_witnesses", CHABAD, count)):
            pin = dict(revision=receipt["revision"], registry_sha256=sha(reg.read_bytes()),
                       verified_files=size + 6)
            (ROOT / f"{name}_revision.json").write_bytes(dump(pin))
    else:
        files = prepare(rows, args.output, lambda path: (args.remote_dir / path).read_bytes(),
                        args.commit_dir, DICTA)
        print(len(files), "files verified locally")
