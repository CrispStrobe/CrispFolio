"""Exact edition-level PD-granted OCR with Sefaria native references."""
from argparse import ArgumentParser
from pathlib import Path
from otzar_gap_stage import stage

# The exact live source URLs and version notes are reviewed, not a general
# licence override. Unlike the independent Dicta CC BY-SA archives, these
# are separately granted edition-specific Sefaria OCR payloads.
FAMILIES = (
    ('Chiddushei HaRim on Bava Batra', 'Warsaw, 1880', 'yitzchak-meir-rotenberg-alter', 'Yitzchak Meir Rothenberg Alter', ('yitzchak-meir-rotenberg-alter',), {'Public Domain'}, 'nli.org.il'),
    ('Chiddushei HaRim on Bava Kamma', 'Warsaw, 1880', 'yitzchak-meir-rotenberg-alter', 'Yitzchak Meir Rothenberg Alter', ('yitzchak-meir-rotenberg-alter',), {'Public Domain'}, 'nli.org.il'),
    ('Chiddushei HaRim on Bava Metzia', 'Warsaw, 1880', 'yitzchak-meir-rotenberg-alter', 'Yitzchak Meir Rothenberg Alter', ('yitzchak-meir-rotenberg-alter',), {'Public Domain'}, 'nli.org.il'),
    ('Chiddushei HaRim on Gittin', 'Warsaw, 1878', 'yitzchak-meir-rotenberg-alter', 'Yitzchak Meir Rothenberg Alter', ('yitzchak-meir-rotenberg-alter',), {'Public Domain'}, 'nli.org.il'),
    ('Chiddushei HaRim on Ketubot', 'Warsaw, 1875', 'yitzchak-meir-rotenberg-alter', 'Yitzchak Meir Rothenberg Alter', ('yitzchak-meir-rotenberg-alter',), {'Public Domain'}, 'nli.org.il'),
    ('Chiddushei HaRim on Kiddushin', 'Warsaw, 1875', 'yitzchak-meir-rotenberg-alter', 'Yitzchak Meir Rothenberg Alter', ('yitzchak-meir-rotenberg-alter',), {'Public Domain'}, 'nli.org.il'),
    ('Chiddushei HaRim on Shevuot', 'Warsaw, 1881', 'yitzchak-meir-rotenberg-alter', 'Yitzchak Meir Rothenberg Alter', ('yitzchak-meir-rotenberg-alter',), {'Public Domain'}, 'nli.org.il'),
    ('Divrei David on Rashi', 'Warsaw, 1882', 'david-halevi-segal', 'David ha-Levi Segal', ('david-halevi-segal',), {'Public Domain'}, 'nli.org.il'),
    ("Nachalat Ya'akov", 'Lamberg, 1887', 'jacob-lorberbaum', 'Jacob Lorberbaum', ('yaakov-lorberbaum',), {'Public Domain'}, 'nli.org.il'),
)
REVIEWED = {
    ('Chiddushei HaRim on Bava Batra', 'Warsaw, 1880'): ('https://www.nli.org.il/he/books/NNL_ALEPH990011862840205171/NLI', 'This text was digitized and released into the public domain by <a href="http://dicta.org.il">Dicta: The Israel Center for Text Analysis</a>, using a state-of-the-art OCR pipeline leveraging a custom-built transformer-based language model for Rabbinic Hebrew.'),
    ('Chiddushei HaRim on Bava Kamma', 'Warsaw, 1880'): ('https://www.nli.org.il/he/books/NNL_ALEPH990011862840205171/NLI', 'This text was digitized and released into the public domain by <a href="http://dicta.org.il">Dicta: The Israel Center for Text Analysis</a>, using a state-of-the-art OCR pipeline leveraging a custom-built transformer-based language model for Rabbinic Hebrew.'),
    ('Chiddushei HaRim on Bava Metzia', 'Warsaw, 1880'): ('https://www.nli.org.il/he/books/NNL_ALEPH990011862840205171/NLI', 'This text was digitized and released into the public domain by <a href="http://dicta.org.il">Dicta: The Israel Center for Text Analysis</a>, using a state-of-the-art OCR pipeline leveraging a custom-built transformer-based language model for Rabbinic Hebrew.'),
    ('Chiddushei HaRim on Gittin', 'Warsaw, 1878'): ('https://www.nli.org.il/he/books/NNL_ALEPH990011862840205171/NLI', 'This text was digitized and released into the public domain by <a href="http://dicta.org.il">Dicta: The Israel Center for Text Analysis</a>, using a state-of-the-art OCR pipeline leveraging a custom-built transformer-based language model for Rabbinic Hebrew.'),
    ('Chiddushei HaRim on Ketubot', 'Warsaw, 1875'): ('https://www.nli.org.il/he/books/NNL_ALEPH990011862820205171/NLI', 'This text was digitized and released into the public domain by <a href="http://dicta.org.il">Dicta: The Israel Center for Text Analysis</a>, using a state-of-the-art OCR pipeline leveraging a custom-built transformer-based language model for Rabbinic Hebrew.'),
    ('Chiddushei HaRim on Kiddushin', 'Warsaw, 1875'): ('https://www.nli.org.il/he/books/NNL_ALEPH990011862820205171/NLI', 'This text was digitized and released into the public domain by <a href="http://dicta.org.il">Dicta: The Israel Center for Text Analysis</a>, using a state-of-the-art OCR pipeline leveraging a custom-built transformer-based language model for Rabbinic Hebrew.'),
    ('Chiddushei HaRim on Shevuot', 'Warsaw, 1881'): ('https://www.nli.org.il/he/books/NNL_ALEPH990011862850205171/NLI', 'This text was digitized and released into the public domain by <a href="http://dicta.org.il">Dicta: The Israel Center for Text Analysis</a>, using a state-of-the-art OCR pipeline leveraging a custom-built transformer-based language model for Rabbinic Hebrew.'),
    ('Divrei David on Rashi', 'Warsaw, 1882'): ('https://www.nli.org.il/he/books/NNL_ALEPH990018701770205171/NLI', "This text was digitized and released into the public domain by <a href='https://dicta.org.il/'>Dicta: The Israel Center for Text Analysis</a>, using a state-of-the-art OCR pipeline leveraging a custom-built transformer-based language model for Rabbinic Hebrew."),
    ("Nachalat Ya'akov", 'Lamberg, 1887'): ('https://www.nli.org.il/he/books/NNL_ALEPH990019358960205171/NLI', "This text was digitized and released into the public domain by <a href='https://dicta.org.il/'>Dicta: The Israel Center for Text Analysis</a>, using a state-of-the-art OCR pipeline leveraging a custom-built transformer-based language model for Rabbinic Hebrew."),
}
if __name__=="__main__":
    p=ArgumentParser()
    for k in ("gaps","catalog","repo","cache","output","registry","audit"):p.add_argument("--"+k,type=Path,required=True)
    a=p.parse_args()
    stage(a.gaps,a.catalog,a.repo,a.cache,a.output,a.registry,a.audit,FAMILIES,REVIEWED)
