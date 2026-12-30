# Receipt-backed Otzar Bible commentary projection

The 21 published Radak *on Nach* witnesses and nine Rashi Pentateuch witnesses
declare explicit many-to-one Chapter/Verse/Comment (or Paragraph) source
structures. Validate their immutable source arrays against the actual WLC
reader's MACULA verse inventory; do not infer links from titles or corresponding
paragraph positions. The [audit](../tool/otzar_bible_links.json) records the
exact receipt, source digest, version, original numbering and address
coverage of each witness. It stores no base text. The 23,213 WLC verse
addresses were derived using the same filtering as the MACULA pack importer.

Of 28,971 text-bearing source segments, 28,970 have valid base verse addresses.
Radak on Isaiah has one source comment at ISA.36.30, which does not exist in
the checked base witness. The source comment remains readable at its native
address, but the app does not project it to a verse or guess a replacement.
The links use the edition ID, exact version, language, source URL and
receipt-gated index, and the verse must occur in the installed Bible pack.
Native comment references and bookmarks remain unchanged; the existing Bible
study index offers forward and reverse navigation. The source addresses are
structural evidence, not a human-reviewed semantic or word alignment.

Future editions can use this workflow when their official source index has
the same explicit chapter/verse/comment mapping and an active verified
receipt. Re-run:
```
python tool/otzar_bible_links.py WLC.tsv tool/otzar_bible_links.json PAYLOAD_ROOT...
python tool/generate_judaica_navigation.py
python -m unittest discover -s tool -p test_generate_judaica_navigation.py
dart test packages/folio_tools/test/parallel_judaica_test.dart
```
Unverified or rights-held sources, unmatched addresses, differing native
schemas and source identity drift abstain. No text is rehosted by this
navigation change.
