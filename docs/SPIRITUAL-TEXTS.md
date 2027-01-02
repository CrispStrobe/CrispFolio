# Theology, letters and spiritual writings

The [edition register](../tool/spiritual_texts.json) identifies ten Gutenberg transcriptions, including historical translations and an anthology. It records the language, edition, credit, byte count and SHA-256 for each complete download. The reader uses the historical public-domain text. Retain the full Project Gutenberg licence in distributed source files and observe [Gutenberg’s terms](https://www.gutenberg.org/license). The [US catalogue](https://www.gutenberg.org/) designation is territorial. Check the credited contributors and local terms separately for other uses.

| Text | Scope |
|---|---|
| [Augustine](https://www.gutenberg.org/ebooks/33849) | Latin Confessiones, Oxford 1838. Keep separate from the held English VN edition. |
| [François de Sales](https://www.gutenberg.org/ebooks/53540) | French Introduction à la vie dévote, 1832 |
| [Catherine of Siena](https://www.gutenberg.org/ebooks/7403) | Selected letters, Scudder translation and introduction. The register dates the translation rather than the unspecified printing. |
| [Teresa of Ávila](https://www.gutenberg.org/ebooks/8120) | Autobiography, Lewis translation with Zimmerman’s introduction and notes, 1904 |
| [Peter Abelard](https://www.gutenberg.org/ebooks/14268) | Historia calamitatum, Bellows translation with Cram’s introduction |
| [Abelard and Héloïse](https://www.gutenberg.org/ebooks/35977) | Hughes literary rendering, additional poems. No automatic equivalence with the medieval Latin letters. |
| [Inge](https://www.gutenberg.org/ebooks/4664) | Historical selections from Eckhart, Tauler, Suso, Ruysbroek and Theologia Germanica with commentary |
| [Pascal](https://www.gutenberg.org/ebooks/73959) | Provincial Letters with M’Crie’s introduction and notes |
| Guyon, [Short Method](https://www.gutenberg.org/ebooks/24989) and [Spiritual Torrents](https://www.gutenberg.org/ebooks/25133) | Two separate English texts sharing front matter, London 1875. Both credit A. W. Marston. The expanded identification is an attribution. |

Paderborn ECC articles appear only as optional links in work details. The sampled Bellarmine PDFs yielded catalogue sheets and no body text. No scan or encyclopedia article is included. The Guyon pair shares 877 distinct six-word sequences, including front matter, out of 16,493 and 31,529 respectively. Counts use lowercase word runs between the Gutenberg start and end markers. Do not treat them as independent model evaluation data.

## Reproduction

Run `python tool/spiritual_texts.py OUT` to validate all source bytes. Pass `--cache DIR` to read numbered Gutenberg text files from disk. The importer refuses changes even if the Gutenberg identifier stays the same. Without a verified HF pin, the generated reader uses the registered Gutenberg URL and checks the same digest. The source server may limit browser downloads.

After publication, run `python tool/verify_spiritual_texts.py REVISION --save OUT` to compare the immutable audit, catalogues, manifest and every raw payload. Regenerate the spiritual-texts collection with the repository generator. Run `dart run tool/spiritual_texts_smoke.dart DIR` in packages/folio_import using the numbered cache for direct mode or the saved HF root for pinned mode. The test reopens every pack and rejects corrupt content.
