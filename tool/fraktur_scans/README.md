# German prints in old type, read from their scans

`SCANS` names a working folder; it holds `ocr/`, `zip/`, `tess/` (with `frak2021.traineddata`), `order.txt`, the names of the volumes, and `by_hand/`,
our corrections: the folder [`fathers-de-scans-by-hand`](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/main/fathers-de-scans-by-hand) of the dataset. In this order:

1. `read_volumes.py SECONDS` takes the page images of the volumes in `order.txt` from the Internet Archive and reads them with Tesseract and the model
   [`frak2021`](https://ub-backup.bib.uni-mannheim.de/~stweil/tesstrain/frak2021/) of Mannheim University Library. 98.8 % of the words of Ambrose's *De fuga saeculi* were right.
   Volumes that Google scanned have no JP2 images, and their TIFF images are often tiny or lack the edge of a page; `read_volumes.py` draws the pages from the PDF instead.
   `other_copy.py VOLUME COPY FIRST LAST PAGE` fills in pages that a scan lacks from another copy of the same print.
2. `lex.py FOLDER` (with proofread TEI) and `fix.py` collect misread words (`mebr` for `mehr`), but only if a German dictionary does not know them.
   Then `again.py` reads the worst pages a second time, and the word lists are made anew.
   `tall.py VOLUME…` repairs lines whose first word was read together with the first letter of the short line below.
   `wikisource_words.py` counts the words of the proofread pages of German Wikisource (129 million on 2026-12-28), and `unknown.py` lists the words
   of a finished work that neither they nor the dictionary know. `by_hand/words.json` holds the misreadings found so, looked over one by one.
   `greek.py` reads the Greek words in the text again with Tesseract's own model `grc`; what it proposes has to be looked over.
   `by_hand/` holds the pages that no program can read, copied from their pictures (`VOLUME_PAGE.tsv`), and single corrected lines (`lines.json`).
   For a book in roman type, read it with both `frak2021` and `MODEL=deu`; `roman.py` then joins the two, and a third reading (`MODEL=fra+deu`)
   helps it with stops and quotation marks. `hanging.py` finds the numbers of stanzas in the
   margin, and `italic.py` takes out what the translator put before every paragraph in italics. `by_hand/names.json` tells for a volume how names are
   printed whose marks no model reads (`Schäpür`: Schâpûr).
3. `hocr.py` and `scan.py` leave out running heads and notes, by the size of the letters and the gaps between the lines, and make paragraphs and headings.
4. `chap.py` finds the numbered chapters: of all rising rows of numbers the best one, so that a misread number is taken where it fits.
   In a commentary on the psalms, the running heads (`Erklärung des 24. Psalmes`) limit the numbers.
5. `tei.py OUT [part of an id]` writes the works that [`german_scans_works.json`](../german_scans_works.json) lists, and says which chapters and sections are missing.
   In a dialogue (`speakers`), every speech becomes a paragraph.
6. `against.py OURS THEIRS LEVEL` compares numbers and lengths with another edition.
