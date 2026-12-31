# Latin name lexicon

The name lexicon is generated from [reviewed source data](../tool/data/latin_names.json).
Run `python3 tool/latin_names.py` from the repository root to regenerate the
Dart file, or add `--check` to verify that the generated file is current.

Entries can carry English, German and French glosses, spelling aliases,
a broad entity class and dictionary-specific article identifiers.
Inflection blocks combine a lemma with a reusable paradigm and its stem,
or list individual forms for irregular or sparsely attested names.
Keep unknown fields absent and use case-neutral forms for names whose bare
spelling does not identify a case. Assign locative readings only where
the paradigm or an explicit form supports them.

The initial source is the repository's reviewed Clementine Vulgate name
inventory and first-party glosses. The new classical paradigms for Caesar,
Cicero, Vergilius and Roma are also first-party. The new paradigms generate
grammatical candidates and do not claim that every form occurs in a corpus.
Georges references are numeric article identifiers. The index contains no
dictionary article text.

`latinNames` looks up inflected readings. `latinNameEntries` resolves a
lemma or alias to lexical records, which supply glosses and links for
`latinNameHints`. `latinNameDictionaryLemmas` supplies alternate lookup
keys to installed dictionaries. An article link is available where its
identifier has been reviewed. Dictionaries with their own entry indexes
can look up each spelling directly. The individual readings of
*Philippi* and *Philippus* remain distinct. An entry such as *Jesus*
can refer to more than one historical person.
