# German prints in old type, read from their scans

Work in progress; paths still point to a working folder. In this order:

1. `read_volumes.py SECONDS` takes the page images of the volumes in `order.txt` from the Internet Archive and reads them with Tesseract and the model
   [`frak2021`](https://ub-backup.bib.uni-mannheim.de/~stweil/tesstrain/frak2021/) of Mannheim University Library. 98.8 % of the words of Ambrose's *De fuga saeculi* were right.
2. `lex.py` and `fix.py` collect misread words (`mebr` for `mehr`), but only if a German dictionary does not know them.
3. `hocr.py` and `scan.py` leave out running heads and notes, by the size of the letters and the gaps between the lines, and make paragraphs and headings.
4. `chap.py` finds the numbered chapters.
