# Exchange vocabulary and schedules with Anki

Use this optional, offline desktop tool to transfer a CrispFolio vocabulary deck
to Anki, study there, and bring scheduled due dates and compatible ease values
back into a new copy of the private learning profile. Each package covers one
skill, either recognition or production. Context, spelling and grammar exercises
stay in CrispFolio.

## Prepare a deck

1. In Learn, choose **Export Anki TSV with stable identity and rights**. Keep this
   original UTF-8 TSV for the return trip. Every row must contain its lexical ID,
   lemma, gloss, edition, reference, licence and attribution.
2. Export your private learning profile as JSON. Keep a backup. A package
   exported with `--profile` contains personal scheduling data and a fingerprint
   of each exported review. Omit that option to create a clean deck for sharing
   where the source licences allow it.
3. Use a separate Python environment. The optional official
   [Anki backend](https://pypi.org/project/anki/26.11/) is AGPL-3.0-or-later.
   Install it separately on the desktop. It is absent from CrispFolio's app,
   app build, store bundle and default CI dependencies. Tests used Python 3.12
   on Linux with Anki 26.11. The bridge depends on this version's scratch
   database schema for stable note type IDs.

```sh
python3 -m venv .venv-anki
.venv-anki/bin/python -m pip install 'anki==26.11'
.venv-anki/bin/python tool/learning_anki.py export deck.tsv study.apkg --profile profile.json
```

Add `--skill production` for gloss-to-lemma cards. Use a different filename for
each skill. Add `--legacy` for the older package format. The command creates
new files only. Avoid the reserved filename `collection.apkg`.

## Study and restore

Import the deck in Anki with **Import any learning progress** enabled for your
personal deck. When done, export that deck as **Anki Deck Package** with
**Include Scheduling Information** enabled and media disabled. Keep these
cards and their original note fields intact. Export only the matching deck.
Use only your own trusted, media-free deck packages. The bridge never opens
your live Anki collection. Anki imports each package into an isolated temporary
collection and may decompress its contents there.

```sh
.venv-anki/bin/python tool/learning_anki.py restore deck.tsv reviewed.apkg profile.json restored.json
```

Read the counts before importing `restored.json` in Learn. Each changed
schedule counts as `updated`. An untouched review counts as `unchanged`.
Cards in new, suspended, buried, preview or filtered queues are skipped.
A `conflicts` count means the local review diverged from the exported baseline.
The bridge keeps the local version. Use a fresh export from your current
CrispFolio profile to start another transfer. Anki may keep existing schedules
when re-importing matching notes. This workflow transfers snapshots in each
direction. Avoid simultaneous edits and keep the original files.

- Notes have stable Anki GUIDs, stable field and template IDs, and a persistent
  note type ID across exports. Restore checks each lexical ID, skill, GUID,
  prompt, answer, citation and rights field against the original TSV. A mismatch
  aborts the operation before writing any profile.
- Anki review cards use day granularity. Export projects overdue cards to
  today, rounds the interval since the last attempt to at least one day and
  uses the temporary collection's local day boundary. An unchanged day keeps
  the original exact due timestamp on return. A changed day uses its local
  start, so non-default rollover settings can shift the time. Anki intraday
  learning and relearning queues return their precise scheduled second.
- A compatible Anki ease factor transfers at thousandth precision. FSRS memory
  state, review intervals, history and scheduler-specific learning steps stay in
  Anki. CrispFolio computes its next interval from its own evidence.
- Restore retains existing successes, lapses, streaks, last attempts, hints,
  notes, preferences, declarations and unrelated skills. Newly scheduled
  reviews start with zero successes and zero streak. Answering an Anki card
  alone never confers measured mastery.
- Profiles and study packages remain private. The bridge sends no requests,
  copies no recordings and writes no review logs on export.

See the official [Anki export](https://docs.ankiweb.net/manual/exporting) and
[package import](https://docs.ankiweb.net/manual/importing/packaged-decks)
manuals for Anki's own options and update behavior.

## Verification

```sh
PYTHONPATH=tool .venv-anki/bin/python -B -m unittest -v test_learning_anki
```

The optional integration suite runs against native Anki temporary collections,
including modern and legacy package import, a real scheduler answer, a changed
due day and ease, repeated exports, conflict handling and tampered fields.
Without the optional backend, the standard-library tests still run.

On 29 December 2026 the [interchange suite](https://github.com/CrispStrobe/CrispFolio/actions/runs/52468619115)
passed all ten tests separately with the official Python backends 25.9.2 and 26.11.
These checks exercise scheduler and package APIs in scratch collections. Desktop
GUI behavior and real device synchronization remain unverified. The backend
stays outside the app and the source dataset.

### Calendar boundaries

The [calendar regression run](https://github.com/CrispStrobe/CrispFolio/actions/runs/52472527254)
passed 11 tests on each of 25.9.2 and 26.11. The tests cover the Berlin and New York
23-hour and 25-hour review days. If a local rollover falls in a missing hour, the
bridge uses the first valid minute. For a repeated hour it uses the first occurrence
and compares absolute instants, keeping due cards due through the second occurrence.
An unchanged review day preserves the original exact timestamp. Intraday learning
steps continue to use absolute times. Delayed recall counters survive schedule exchange.
