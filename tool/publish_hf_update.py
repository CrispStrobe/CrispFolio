#!/usr/bin/env python3
"""Publish newly cleared local mirror files into an existing Hugging Face dataset.

Unlike a full rebuild this reads the current remote catalog metadata, merges only
the cleared registry items that are not there yet, and commits the new files
together with the updated catalog, manifest, audit registry, translations index
and README in one revision. Run with an environment whose huggingface_hub is
installed (for example ~/miniconda3/bin/python) and HF_TOKEN in the environment.

    HF_TOKEN=... python3 tool/publish_hf_update.py --dry-run
    HF_TOKEN=... python3 tool/publish_hf_update.py
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import shutil
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def load_jsonl(path: Path) -> dict[str, dict]:
    rows = {}
    if path.exists():
        for line in path.read_text(encoding="utf-8").splitlines():
            if line.strip():
                row = json.loads(line)
                rows[row["id"]] = row
    return rows


def write_jsonl(path: Path, rows: dict[str, dict], compact: bool = False) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    kwargs = {"ensure_ascii": False, "separators": (",", ":")} if compact else {"ensure_ascii": False}
    with open(path, "w", encoding="utf-8") as f:
        for key in sorted(rows):
            f.write(json.dumps(rows[key], **kwargs) + "\n")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--registry", type=Path, default=ROOT / "tool/hf_clearance.json")
    ap.add_argument("--output", type=Path, default=ROOT / "build/hf-crispfolio-sources")
    ap.add_argument("--repo", default="cstr/crispfolio-sources")
    ap.add_argument("--revision", default="main")
    ap.add_argument("--staging", type=Path, default=None)
    ap.add_argument("--works-json", type=Path, action="append", default=[],
                    help="snapshot JSON of additional cleared works (e.g. political_philosophy_works.json)")
    ap.add_argument("--asset", action="append", default=[], metavar="DEST=LOCAL",
                    help="additional standalone file to upload (LOCAL relative to --output or absolute)")
    ap.add_argument("--dry-run", action="store_true")
    args = ap.parse_args()

    token = os.environ.get("HF_TOKEN")
    if not token:
        raise SystemExit("HF_TOKEN is not set")
    from huggingface_hub import CommitOperationAdd, HfApi, hf_hub_download

    api = HfApi(token=token)
    info = api.dataset_info(args.repo)
    parent = info.sha
    print(f"Remote {args.repo} at {parent}")
    registry = json.loads(args.registry.read_text(encoding="utf-8"))

    staging = args.staging or Path(tempfile.mkdtemp(prefix="hf-publish-"))
    staging.mkdir(parents=True, exist_ok=True)
    names = [
        "README.md", "manifest.jsonl", "audit/clearance.json",
        "catalog/authors.jsonl", "catalog/works.jsonl", "catalog/sources.jsonl",
        "catalog/variants.jsonl", "catalog/translations.jsonl",
    ]
    remote = {}
    for name in names:
        dest = staging / name
        dest.parent.mkdir(parents=True, exist_ok=True)
        remote[name] = hf_hub_download(
            repo_id=args.repo, filename=name, repo_type="dataset",
            revision=parent, local_dir=str(staging), token=token,
        )
    authors = load_jsonl(staging / "catalog/authors.jsonl")
    works = load_jsonl(staging / "catalog/works.jsonl")
    sources = load_jsonl(staging / "catalog/sources.jsonl")
    variants = load_jsonl(staging / "catalog/variants.jsonl")
    manifest = load_jsonl(staging / "manifest.jsonl")
    translations_text = (staging / "catalog/translations.jsonl").read_text(encoding="utf-8")
    translation_ids = set()
    for line in translations_text.splitlines():
        if line.strip():
            translation_ids.add(json.loads(line).get("id"))
    new_translation_lines: list[str] = []

    additions = []
    snapshot_additions = []
    extra_metadata = []
    skipped_existing = 0
    for item in registry["items"]:
        if not item.get("mirror"):
            continue
        cat = item.get("catalog")
        if not cat:
            raise RuntimeError(f"mirrored item without catalog mapping: {item['id']}")
        aid, wid, sid, vid = cat["author"], cat["work"], cat["source"], cat["variant"]
        key = f"{aid}/{wid}/{sid}/{vid}"
        if key in variants:
            skipped_existing += 1
            continue
        rel = item["mirror_path"]
        local = args.output / rel
        if not local.is_file():
            raise FileNotFoundError(local)
        size = local.stat().st_size
        digest = sha256_file(local)
        if size != item.get("mirror_bytes"):
            raise RuntimeError(f"size differs from registry for {item['id']}: {size} vs {item.get('mirror_bytes')}")
        ed = item.get("edition", {})
        rights = item.get("rights", {})
        licence = rights.get("license")
        credit = rights.get("basis") or ""
        author_rec = authors.setdefault(aid, {
            "id": aid, "name": item["author"], "works_path": f"authors/{aid}/works",
        })
        work_rec = works.setdefault(f"{aid}/{wid}", {
            "id": f"{aid}/{wid}", "author": aid, "work": wid,
            "title": item.get("work_title") or item["title"],
            "directory": f"authors/{aid}/works/{wid}",
        })
        source_rec = sources.setdefault(f"{aid}/{wid}/{sid}", {
            "id": f"{aid}/{wid}/{sid}", "author": aid, "work": wid, "source": sid,
            "title": ed.get("edition") or item["title"],
            "publisher": ed.get("publisher"), "place": ed.get("place"),
            "year": ed.get("year"), "editor": ed.get("editor"),
            "translator": ed.get("translator"),
            "licence": licence, "credit": credit,
            "url": item["source"].get("page_url"),
            "notes": item.get("notes", ""), "quality": item.get("quality", ""),
            "rights": rights, "clearance_id": item["id"],
        })
        var_rec = {
            "id": key, "author": aid, "work": wid, "source": sid, "variant": vid,
            "path": rel, "language": item["language"], "format": rel.rsplit(".", 1)[-1],
            "licence": licence, "credit": credit, "bytes": size, "sha256": digest,
            "quality": item.get("quality", ""), "notes": item.get("notes", ""),
            "source_sha256": item["source"].get("sha256"),
        }
        variants[key] = var_rec
        manifest[key] = {
            "id": key, "author": author_rec, "work": work_rec,
            "source": source_rec, "variant": var_rec,
        }
        translation_id = f"public-domain.{item['id']}"
        if translation_id not in translation_ids:
            translation_ids.add(translation_id)
            parts = [ed.get("edition") or "", ed.get("translator") or ed.get("editor") or "",
                     ed.get("publisher") or "", ed.get("year") or ""]
            edition = " · ".join(p for p in parts if p)
            new_translation_lines.append(json.dumps({
                "author": item["author"], "work": item.get("work_title") or item["title"],
                "language": item["language"], "translator": ed.get("translator"),
                "source": "Public-domain theology and classics", "id": translation_id,
                "edition": edition, "licence": "LicenseRef-Public-Domain",
            }, ensure_ascii=False, separators=(",", ":")))
        additions.append((item, local, rel))

    snapshot_meta = []
    for snapshot_path in args.works_json:
        snapshot = json.loads(snapshot_path.read_text(encoding="utf-8"))
        collection_title = snapshot.get("collection_title", "Political philosophy in English")
        collection_id = snapshot.get("collection_id", "political-philosophy")
        before = len(snapshot_additions)
        for w in snapshot["works"]:
            aid, wid, sid, vid = w["author_id"], w["work_id"], w["source_id"], w["variant_id"]
            key = f"{aid}/{wid}/{sid}/{vid}"
            if key in variants:
                skipped_existing += 1
                continue
            rel = w["mirror_path"]
            local = args.output / rel
            if not local.is_file():
                raise FileNotFoundError(local)
            size = local.stat().st_size
            digest = sha256_file(local)
            if w.get("bytes") and w["bytes"] != size:
                raise RuntimeError(f"size differs from snapshot for {w['id']}: {size} vs {w['bytes']}")
            if w.get("sha256") and w["sha256"] != digest:
                raise RuntimeError(f"hash differs from snapshot for {w['id']}")
            author_rec = authors.setdefault(aid, {
                "id": aid, "name": w["author"], "works_path": f"authors/{aid}/works",
            })
            work_rec = works.setdefault(f"{aid}/{wid}", {
                "id": f"{aid}/{wid}", "author": aid, "work": wid,
                "title": w["title"], "directory": f"authors/{aid}/works/{wid}",
            })
            publisher = w.get("publisher") or {
                "project_gutenberg": "Project Gutenberg",
                "deutsches_textarchiv": "Deutsches Textarchiv (BBAW)",
            }.get(w.get("source_kind"), "Internet Archive scan")
            source_rec = sources.setdefault(f"{aid}/{wid}/{sid}", {
                "id": f"{aid}/{wid}/{sid}", "author": aid, "work": wid, "source": sid,
                "title": w["source_title"], "edition": w.get("edition_title"),
                "publisher": publisher,
                "year": w.get("year"), "translator": w.get("translator") or None,
                "translator_dates": w.get("translator_dates") or None,
                "licence": w["licence"], "credit": w["credit"],
                "url": w["source_page"], "download_url": w["source_url"],
                "notes": w.get("notes", ""),
                "rights": {"basis": w.get("rights_basis", ""), "checked": snapshot.get("checked")},
                "quality": w.get("quality", ""), "source_kind": w.get("source_kind"),
                "contents": w.get("contents"),
            })
            var_rec = {
                "id": key, "author": aid, "work": wid, "source": sid, "variant": vid,
                "path": rel, "language": w["language"], "format": rel.rsplit(".", 1)[-1],
                "licence": w["licence"], "credit": w["credit"], "bytes": size, "sha256": digest,
                "quality": w.get("quality", ""), "notes": w.get("notes", ""),
                "source_url": w["source_url"], "rights_basis": w.get("rights_basis", ""),
            }
            variants[key] = var_rec
            manifest[key] = {
                "id": key, "author": author_rec, "work": work_rec,
                "source": source_rec, "variant": var_rec,
            }
            translation_id = f"{collection_id}.{w['id']}"
            if translation_id not in translation_ids and w.get("translator"):
                translation_ids.add(translation_id)
                new_translation_lines.append(json.dumps({
                    "author": w["author"], "work": w["title"], "language": w["language"],
                    "translator": w["translator"], "source": collection_title,
                    "id": translation_id, "edition": w.get("edition_title"),
                    "licence": w["licence"],
                }, ensure_ascii=False, separators=(",", ":")))
            snapshot_additions.append((w, local, rel))
        audit_name = f"audit/{snapshot_path.name}"
        (staging / audit_name).parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(snapshot_path, staging / audit_name)
        extra_metadata.append(audit_name)
        snapshot_meta.append((snapshot, snapshot_path, len(snapshot_additions) - before))

    assets = []
    for spec in args.asset:
        if "=" not in spec:
            raise SystemExit(f"--asset needs DEST=LOCAL: {spec}")
        dest, local_name = spec.split("=", 1)
        local = Path(local_name)
        if not local.is_file():
            local = args.output / local_name
        if not local.is_file():
            raise FileNotFoundError(local)
        assets.append((local, dest))

    write_jsonl(staging / "catalog/authors.jsonl", authors)
    write_jsonl(staging / "catalog/works.jsonl", works)
    write_jsonl(staging / "catalog/sources.jsonl", sources)
    write_jsonl(staging / "catalog/variants.jsonl", variants)
    write_jsonl(staging / "manifest.jsonl", manifest)
    if new_translation_lines:
        translations_text = translations_text.rstrip("\n") + "\n" + "\n".join(new_translation_lines) + "\n"
    (staging / "catalog/translations.jsonl").write_text(translations_text, encoding="utf-8")
    (staging / "audit/clearance.json").write_text(
        json.dumps(registry, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )

    readme = Path(remote["README.md"]).read_text(encoding="utf-8")
    mirrored = sum(1 for i in registry["items"] if i.get("mirror"))
    mirrored_bkv = sum(1 for i in registry["items"] if i.get("mirror") and i["id"].startswith("bkv-"))
    new_bkv = sum(1 for i, _l, _r in additions if i["id"].startswith("bkv-"))
    all_new = additions + snapshot_additions
    new_bytes = (sum(i["mirror_bytes"] for i, _l, _r in additions)
                 + sum(w["bytes"] for w, _l, _r in snapshot_additions)
                 + sum(local.stat().st_size for local, _ in assets))
    readme = re.sub(
        r"(\*\*Cleared public-domain texts and transcriptions:\*\* )\d+( files)",
        lambda m: f"{m.group(1)}{mirrored}{m.group(2)}", readme, count=1,
    )
    if new_bkv:
        relabeled, count = re.subn(
            r"and \d+ Bibliothek der Kirchenväter translations",
            f"and {mirrored_bkv} Bibliothek der Kirchenväter translations",
            readme,
            count=1,
        )
        if count:
            readme = relabeled
        else:
            readme = readme.replace(
                "Nicholas of Cusa's Paris 1514 *Opera*; BKV and Project",
                f"Nicholas of Cusa's Paris 1514 *Opera*, and {mirrored_bkv} Bibliothek der Kirchenväter translations; BKV and Project",
                1,
            )
    for snapshot, snapshot_path, added_count in snapshot_meta:
        if not added_count and not snapshot.get("readme_bullet"):
            continue
        collection_title = snapshot.get("collection_title", "Political philosophy in English")
        collection_description = snapshot.get(
            "collection_description",
            "Machiavelli, Hobbes, Locke, Adam Smith, Mill, Marx and Engels, Paine and Wollstonecraft.",
        )
        snapshot_bullet = snapshot.get("readme_bullet") or (
            f"- **{collection_title}:** {len(snapshot['works'])} public-domain works from Project "
            f"Gutenberg — {collection_description} The PG License is retained verbatim. "
            f"Snapshot: `audit/{snapshot_path.name}`.\n\n"
        )
        marker = f"**{collection_title}:**"
        if marker in readme:
            pattern = (
                r"- \*\*" + re.escape(collection_title) + r":\*\* \d+.*?Snapshot: `audit/"
                + re.escape(snapshot_path.name) + r"`\.\n\n"
            )
            readme = re.sub(pattern, snapshot_bullet, readme, count=1, flags=re.S)
        else:
            readme = readme.replace(
                "Cataloged source texts total **", snapshot_bullet + "Cataloged source texts total **", 1
            )
    total_new_files = len(all_new) + len(assets)
    if total_new_files:
        readme = re.sub(
            r"Cataloged source texts total \*\*([\d,]+) files\*\* and \*\*([\d.]+) MB\*\*\.",
            lambda m: (
                f"Cataloged source texts total **{int(m.group(1).replace(',', '')) + total_new_files:,} files** "
                f"and **{float(m.group(2)) + new_bytes / 1e6:.1f} MB**."
            ),
            readme, count=1,
        )
    (staging / "README.md").write_text(readme, encoding="utf-8")

    print(
        f"new files: {len(all_new) + len(assets)} ({new_bytes / 1e6:.1f} MB), "
        f"skipped existing: {skipped_existing}, new BKV: {new_bkv}, "
        f"snapshot: {len(snapshot_additions)}, assets: {len(assets)}, "
        f"new translations: {len(new_translation_lines)}, variants total: {len(variants)}"
    )
    if args.dry_run:
        print(f"dry run; staged files in {staging}")
        return 0

    ops = [CommitOperationAdd(path_in_repo=rel, path_or_fileobj=str(local)) for _i, local, rel in all_new]
    for local, dest in assets:
        ops.append(CommitOperationAdd(path_in_repo=dest, path_or_fileobj=str(local)))
    for name in names + extra_metadata:
        ops.append(CommitOperationAdd(path_in_repo=name, path_or_fileobj=str(staging / name)))
    label = "texts" if not new_bkv else f"Bibliothek der Kirchenväter texts and catalog updates"
    commit = api.create_commit(
        repo_id=args.repo, repo_type="dataset", revision=args.revision,
        operations=ops, parent_commit=parent,
        commit_message=f"Add {total_new_files} cleared {label}",
        commit_description=(
            f"Adds {total_new_files} cleared public-domain text files, updates the catalog, manifest, "
            "translations index, clearance registry, README and snapshots."
        ),
    )
    print("Published", commit.commit_url, "sha", commit.oid)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
