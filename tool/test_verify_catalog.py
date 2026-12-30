import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import verify_catalog


class CatalogAudit(unittest.TestCase):
    def test_christian_collections_match_published_gutenberg_pins(self):
        data = json.loads(Path("tool/christian_gutenberg_works.json").read_text())
        expected = {
            f"{collection}.{row['id']}": (data["revision"], row["mirror_path"], row["sha256"],
                                          "LicenseRef-Public-Domain")
            for collection, rows in data["collections"].items() for row in rows
        }
        actual = {key: (rev, path, digest, licence)
                  for rev, key, path, digest, licence in verify_catalog.entries()
                  if key.startswith(("christian-commentaries.", "christian-sermons."))}
        self.assertEqual(expected, actual)

    def test_mtp_reader_pins_match_receipts_even_with_classical_work_ids(self):
        import mirror_mtp_ambuda, mirror_mtp_cowell, mirror_mtp_hymns, mirror_mtp_sarit
        import mirror_mtp_shankara, mirror_mtp_venkatesha, publish_mtp_macaulay

        expected = {}
        for module in (mirror_mtp_ambuda, mirror_mtp_cowell, mirror_mtp_hymns, mirror_mtp_sarit,
                       mirror_mtp_shankara, mirror_mtp_venkatesha, publish_mtp_macaulay):
            for cells in module.rows():
                path, revision, digest = cells[6].split('|')
                self.assertNotIn(cells[0], expected)
                expected[cells[0]] = (revision, path, digest, cells[7])
        self.assertIn('tlg0016.tlg001.macaulay-eng1', expected)
        actual = {key: (rev, path, digest, licence)
                  for rev, key, path, digest, licence in verify_catalog.entries()
                  if key in expected or key.startswith('mtp-sanskrit-')}
        self.assertEqual(actual, expected)

    def test_scholarly_etexts_match_published_receipts(self):
        expected = {}
        for file in sorted(Path("tool").glob("scholarly_etext*_published.json")):
            release = json.loads(file.read_text())
            for item in release["files"]:
                self.assertNotIn(item["id"], expected)
                expected[item["id"]] = (
                    release["revision"], item["path"], item["sha256"], item["licence"])
        actual = {key: (rev, path, digest, licence)
                  for rev, key, path, digest, licence in verify_catalog.entries()
                  if key.startswith("scholarly-etexts.")}
        self.assertEqual(actual, expected)

    def test_entries_resolve_to_pins(self):
        rows = list(verify_catalog.entries())
        self.assertTrue(rows)
        self.assertTrue(any(key.startswith("vetera-novis.") and key.endswith(".la")
                            for _, key, *_ in rows))

    def test_commentaries_preserve_the_language_specific_source_and_pin(self):
        from vetera_commentaries_index import registry, record
        reg, pin = registry()
        rows = {key: (rev, path, digest, licence)
                for rev, key, path, digest, licence in verify_catalog.entries()
                if key.startswith("vetera-commentaries-")}
        self.assertEqual(len(rows), 39)
        for work in reg["works"]:
            if work["slug"] == "proclus-in-platonis-cratylum" and work["language"] == "en":
                self.assertFalse(any(key.endswith(".proclus-in-platonis-cratylum-en") for key in rows))
                continue
            variant = record(work)["variants"]
            reuse = work.get("reuse", {})
            key = "vetera-commentaries-" + variant["tier"].lower() + "." + work["slug"] + "-" + work["language"]
            self.assertEqual(rows[key], (
                reuse.get("revision", pin["hf_revision"]), reuse.get("file", variant["path"]),
                reuse.get("sha256", variant["sha256"]), variant["licence"]))

    def test_clarke_ocr_revisions_and_digests(self):
        rows = {key: (rev, path, digest) for rev, key, path, digest, _ in verify_catalog.entries()}
        works = json.loads(Path("tool/persian_translations_works.json").read_text())["works"]
        witnesses = [work for work in works if work["id"].startswith("persian-en.hafez-divan-clarke-ocr-")]
        self.assertEqual(len(witnesses), 2)
        for work in witnesses:
            self.assertEqual(rows[work["id"]], (work["revision"], work["file"], work["sha256"]))

    def test_medieval_witness_pins_agree_with_receipt(self):
        rows = {key: (rev, path, digest) for rev, key, path, digest, _ in verify_catalog.entries()}
        batches = json.loads(Path("tool/medieval_witness_published.json").read_text())
        for batch in batches:
            for file in batch["files"]:
                with self.subTest(work=file["id"]):
                    self.assertEqual(rows[file["id"]], (batch["revision"], file["path"], file["sha256"]))

    def test_scta_selections_and_bonaventure_alias(self):
        rows = {key: (rev, path, digest, licence)
                for rev, key, path, digest, licence in verify_catalog.entries()}
        self.assertEqual(rows["bonaventure.sentences-scta"], rows["scta.bonaventurecommentary"])
        self.assertEqual(rows["bonaventure.sentences-scta"][3], "CC-BY-NC-SA-4.0")
        # The snapshot audit ignores direct API downloads, so also check
        # the generated reader index itself for an unfiltered fallback.
        index = (verify_catalog.SRC / "works" / "scta.g.dart").read_text()
        offered = {cells[0]: cells[6] for line in index.splitlines()
                   if len(cells := line.split("\t")) >= 7}
        self.assertNotIn("scta.dinkelsbuhllectura", offered)
        remainder = json.loads(Path("tool/medieval_scta_remaining_audit.json").read_text())
        for item in remainder["editions"]:
            key = "scta." + item["id"].lower()
            if item.get("held") or item.get("error"):
                self.assertTrue(key not in offered or offered[key].startswith("authors/"), key)
        for filtered in ("scta.hiltalingencommentary", "scta.plaoulcommentary", "scta.plaoulreportatio"):
            self.assertTrue(offered[filtered].startswith("authors/"))
            self.assertIn(filtered, rows)
        receipts = json.loads(Path("tool/medieval_witness_published.json").read_text())
        self.assertEqual([rows["bonaventure.sentences-scta"]], [
            (receipt["revision"], item["path"], item["sha256"], item["licence"])
            for receipt in receipts for item in receipt["files"]
            if item["id"] == "scta.bonaventurecommentary"
        ])
        names = ["doctrina", "sentences"]
        if Path("tool/medieval_scta_remaining_published.json").exists():
            names.append("remaining")
            self.assertTrue(all(path.startswith("authors/") for path in offered.values()))
        for name in names:
            batch = json.loads(Path(f"tool/medieval_scta_{name}_published.json").read_text())
            self.assertTrue(batch["files"])
            for item in batch["files"]:
                with self.subTest(work=item["id"]):
                    if item["id"] == "scta.hiltalingencommentary":
                        self.assertEqual(item["components"], 27)
                    self.assertEqual(rows[item["id"]], (
                        batch["revision"], item["path"], item["sha256"], item["licence"]))

    def test_wroot_pins_and_licences_match_publication_receipt(self):
        receipt = json.loads(Path("tool/wroot_bonaventure_published.json").read_text())
        rows = {key: (rev, path, digest, licence)
                for rev, key, path, digest, licence in verify_catalog.entries()
                if key.startswith("wroot-bonaventure.")}
        self.assertEqual(rows, {
            item["id"]: (receipt["revision"], item["path"], item["sha256"], item["licence"])
            for item in receipt["files"]
        })

    def test_both_lta_collections_match_their_publication_receipts(self):
        rows = {key: (rev, path, digest, licence)
                for rev, key, path, digest, licence in verify_catalog.entries()}
        for prefix, batches in [
            ('medieval-tei-research.lta-', ['medieval_priority']),
            ('lta-annotated.', ['medieval_lta_expansion', 'medieval_lta_monastic', 'medieval_lta_doctrina']),
        ]:
            expected = {}
            for name in batches:
                receipt = json.loads(Path(f'tool/{name}_published.json').read_text())
                batch = {item['id']: (receipt['revision'], item['path'], item['sha256'], item['licence'])
                         for item in receipt['files'] if item['id'].startswith(prefix)}
                self.assertTrue(batch, name)
                self.assertFalse(expected.keys() & batch.keys(), name)
                expected.update(batch)
            self.assertEqual({k: v for k, v in rows.items() if k.startswith(prefix)}, expected)

    def test_spiritual_texts_match_pinned_registry_and_mirror_terms(self):
        import spiritual_texts as texts
        expected = {}
        for registry in (texts.REG, texts.YOGA):
            raw, works = texts.registry(registry)
            pin = json.loads(registry.with_name(registry.stem + '_revision.json').read_text())
            self.assertEqual(texts.sha(raw), pin['registry_sha256'])
            for work in works:
                variant = texts.record(work)['variants']
                key = 'spiritual-texts.pg' + work['pg']
                self.assertNotIn(key, expected)
                expected[key] = (pin['revision'], variant['path'], work['sha256'], variant['licence'])
        actual = {key: (rev, path, digest, licence)
                  for rev, key, path, digest, licence in verify_catalog.entries()
                  if key.startswith('spiritual-texts.')}
        self.assertEqual(actual, expected)

    def test_vetera_reader_matches_all_pinned_releases(self):
        from vetera_library_index import rows
        for collection in ("vetera-library-a", "vetera-library-b"):
            path = verify_catalog.SRC / "works" / (collection.replace("-", "_") + ".g.dart")
            generated = [line.split("\t") for line in path.read_text().splitlines() if "\t" in line]
            expected = list(rows(collection))
            self.assertEqual(len(generated), len(expected))
            for actual, source in zip(generated, expected):
                self.assertEqual(actual, source, source[0])

    def test_published_editions_match_their_receipts(self):
        from otzar_index import BATCHES
        from judaica_rights_holds import holds, pinned_held
        held = holds(Path("tool"))

        rows = list(verify_catalog.entries())
        for prefix, batches in [
            ("ref-transcriptions.", ["ref_transcriptions"]),
            ("zwingli-oll.", ["zwingli_oll"]),
            ("author-expansion.", ["author_expansion", "hammer_expansion"]),
            ("otzar-", BATCHES),
        ]:
            expected = []
            for batch in batches:
                if prefix == "otzar-":
                    receipt = Path(f"tool/{batch}_revision.json")
                    if not receipt.exists():  # Pending batches have no reader offers.
                        continue
                    revision = json.loads(receipt.read_text())["revision"]
                    items = json.loads(Path(f"tool/{batch}_editions.json").read_text())["works"]
                else:
                    published = json.loads(Path(f"tool/{batch}_published.json").read_text())
                    revision, items = published["revision"], published["files"]
                for item in items:
                    if prefix == "otzar-":
                        typ = "otzar-dicta" if item["provider"] == "dicta" else "otzar-etext-" + item["tier"].lower()
                        if pinned_held(held, typ + "." + item["id"], item):
                            continue
                    if existing := item.get("reader_registered"):
                        # A separately catalogued edition must have identical bytes.
                        name = existing.split(".", 1)[0].replace("-", "_")
                        file = verify_catalog.SRC / "works" / f"{name}.g.dart"
                        digests = [line.split("\t")[6].split("|")[1]
                                   for line in file.read_text().splitlines()
                                   if line.startswith(existing + "\t")]
                        self.assertEqual(digests, [item["sha256"]], existing)
                    else:
                        expected.append((revision, item["path"], item["sha256"], item["licence"]))
            actual = [(rev, path, digest, licence) for rev, key, path, digest, licence in rows
                      if key.startswith(prefix)]
            self.assertCountEqual(actual, expected)

    def test_mtp_and_vn_revision_first_pins_follow_the_reader(self):
        rows = {key: (rev, path, digest, licence)
                for rev, key, path, digest, licence in verify_catalog.entries()}
        for name in ("mtp_classics_a", "mtp_sanskrit_a", "mtp_sanskrit_b",
                     "vetera_library_a", "vetera_library_b"):
            lines = (verify_catalog.SRC / "works" / f"{name}.g.dart").read_text().splitlines()
            records = [line.split("\t") for line in lines if "\t" in line]
            self.assertTrue(records)
            for record in records:
                path, rev, digest = record[6].split("|")
                self.assertEqual(rows[record[0]], (rev, path, digest, record[7]))

    def test_digest_first_pins_follow_the_reader(self):
        rows = {key: (rev, path, digest, licence)
                for rev, key, path, digest, licence in verify_catalog.entries()}
        from torahcloud_index import rows as published_rows
        for name in ("dcgas", "humarec", "ayn_nazar", "judaica_etext_a", "judaica_etext_b"):
            lines = (verify_catalog.SRC / "works" / f"{name}.g.dart").read_text().splitlines()
            records = [line.split("\t") for line in lines if "\t" in line]
            self.assertTrue(records)
            if name.startswith("judaica_etext_"):
                # The two tiers mix several independently pinned registries.
                self.assertCountEqual(records, list(published_rows(name.replace("_", "-"))))
            for record in records:
                path, digest, rev = record[6].split("|")
                self.assertEqual(rows[record[0]], (rev, path, digest, record[7]))

    def test_public_domain_spelling_applies_only_to_scta(self):
        rev, path, digest = "a" * 40, "authors/a", "1" * 64
        with tempfile.TemporaryDirectory() as d:
            cache = Path(d)
            (cache / rev).write_text(json.dumps(dict(path=path, sha256=digest, licence="public_domain")))
            row = (rev, "scta.selection", path, digest, "LicenseRef-Public-Domain")
            with patch.object(verify_catalog, "entries", return_value=[row]):
                verify_catalog.audit(cache)
            for other in [(rev, "other", path, digest, row[-1]),
                          (rev, row[1], path, digest, "CC0-1.0"),
                          (rev, row[1], path, "2" * 64, row[-1])]:
                with patch.object(verify_catalog, "entries", return_value=[other]):
                    with self.assertRaisesRegex(SystemExit, "differs"):
                        verify_catalog.audit(cache)

    def test_catalogue_rejects_mismatched_pin_data(self):
        rev, path = "a" * 40, "authors/a"
        with tempfile.TemporaryDirectory() as d:
            cache = Path(d)
            variant = dict(path=path, sha256="1" * 64, licence="CC0-1.0")
            (cache / rev).write_text(json.dumps({"variant": variant}))
            for field in variant:
                with self.subTest(field=field):
                    bad = dict(variant, **{field: "different"})
                    row = (rev, "work", bad["path"], bad["sha256"], bad["licence"])
                    with patch.object(verify_catalog, "entries", return_value=[row]):
                        with self.assertRaisesRegex(SystemExit, "work differs"):
                            verify_catalog.audit(cache)
