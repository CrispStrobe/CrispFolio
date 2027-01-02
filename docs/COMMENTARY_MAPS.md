# Declarative Bidirectional Commentary Maps

CrispFolio uses one universal, data-driven engine (`CommentaryMapDocument` in `folio_core`, `folio commentary-map` / MCP `commentary_map`, and `CommentaryMapPage` in the Flutter Reader) for **any** base text and its commentaries, supercommentaries, epitomes, glosses, or translations — without hardcoding any work in Dart.

This supports hundreds of traditions with a single format:
- **Maimonides’ *Guide for the Perplexed*** + Efodi, Asher Crescas, Isaac Abarbanel, Shem Tov, and Moses Narboni (see [GUIDE_CHAPTERS.md](GUIDE_CHAPTERS.md))
- **Aristotle** (*Metaphysics*, *De Anima*, *Physics*, *Nicomachean Ethics*) + Alexander of Aphrodisias, Themistius, Philoponus, Simplicius, Averroes (*Short/Middle/Long Commentaries*), and Thomas Aquinas
- **Plato** (*Timaeus*, *Parmenides*, *Alcibiades*) + Proclus, Olympiodorus, Damascius, and Ficino
- **Avicenna** (*al-Shifāʾ*, *al-Ishārāt wa-l-tanbīhāt*) + Fakhr al-Dīn al-Rāzī, Naṣīr al-Dīn al-Ṭūsī, and Quṭb al-Dīn al-Rāzī
- **Peter Lombard’s *Sentences***, Biblical & Talmudic commentaries, and Qur’ānic *tafsīr* traditions

---

## Format (`.commentary-map.json` / `.commentary-map.json.gz`)

Store maps in the dataset (e.g. `cstr/crispfolio-sources/commentary-maps/<id>.commentary-map.json.gz`) or import them locally into `<FOLIO_HOME>/commentary-maps/` (and browser IndexedDB via the Reader):

```json
{
  "version": 1,
  "id": "aristotle-metaphysics-commentaries",
  "title": "Aristotle — Metaphysics & Commentaries",
  "base_key": "aristotle",
  "base_work_id": "work:aristotle/metaphysics",
  "basis": "Bekker-section candidate mapping across Greek and Arabic commentaries.",
  "licence": "CC0-1.0",
  "editions": [
    {
      "key": "aristotle",
      "pack_id": "grc.aristotle.metaphysics",
      "author": "Aristotle",
      "title": "Metaphysics",
      "language": "grc",
      "canonical_work_id": "work:aristotle/metaphysics",
      "role": "base"
    },
    {
      "key": "averroes",
      "pack_id": "ar.averroes.tafsir-ma-bad-al-tabia",
      "author": "Ibn Rushd (Averroes)",
      "title": "Tafsīr mā baʿd al-ṭabīʿa",
      "language": "ar",
      "role": "commentary",
      "aliases": ["ibn-rushd"]
    }
  ],
  "units": [
    {
      "id": "Book 1.1",
      "group": "Book 1",
      "number": 1,
      "label": "Alpha 1 (980a)",
      "aliases": ["980a"],
      "refs": { "aristotle": "980a" },
      "notes": { "averroes": "Export gap in this witness." }
    },
    {
      "id": "Book 2.1",
      "group": "Book 2",
      "number": 1,
      "label": "Alpha elatton 1 (993a)",
      "aliases": ["993a"],
      "refs": { "aristotle": "993a", "averroes": "2.1" }
    }
  ]
}
```

Compact chapter-index JSON files such as [`docs/guide-chapters.json`](guide-chapters.json) (`{"basis": ..., "sources": {...}, "chapters": [...]}`) are also accepted directly without conversion.

---

## CLI, MCP & Reader Usage

```bash
# Import any declarative map into persistent local storage (<FOLIO_HOME>/commentary-maps/)
folio commentary-map --action=import --id=maimonides-guide-he --map=@docs/guide-chapters.json

# List stored maps (optionally filtered by --pack=<id> or --work=<canonical_id>)
folio commentary-map --action=list

# Forward lookup (base -> commentaries), showing explicit gaps and honest unreviewed labels
folio commentary-map --map=maimonides-guide-he --ref="Part 2.1.1"

# Reverse lookup (commentary -> base + sibling commentaries)
folio commentary-map --map=maimonides-guide-he --from=abarbanel --ref="II.19"

# Group-filtered coverage & gap matrix (text, markdown, tsv, or json)
folio commentary-map --map=maimonides-guide-he --group=2 --gaps_only=yes --format=tsv

# Layer human scholarly reviews without mutating the pinned dataset map
folio commentary-map --map=maimonides-guide-he --ref="Part 1.1.1" --reviews=@reviews.tsv --format=markdown
```

- **MCP tool:** `commentary_map` exposes the exact same actions (`list`, `import`, `resolve`, `coverage`, `export`, `remove`) and parameters.
- **Evidence honesty:** Every unreviewed link stays labelled `Unreviewed candidate`. When matching packs are installed locally (`--attest=yes`), CrispFolio extracts script-agnostic incipits and folded lexical-overlap tokens across Greek, Latin, Arabic, Hebrew, Syriac, Persian, and Sanskrit as an inspectable corroboration aid without auto-promoting unreviewed status.
- **Flutter Reader:** Any stored `CommentaryMapDocument` whose `base_work_id` or edition `pack_id` matches a work automatically appears as an interactive chip on **Work details**, opening `CommentaryMapPage` in the matching edition's direction.
