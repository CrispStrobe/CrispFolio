"""Run with the optional official Anki backend for native .apkg round-trips."""
import base64
import csv
import importlib.util
import json
import os
import time
import tempfile
import unittest
from datetime import datetime, timedelta, timezone
from pathlib import Path
from zipfile import ZipFile

import learning_anki as bridge


class AnkiFields(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.deck = self.root / "deck.tsv"
        self.package = self.root / "personal.apkg"
        self.profile = self.root / "profile.json"
        self.out = self.root / "restored.json"
        self.key = bridge.compact(["grc", "λόγος", '["edition","demo","N",""]'])
        self.identity = "cf1:" + base64.urlsafe_b64encode(self.key.encode()).decode().rstrip("=")
        self.row = ["λόγος", 'a "word" & <script>[sound:x]', "demo", "1.1", "CC0-1.0", "Fixture"]
        self.rid = bridge.compact([self.key, "recognition", ""])
        self.pid = bridge.compact([self.key, "production", ""])
        now = datetime.now(timezone.utc)
        self.review = {
            "successes": 8, "failures": 1, "assisted": 3, "self_assessed": 2, "streak": 4,
            "delayed_attempts": 6, "delayed_correct": 4,
            "last_day": int(now.timestamp() / 86400), "last": now.isoformat(),
            "due": (now + timedelta(days=3)).isoformat(), "ease": 2.612345,
        }
        self.data = {"version": 1, "reviews": {self.rid: self.review},
                     "declared": [], "mnemonics": {self.key: "private mnemonic"}}
        self.profile.write_text(bridge.compact(self.data), encoding="utf-8")
        with self.deck.open("w", newline="", encoding="utf-8") as data:
            data.write("#separator:Tab\n#html:false\n#columns:" + "\t".join(bridge.COLUMNS) + "\n")
            csv.writer(data, delimiter="\t").writerow([self.identity, *self.row])


class PureBridgeTest(AnkiFields):
    def test_strict_identity_and_quoting(self):
        self.assertEqual(bridge.read_deck(self.deck), {self.identity: (self.key, self.row)})
        original = self.deck.read_text(encoding="utf-8")
        for changed in [original.replace("λόγος", "λόγοι"), original.replace("cf1:", "xyz:"),
                        original + original.splitlines()[-1], original.replace("CC0-1.0", ""),
                        original.replace("#columns:CrispFolio ID", "#columns:Bad Header")]:
            self.deck.write_text(changed, encoding="utf-8")
            with self.assertRaises(ValueError):
                bridge.read_deck(self.deck)

    def test_no_overwriting(self):
        with self.assertRaises(FileExistsError):
            bridge.write_new(self.profile, b"")
        self.assertEqual(bridge.read_profile(self.profile), self.data)

    def test_day_cutoff(self):
        cutoff = datetime(2026, 12, 3, 4)
        self.assertEqual(bridge.anki_day(cutoff.astimezone(), cutoff), 1)
        self.assertEqual(bridge.anki_day((cutoff - timedelta(seconds=1)).astimezone(), cutoff), 0)
        self.assertEqual(bridge.anki_day((cutoff + timedelta(days=3)).astimezone(), cutoff), 4)


    @unittest.skipUnless(hasattr(time, "tzset"), "POSIX timezone switch required")
    def test_calendar_boundaries(self):
        old = os.environ.get("TZ")
        try:
            for zone, spring, autumn in [
                ("Europe/Berlin", (3, 29), (10, 25)),
                ("America/New_York", (3, 8), (11, 1)),
            ]:
                os.environ["TZ"] = zone
                time.tzset()
                for date, hours in [(spring, 23), (autumn, 25)]:
                    cutoff = datetime(2026, *date, 4)
                    before, after = [bridge.day_start(i, cutoff) for i in (0, 1)]
                    self.assertEqual(after - before, timedelta(hours=hours))
                    for day in (-2, -1, 0, 1, 2, 8):
                        start = bridge.day_start(day, cutoff)
                        self.assertEqual(bridge.anki_day(start, cutoff), day)
                        self.assertEqual(bridge.anki_day(start - timedelta(seconds=1), cutoff), day - 1)

            os.environ["TZ"] = "Europe/Berlin"
            time.tzset()
            missing = datetime(2026, 3, 29, 2, 30)
            self.assertEqual(bridge.day_start(1, missing), datetime(2026, 3, 29, 1, tzinfo=timezone.utc))
            repeated = datetime(2026, 10, 25, 2, 30)
            self.assertEqual(bridge.day_start(1, repeated), datetime(2026, 10, 25, 0, 30, tzinfo=timezone.utc))
            again = datetime(2026, 10, 25, 1, 10, tzinfo=timezone.utc)
            self.assertEqual(bridge.anki_day(again, repeated), 1)
        finally:
            if old is None:
                os.environ.pop("TZ", None)
            else:
                os.environ["TZ"] = old
            time.tzset()


@unittest.skipUnless(importlib.util.find_spec("anki"), "Optional Anki Python backend unavailable")
class NativeBridgeTest(AnkiFields):
    def export_again(self, col):
        from anki.import_export_pb2 import ExportAnkiPackageOptions
        path = self.root / "reviewed.apkg"
        col.export_anki_package(out_path=str(path), limit=None,
                                options=ExportAnkiPackageOptions(with_scheduling=True))
        return path

    def read(self, package):
        report = bridge.import_package(self.deck, package, self.profile, self.out)
        return report, bridge.read_profile(self.out)

    def test_legacy_and_modern_roundtrip_with_rights(self):
        for legacy in (False, True):
            with self.subTest(legacy=legacy):
                bridge.export_package(self.deck, self.package, self.profile, legacy=legacy)
                with ZipFile(self.package) as archive:
                    self.assertIn("collection.anki21" if legacy else "collection.anki21b",
                                  archive.namelist())
                with bridge.scratch() as col:
                    bridge.load_package(col, self.package)
                    card = col.get_card(col.find_cards("")[0])
                    self.assertEqual((card.queue, card.factor, card.ivl), (2, 2612, 3))
                    self.assertEqual(card.due - col.sched.today, 3)
                    self.assertEqual(card.reps, 0)
                    self.assertEqual(col.db.scalar("select count(*) from revlog"), 0)
                    self.assertIn("CC0-1.0", card.answer())
                    self.assertNotIn("<script>", card.answer())
                    self.assertNotIn("[sound:", card.answer())
                    self.assertNotIn("private mnemonic", str(card.note().fields))
                self.assertEqual(self.read(self.package), ({"unchanged": 1}, self.data))
                self.out.unlink()
                self.package.unlink()

    def test_stable_note_and_model_ids(self):
        second = self.root / "repeat.apkg"
        bridge.export_package(self.deck, self.package)
        bridge.export_package(self.deck, second)
        with bridge.scratch() as col:
            bridge.load_package(col, self.package)
            log = bridge.load_package(col, second).log
            self.assertFalse(log.conflicting)
            self.assertEqual(len(col.find_notes("")), 1)
            self.assertEqual(len(col.find_cards("")), 1)

    def test_reschedule_without_replacing_evidence(self):
        bridge.export_package(self.deck, self.package, self.profile)
        with bridge.scratch() as col:
            bridge.load_package(col, self.package)
            card = col.get_card(col.find_cards("")[0])
            card.due, card.factor = col.sched.today + 8, 2170
            col.update_card(card)
            cutoff = datetime.fromtimestamp(col.sched.day_cutoff)
            updated = self.export_again(col)
        report, result = self.read(updated)
        self.assertEqual(report, {"updated": 1})
        r = result["reviews"][self.rid]
        self.assertEqual(bridge.anki_day(bridge.instant(r["due"]), cutoff), 8)
        self.assertEqual(r["ease"], 2.17)
        self.assertEqual(r, {**self.review, "due": r["due"], "ease": 2.17})
        self.assertEqual(result["mnemonics"], self.data["mnemonics"])
        self.assertEqual(bridge.read_profile(self.profile), self.data)

    def test_answer_real_anki_card_no_mastery_or_cross_skill(self):
        bridge.export_package(self.deck, self.package, skill="production")
        with bridge.scratch() as col:
            bridge.load_package(col, self.package)
            card = col.get_card(col.find_cards("")[0])
            self.assertEqual(card.queue, 0)
            col.decks.select(card.did)
            card = col.sched.getCard()
            self.assertIsNotNone(card)
            self.assertEqual(card.note()["Skill"], "production")
            col.sched.answerCard(card, 4)
            self.assertEqual(col.db.scalar("select count(*) from revlog"), 1)
            updated = self.export_again(col)
        report, result = self.read(updated)
        self.assertEqual(report, {"updated": 1})
        self.assertEqual(result["reviews"][self.rid], self.review)
        imported = result["reviews"][self.pid]
        self.assertEqual(imported["streak"], 0)
        self.assertEqual(imported["successes"], 0)
        self.assertIsNone(imported["last"])
        self.assertGreater(bridge.instant(imported["due"]), datetime.now(timezone.utc))

    def test_conflict_retains_newer_local_record(self):
        bridge.export_package(self.deck, self.package, self.profile)
        self.review["successes"] += 1
        self.profile.write_text(bridge.compact(self.data), encoding="utf-8")
        self.assertEqual(self.read(self.package), ({"conflicts": 1}, self.data))

    def test_unsupported_queues_and_tampering(self):
        bridge.export_package(self.deck, self.package, self.profile)
        with bridge.scratch() as col:
            bridge.load_package(col, self.package)
            card = col.get_card(col.find_cards("")[0])
            card.queue = -1
            col.update_card(card)
            modified = self.export_again(col)
            self.assertEqual(self.read(modified), ({"skipped": 1}, self.data))
            self.out.unlink()
            modified.unlink()
            note = card.note()
            note["Response"] = "altered"
            col.update_note(note)
            modified = self.export_again(col)
        with self.assertRaises(ValueError):
            self.read(modified)
        self.assertFalse(self.out.exists())

    def test_reject_collection_package_name_and_media(self):
        with self.assertRaises(ValueError):
            bridge.export_package(self.deck, self.root / "collection.apkg")
        with ZipFile(self.package, "w") as archive:
            archive.writestr("0", "unexpected media")
        with self.assertRaises(ValueError):
            self.read(self.package)
        self.assertFalse(self.out.exists())


if __name__ == "__main__":
    unittest.main()
