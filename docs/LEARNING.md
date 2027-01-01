# Corpus-Based Vocabulary & Grammar Learning

CrispFolio turns any installed, annotated edition (such as `sblgnt`, `wlc`, or a lemma-tagged classical text) into an offline vocabulary and grammar trainer. Your progress stays private in local device storage, separate from reading plans and exported texts.

---

## 1. Getting Started in the Reader App

1. Open **Learn** from the main menu (or **Learn vocabulary** inside an open book’s menu, or **Learn this word** from any word’s details pane).
2. Pick a single installed annotated edition or **Study a collection** (multiple editions grouped by author or manual selection).
3. Narrow what you want to drill:
   - **Study a passage:** Enter book, chapter, or verse ranges separated by semicolons or newlines (e.g. `John 1-3; John 4:1-5`).
   - **Compare sections:** Rank chapters or books by your current vocabulary coverage and tap any section to focus on it.
   - **Saved words only:** Drill only words you bookmarked with **Save word**.
4. Choose your session settings: **New cards per day** (`0`, `3`, `5`, `8`, `12`), **Recognition** vs. **Production**, and **Typing** vs. **Multiple choice**.
5. Start **Review** or open **Guided practice**:
   - **Vocabulary sequence:** Recognition → Production → Spelling in context → Diacritics.
   - **Grammar sequence:** Parsing → Inflection → Principal parts → Syntax.

### Reading with the Vocabulary Overlay
Toggle **Vocabulary** in the reader’s view menu to shade words by your learning status (mastered, declared known, learning, or not yet studied). Search highlights and selected words take visual priority. In **Word by word** view, each word also displays a semantic readiness label.

### Device Pronunciation & Word Relationships
- Tap any word during study to inspect its **source occurrence** in context, **Word relationships** (cited derivations, compounds, and cognates), and private notes.
- Use **Device pronunciation** to choose a local synthetic voice (see [Speech Notes](LEARNING-SPEECH.md) for platform caveats and the distinction between synthetic and historical pronunciation).

---

## 2. How Spaced Repetition & Coverage Work

- **Five-day mastery:** Only the first unaided answer on a distinct UTC day advances a card’s streak. Intervals progress through **1 day → 3 days → ease-scaled intervals up to 30 days** (failures and hints revisit after 10 minutes; lapses reset the streak and lower ease).
- **Five review boxes:** Cards are grouped across five visual review boxes (zero streak, 1 day, 2 days, 3–4 days, and mastered) for quick inspection without altering their schedule.
- **Delayed recall:** Tracks unaided accuracy on due reviews taken at least 24 hours after the previous attempt (reported as `delayed_correct` and `delayed_attempts` in CLI/MCP).
- **Coverage vs. comprehension:** Readiness measures the share of running tokens in your selected passages whose lexical identities you have mastered or declared known. It measures vocabulary familiarity, not reading comprehension.
- **Strict edition evidence:** Glosses, inflection choices, principal parts, and syntax prompts come exclusively from the installed edition’s own annotations — missing forms are never invented, and ambiguous homographs are excluded from bare prompts.

---

## 3. CLI & MCP Commands

On the command line and in MCP, learning commands are stateless and safe: pass your private profile JSON with `--profile=@my-profile.json`, and write commands return the updated profile JSON without silently altering the app’s stored profile.

| CLI Command | MCP Tool | Key Parameters (`*` = required) |
|---|---|---|
| `folio learn-deck` | `learning_deck` | `text*`, `--editions`, `--ref`, `--limit=100` |
| `folio learn-coverage` | `learning_coverage` | `text*`, `--profile=@file`, `--editions`, `--ref`, `--limit=10` |
| `folio learn-sections` | `learning_sections` | `text*`, `--profile=@file`, `--ref`, `--depth=2`, `--limit=20`, `--suggestions=5` |
| `folio learn-preferences` | `learning_preferences` | `--profile=@file`, `--new=0\|3\|5\|8\|12`, `--multiple=yes\|no` |
| `folio learn-review` | `learning_review` | `text*`, `--profile=@file`, `--skill`, `--saved_only=yes\|no`, `--new`, `--multiple`, `--limit=20` |
| `folio learn-answer` | `learning_answer` | `text*`, `id*`, `--profile=@file`, `--context`, `--answer`, `--mode=typed\|assisted\|incorrect\|declare\|undeclare\|enroll\|save\|unsave` |
| `folio learn-tsv` | `learning_tsv` | `text*`, `--identity=basic\|stable` |

### Examples

```sh
# 1. Rank the 50 most frequent lemmas in SBLGNT (or a specific range)
folio learn-deck sblgnt --limit=50
folio learn-deck sblgnt --ref='John 1:1-5; John 2'

# 2. Measure your token coverage and rank chapters by readiness
folio learn-coverage sblgnt --profile=@profile.json
folio learn-sections sblgnt --profile=@profile.json --ref='John 1-3' --depth=2

# 3. Generate a review queue (recognition, production, parsing, inflection, principalParts, syntax)
folio learn-review sblgnt --profile=@profile.json --skill=recognition
folio learn-review sblgnt --profile=@profile.json --skill=principalParts --multiple=yes
folio learn-review sblgnt --profile=@profile.json --saved_only=yes

# 4. Submit an answer or mark a word known/saved (returns updated profile JSON)
folio learn-answer sblgnt G3056 --profile=@profile.json --answer="word" --mode=typed --json > profile.new.json

# 5. Export flashcards to Anki TSV (see LEARNING-ANKI.md for full Anki sync details)
folio learn-tsv sblgnt --identity=stable > sblgnt_anki.tsv
```

---

## 4. Exporting, Backups & Anki Sync

- **Profile backup:** Export or import your complete private profile as JSON from **Learn → Profile**. Copying a summary omits personal notes.
- **Anki integration:** See [Anki Integration Guide](LEARNING-ANKI.md) for identity-preserving TSV exports (`--identity=stable`) and optional desktop schedule transfer through an isolated Anki collection.

---

## Attribution & Credits

The adaptive ease scheduler, five-box mapping, and conjugation drill generator are adapted from the owner’s [WordUniverse](https://github.com/CrispStrobe/WordUniverse/tree/1a22b8effbd65f4093481159ee28d970c6f4527c/lib) implementation under CrispFolio’s [software licence](../LICENSE). Optional graded readers, lexicons, and authority records (such as MACULA Greek/Hebrew, Dodson CC0, and Greek Learner Texts Project editions) retain their individual licences and provenance; see [SOURCES.md](SOURCES.md) and [HISTORY.md](HISTORY.md) for full dataset provenance records.
