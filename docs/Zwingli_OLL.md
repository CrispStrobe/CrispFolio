# MED-44 — Zwingli, historical English translations (2026-12-28)

[Selected Works of Huldrich Zwingli](https://oll.libertyfund.org/titles/zwingli-selected-works-of-huldrich-zwingli), ed. Samuel Macauley Jackson, Philadelphia: University of Pennsylvania, 1901. [Official EPUB](https://oll-resources.s3.us-east-2.amazonaws.com/oll3/store/titles/1682/zwingli-selected-works-of-huldrich-zwingli.epub). Its `toc.html` expressly states the text is in the public domain; the edition copyright page explicitly distinguishes **Text and Notes copyright 1901** from the **Introduction copyright 1972**. The download contains a later edition with that modern introduction. Restrict ingestion to the five exact historical selection chapter IDs within `lf0763_div_013`; never copy the modern introduction, modern publisher front matter, covers, images or whole EPUB to HF. No rights inference based only on Zwingli's death date. Text and linked notes are credited to the OLL edition; 1901 translators are Lawrence A. McLouth (German), Henry Preble and George W. Gilmore (Latin). The English selection is not the original German/Latin corpus.

| Source chapter | Reader author | Text | Source paragraphs |
| --- | --- | --- | ---: |
| lf0763_div_014 | Huldrych Zwingli | Letter to Erasmus Fabricius (1522) | 21 |
| lf0763_div_016 | Swiss preachers, including Zwingli | Petition to the Bishop of Constance (1522) | 6 |
| lf0763_div_017 | Zurich Disputation, including Zwingli | Acts of the Zurich Disputation (1523), including all Sixty-Seven Articles | 186 |
| lf0763_div_079 | Zurich Council | Ordinance on Marriage | 24 |
| lf0763_div_083 | Huldrych Zwingli | Refutation of the Tricks of the Baptists | 131 |

Five Tier A variants. Keep historical paragraph IDs, headings, page marks, collective signatures and linked 1901 notes, with explicit `article-1` through `article-67` inside the proceedings rather than duplicating the full article text. Validate all 67 Roman-numbered source labels in order. Original EPUB and XHTML SHA-256, metadata/source paths and all converted TEI SHA-256 hashes recorded in `tool/zwingli_oll_audit.json`. All five converted payloads passed local actual reader import (468 passages; 67 individually addressable article references). No source images uploaded. Public-domain text sensitivity: historical polemics remain contextualized as primary sources, not endorsed.

Use the same single publication runner as ReF (two leased, independently verified HF receipts), and pin only after independent verification. Future work: source-original Zwingli text (Böckel/German, critical UZH Corpus Reformatorum edition only if permissions established), original letters and Bullinger.

Verified publication: [run 52401187399](https://github.com/CrispStrobe/CrispFolio/actions/runs/52401187399), [immutable HF revision e32bae7736adff2257cb84bd42f738c44b33afed](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/e32bae7736adff2257cb84bd42f738c44b33afed), receipt `audit/medieval_23fc756d91ab7db2757317b2539971674f2167db40535a4e59074aedbddabc24.json`. All five payloads independently re-downloaded and matched their exact size and SHA-256, including local re-verification of receipt.
