"""Resolve Sefaria's generic grants without changing historical receipt bytes."""
from functools import lru_cache
import hashlib
import json
from pathlib import Path

REGISTRY = Path(__file__).with_name("torahcloud_editions.json")
BASE_SHA = "a1da38055090751c22240f03dfa452a9f901a36c095f428a636011fc0d51cff2"
EVIDENCE = ("https://github.com/Sefaria/Sefaria-Project/blob/"
            "124cfe7f4e6993153ef2a16f745253d7abbff5c4/static/js/sefaria/sefaria.js#L1331-L1338")
CORRECTIONS = {"CC-BY": "CC-BY-3.0", "CC-BY-SA": "CC-BY-SA-3.0"}


@lru_cache(maxsize=1)
def originals():
    raw = REGISTRY.read_bytes()
    if hashlib.sha256(raw).hexdigest() != BASE_SHA:
        raise ValueError("unrecognized historical registry")
    return {r["id"]: r for r in json.loads(raw)["works"]
            if r["source_license"] in CORRECTIONS and r["licence"] == r["source_license"] + "-4.0"}


def effective(row):
    """Only the exact historical records qualify for the migration."""
    label = row.get("source_license")
    if label not in CORRECTIONS or row.get("licence") != label + "-4.0":
        return row
    if row != originals().get(row.get("id")):
        raise ValueError("unexpected generic grant version")
    new = CORRECTIONS[label]
    return dict(row, licence=new, credit=row["credit"].replace(row["licence"], new))


def migrate(tables, manifest):
    changes = []
    for old in originals().values():
        new = effective(old)
        key = "/".join(old[k] for k in ("author", "work", "source_id", "variant"))
        source = key.rsplit("/", 1)[0]
        if tables["sources"][source]["rights"]["label"] != old["source_license"]:
            raise ValueError("source grant changed " + source)
        for variant in (tables["variants"][key], manifest[key]["variant"]):
            if (variant["sha256"], variant["path"]) != (old["sha256"], old["path"]):
                raise ValueError("edition changed " + key)
        for obj in (tables["sources"][source], tables["variants"][key],
                    manifest[key]["source"], manifest[key]["variant"]):
            if not any((obj["credit"], obj["licence"]) == (r["credit"], r["licence"])
                       for r in (old, new)):
                raise ValueError("attribution changed " + key)
            obj.update(licence=new["licence"], credit=new["credit"])
        changes.append(dict(id=key, sha256=old["sha256"], previous=old["licence"],
                            licence=new["licence"]))
    return dict(evidence=EVIDENCE, registry_sha256=BASE_SHA, changes=changes)
