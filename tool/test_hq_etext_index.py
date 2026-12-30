import json
from pathlib import Path
import unittest

import hq_etext_index as index
from judaica_rights_holds import holds, pinned_held


class HQReaderIndexTests(unittest.TestCase):
    def test_exact_pins_and_counts(self):
        ar=json.loads((index.ROOT/"tool/hq_etext_works.json").read_text())
        he=json.loads((index.ROOT/"tool/hq_hebrew_works.json").read_text())
        extra=json.loads((index.ROOT/"tool/hq_arabic_prose_supplement.json").read_text())
        classical=json.loads((index.ROOT/"tool/hq_arabic_classical_supplement.json").read_text())
        pin=json.loads((index.ROOT/"tool/hq_arabic_classical_revision.json").read_text())
        added=[dict(x,revision=pin["revision"]) for x in classical["books"]]
        dense=json.loads((index.ROOT/"tool/hq_arabic_dense_supplement.json").read_text())
        dense_pin=json.loads((index.ROOT/"tool/hq_arabic_dense_revision.json").read_text())
        added+=[dict(x,revision=dense_pin["revision"]) for x in dense["books"]]
        plain=json.loads((index.ROOT/"tool/arabic_plain_index.json").read_text())
        registry = json.loads((index.ROOT / "tool/hallberg_scta_reader.json").read_text())
        extra_books = [dict(record["variants"], revision=registry["revision"])
                       for record in registry["records"]
                       if "/hindawi-hallberg-" in record["variants"]["path"]]
        self.assertEqual(len(extra_books), 1449)
        mixed=json.loads((index.ROOT/'tool/hallberg_mixed_reader.json').read_text())
        self.assertEqual(len(mixed['records']),4)
        extra_books += [dict(r['variants'],revision=mixed['revision']) for r in mixed['records']]
        for name, sources, expected in (
            ("hq-arabic",ar["books"]+[x for x in ar["tei"] if x["format"]=="txt"]+extra["books"]+added+plain+extra_books,140+1449+4),
            ("hq-hebrew",[x for x in he["works"] if not pinned_held(holds(index.ROOT/"tool"),"hq-hebrew."+x["id"],x)],13),
        ):
            rows=list(index.rows(name))
            self.assertEqual(len(rows),expected)
            self.assertEqual(len({r[0] for r in rows}),expected)
            self.assertEqual({r[6] for r in rows},{x["path"]+"|"+x["sha256"]+("|"+x["revision"] if "revision" in x else "") for x in sources})
            mixed_b={"hq-arabic.69241384":"CC-BY-NC-SA-4.0","hq-arabic.79150957":"CC-BY-NC-4.0","hq-arabic.97027908":"CC-BY-SA-4.0"}
            self.assertTrue(all(r[8] and (r[7]==mixed_b[r[0]] if r[0] in mixed_b else r[7] in ("CC-BY-4.0","LicenseRef-Public-Domain")) for r in rows))
            self.assertEqual(sum(r[1]=="arc" for r in rows),2 if name=="hq-hebrew" else 0)

    def test_generated_dart_rows_match(self):
        for name in ("hq-arabic","hq-hebrew"):
            from hq_reader_files import generated_rows
            self.assertEqual(generated_rows(name), ["\t".join(r) for r in index.rows(name)])



class RebuildTests(unittest.TestCase):
    def test_rebuild_keeps_existing_names_and_checks_pins(self):
        import tempfile
        from unittest.mock import patch
        from build_hf_catalog import Catalog, add_hq_editions
        ar = json.loads((index.ROOT / 'tool/hq_etext_works.json').read_text())
        he = json.loads((index.ROOT / 'tool/hq_hebrew_works.json').read_text())
        extra = json.loads((index.ROOT / 'tool/hq_arabic_prose_supplement.json').read_text())
        classical = json.loads((index.ROOT / 'tool/hq_arabic_classical_supplement.json').read_text())
        rows = ar['books'] + ar['tei'] + he['works'] + extra['books'] + classical['books']
        pins = {r['path']: (r['bytes'], r['sha256']) for r in rows}
        self.assertEqual(len(pins), len(rows))
        with tempfile.TemporaryDirectory() as out:
            c = Catalog(out)
            c.add_author('al-ghazali', 'Abū Ḥāmid al-Ghazālī')
            with patch.object(c, 'file_info', side_effect=pins.__getitem__):
                add_hq_editions(c)
                self.assertEqual({v['path'] for v in c.variants.values()}, set(pins))
                self.assertEqual(c.authors['al-ghazali']['name'], 'Abū Ḥāmid al-Ghazālī')
                self.assertEqual(len(list(Path(out, 'audit').glob('*.json'))), 4)
                pins[extra['books'][0]['path']] = (0, 'bad')
                with self.assertRaises(ValueError):
                    add_hq_editions(c)
