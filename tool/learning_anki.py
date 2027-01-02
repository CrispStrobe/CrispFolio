"""Offline, optional .apkg exchange using an independently installed Anki backend."""
from __future__ import annotations

import argparse
import base64
import csv
import hashlib
import html
import json
import os
import tempfile
from collections import Counter
from contextlib import contextmanager
from datetime import datetime, timedelta, timezone
from pathlib import Path
from zipfile import ZipFile

COLUMNS = ["CrispFolio ID", "Lemma", "Gloss", "Edition", "Reference", "Licence", "Attribution"]
FIELDS = ["Identity", "Skill", "Prompt", "Response", *COLUMNS[3:], "Baseline"]
MODEL = 1641100040912
SKILLS = ("recognition", "production")
UTC = timezone.utc


def compact(value):
    return json.dumps(value, ensure_ascii=False, separators=(",", ":"), allow_nan=False)


def read_deck(path):
    rows = {}
    header = False
    with path.open(encoding="utf-8-sig", newline="") as source:
        for line in source:
            if line.startswith("#columns:"):
                if header or line.rstrip("\r\n")[9:].split("\t") != COLUMNS:
                    raise ValueError("Choose the stable identity TSV export")
                header = True
            if line.startswith("#") or not line.strip():
                continue
            row = next(csv.reader([line], delimiter="\t", strict=True))
            if not header or len(row) != len(COLUMNS) or any(
                not s.strip() or any(ord(c) < 32 for c in s) for s in row
            ):
                raise ValueError("Expected seven nonempty stable TSV fields, including rights")
            identity = row[0]
            key = base64.b64decode(identity[4:] + "=" * (-len(identity[4:]) % 4),
                                   altchars=b"-_", validate=True)
            data = json.loads(key.decode("utf-8"))
            if (identity != "cf1:" + base64.urlsafe_b64encode(key).decode().rstrip("=")
                    or not isinstance(data, list) or len(data) != 3
                    or not all(isinstance(s, str) for s in data)
                    or not data[0] or data[1] != row[1] or identity in rows):
                raise ValueError("Invalid, duplicated or mismatched lexical ID")
            rows[identity] = (key.decode(), row[1:])
    if not rows:
        raise ValueError("No vocabulary rows")
    return rows


def read_profile(path):
    profile = json.loads(path.read_text(encoding="utf-8"))
    if (profile.get("version") != 1 or not isinstance(profile.get("reviews"), dict)
            or not isinstance(profile.get("declared"), list)):
        raise ValueError("Expected a version 1 CrispFolio learning profile")
    return profile


def stamp(review):
    if review is None:
        return "absent"
    return hashlib.sha256(json.dumps(review, sort_keys=True, allow_nan=False).encode()).hexdigest()


def instant(value):
    parsed = datetime.fromisoformat(value.replace("Z", "+00:00"))
    if parsed.tzinfo is None:
        raise ValueError("A scheduled review needs an explicit time zone")
    return parsed.astimezone(UTC)


def day_start(day, cutoff):
    """UTC instant for a scratch-collection review day, using host civil time."""
    wall = (cutoff + timedelta(days=day - 1)).replace(fold=0)
    # Choose the first occurrence of a repeated hour. When the clock jumps
    # over the rollover, advance to the first representable local minute.
    for _ in range(24 * 60 + 1):
        instant_utc = wall.astimezone(UTC)
        if instant_utc.astimezone().replace(tzinfo=None) == wall:
            return instant_utc
        wall = wall.replace(second=0, microsecond=0) + timedelta(minutes=1)
    raise ValueError("No representable local review day")


def anki_day(value, cutoff):
    local = value.astimezone()
    candidate = (local.date() - cutoff.date()).days + 1
    # Compare instants so the second pass through a repeated hour cannot
    # move an already due card back to yesterday.
    return candidate if value.astimezone(UTC) >= day_start(candidate, cutoff) else candidate - 1


def note_fields(identity, skill, row):
    lemma, gloss, *source = row
    prompt, answer = (lemma, gloss) if skill == "recognition" else (gloss, lemma)
    # Avoid interpreting source text as HTML, media references or LaTeX.
    return [html.escape(s, quote=False).replace("[", "&#91;").replace("]", "&#93;")
            for s in [identity, skill, prompt, answer, *source]]


def guid(identity, skill):
    from anki.utils import base91
    digest = hashlib.sha256(("CrispFolio/v1/" + skill + "/" + identity).encode()).digest()
    return base91(int.from_bytes(digest[:8], "big"))


@contextmanager
def scratch():
    from anki.collection import Collection
    with tempfile.TemporaryDirectory() as folder:
        path = Path(folder) / "scratch.anki2"
        col = Collection(str(path))
        try:
            yield col
        finally:
            col.close()


def make_model(col):
    model = col.models.new("CrispFolio vocabulary v1")
    model["originalStockKind"] = 0
    model["sortf"] = 2
    for i, name in enumerate(FIELDS):
        field = col.models.new_field(name)
        field["id"] = MODEL + i + 1
        col.models.add_field(model, field)
    template = col.models.new_template("Recall")
    template.update(
        id=MODEL + 20,
        qfmt='<div dir="auto">{{Prompt}}</div><small>{{Edition}} · {{Reference}}</small>',
        afmt='{{FrontSide}}<hr id="answer"><div dir="auto">{{Response}}</div>'
             '<p><small>{{Attribution}} · {{Licence}}</small></p>',
    )
    col.models.add_template(model, template)
    col.models.add(model)
    # Anki allocates a different type ID in every scratch collection. Pin it
    # before adding any notes so a second export can update the same notes.
    # This touches only the fresh, private scratch database.
    for table, field in (("fields", "ntid"), ("templates", "ntid"), ("notetypes", "id")):
        col.db.execute(f"update {table} set {field}=? where {field}=?", MODEL, model["id"])
    col.close()
    col.reopen()
    return col.models.get(MODEL)


def write_new(path, data):
    # Never replace the input profile or an existing backup.
    with os.fdopen(os.open(path, os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o600), "wb") as target:
        try:
            target.write(data)
        except Exception:
            target.close()
            path.unlink()
            raise


def export_package(tsv, output, profile=None, skill="recognition", legacy=False):
    from anki.collection import AddNoteRequest, DeckIdLimit
    from anki.consts import CARD_TYPE_REV, QUEUE_TYPE_REV
    from anki.import_export_pb2 import ExportAnkiPackageOptions
    if output.suffix.lower() != ".apkg" or output.name.lower() == "collection.apkg":
        raise ValueError("Choose a deck name such as study.apkg")
    rows = read_deck(tsv)
    reviews = read_profile(profile)["reviews"] if profile else {}
    if skill not in SKILLS:
        raise ValueError("Unsupported vocabulary skill")
    with scratch() as col:
        model = make_model(col)
        did = col.decks.add_normal_deck_with_name("CrispFolio " + skill).id
        today = col.sched.today
        cutoff = datetime.fromtimestamp(col.sched.day_cutoff)
        notes, schedules = [], []
        for identity, (key, row) in rows.items():
            review = reviews.get(compact([key, skill, ""]))
            note = col.new_note(model)
            note.guid = guid(identity, skill)
            note.fields = [*note_fields(identity, skill, row), stamp(review)]
            notes.append(AddNoteRequest(note=note, deck_id=did))
            if review is not None:
                schedules.append((note, review))
        col.add_notes(notes)
        cards = []
        for note, review in schedules:
            card, = note.cards()
            due = instant(review["due"])
            last = instant(review["last"]) if review.get("last") else due
            card.type, card.queue = CARD_TYPE_REV, QUEUE_TYPE_REV
            card.due = today + max(0, anki_day(due, cutoff))
            card.ivl = max(1, round((due - last).total_seconds() / 86400))
            card.factor = round(review.get("ease", 2.5) * 1000)
            if not 1300 <= card.factor <= 65535:
                raise ValueError("Ease outside Anki's supported range")
            # Leave review counts, logs and FSRS state to Anki.
            cards.append(card)
        if cards:
            col.update_cards(cards)
        path = Path(col.path).with_name("study.apkg")
        col.export_anki_package(
            out_path=str(path), limit=DeckIdLimit(deck_id=did),
            options=ExportAnkiPackageOptions(with_scheduling=bool(profile), legacy=legacy),
        )
        write_new(output, path.read_bytes())
        return {"notes": len(notes), "scheduled": len(cards), "skill": skill, "legacy": legacy}


def load_package(col, path):
    from anki.import_export_pb2 import ImportAnkiPackageOptions, ImportAnkiPackageRequest
    if path.suffix.lower() != ".apkg" or path.name.lower() == "collection.apkg":
        raise ValueError("Expected an Anki deck package")
    # Only the user's own media-free study packages are in scope.
    with ZipFile(path) as archive:
        names = archive.namelist()
        if (len(names) != len(set(names)) or set(names) - {
            "collection.anki2", "collection.anki21", "collection.anki21b", "media", "meta"
        } or sum(i.file_size for i in archive.infolist()) > 256 * 1024 * 1024):
            raise ValueError("Expected a small media-free Anki deck")
    return col.import_anki_package(ImportAnkiPackageRequest(
        package_path=str(path.resolve()), options=ImportAnkiPackageOptions(with_scheduling=True)
    ))


def import_package(tsv, package, profile, output):
    from anki.consts import QUEUE_TYPE_REV, QUEUE_TYPE_LRN, QUEUE_TYPE_DAY_LEARN_RELEARN
    rows, data = read_deck(tsv), read_profile(profile)
    report = Counter()
    seen = set()
    with scratch() as col:
        loaded = load_package(col, package)
        ids = col.find_cards("")
        if loaded.log.found_notes != len(ids):
            raise ValueError("Expected exactly one card per distinct CrispFolio note")
        today = col.sched.today
        cutoff = datetime.fromtimestamp(col.sched.day_cutoff)
        for cid in ids:
            card = col.get_card(cid)
            note = card.note()
            if note.keys() != FIELDS or len(note.fields) != len(FIELDS) or card.ord != 0:
                raise ValueError("Unexpected Anki note type")
            identity, skill = note.fields[:2]
            if identity not in rows or skill not in SKILLS:
                raise ValueError("Unknown ID or skill in package")
            key, row = rows[identity]
            if (note.guid != guid(identity, skill)
                    or note.fields[:-1] != note_fields(identity, skill, row)):
                raise ValueError("Note identity, text or source does not match the stable TSV")
            rid = compact([key, skill, ""])
            if rid in seen:
                raise ValueError("Multiple schedules for one lexical ID and skill")
            seen.add(rid)
            current = data["reviews"].get(rid)
            if note.fields[-1] != stamp(current):
                report["conflicts"] += 1
                continue
            if card.odid or card.queue not in (
                QUEUE_TYPE_REV, QUEUE_TYPE_LRN, QUEUE_TYPE_DAY_LEARN_RELEARN
            ):
                report["skipped"] += 1
                continue
            # Existing private evidence stays intact, including every attempt.
            review = dict(current) if current is not None else {
                "successes": 0, "failures": 0, "assisted": 0, "self_assessed": 0,
                "streak": 0, "last_day": None, "last": None, "ease": 2.5,
            }
            if card.queue == QUEUE_TYPE_LRN:
                target = datetime.fromtimestamp(card.due, UTC)
            else:
                day = card.due - today
                target = day_start(day, cutoff)
                if current is not None:
                    original = instant(current["due"])
                    if max(0, anki_day(original, cutoff)) == max(0, day):
                        target = original
            if current is None or instant(current["due"]) != target:
                review["due"] = target.isoformat().replace("+00:00", "Z")
            if card.factor >= 1300 and not card.memory_state:
                if round(review.get("ease", 2.5) * 1000) != card.factor:
                    review["ease"] = card.factor / 1000
            data["reviews"][rid] = review
            report["unchanged" if current == review else "updated"] += 1
    if not seen:
        raise ValueError("No matching cards in package")
    write_new(output, (compact(data) + "\n").encode())
    return dict(report)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="action", required=True)
    export = commands.add_parser("export", help="Build a vocabulary deck in a scratch collection")
    export.add_argument("tsv", type=Path)
    export.add_argument("output", type=Path)
    export.add_argument("--profile", type=Path, help="Include private due-day and ease information")
    export.add_argument("--skill", choices=SKILLS, default="recognition")
    export.add_argument("--legacy", action="store_true", help="Use older Anki package format")
    restore = commands.add_parser("restore", help="Apply a personal deck's schedule to a profile copy")
    for arg in ("tsv", "package", "profile", "output"):
        restore.add_argument(arg, type=Path)
    args = vars(parser.parse_args())
    operation = export_package if args.pop("action") == "export" else import_package
    try:
        print(compact(operation(**args)))
    except ImportError:
        parser.error("Install the optional Anki backend as described in docs/LEARNING-ANKI.md")
    except Exception as error:
        parser.error(str(error))


if __name__ == "__main__":
    main()
