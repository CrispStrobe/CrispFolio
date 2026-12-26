"""Normalization shared by the classical and learned rankers."""

import unicodedata


def reading_key(word):
    # Editors can omit internal sukūn, including on the article. Preserve
    # final sukūn because it can distinguish a jussive from an unmarked form.
    # Preserve hamza, shadda and vowel endings, and accept both tanwīn locations.
    word = unicodedata.normalize("NFC", word.replace("ٱ", "ا").replace("اً", "ًا"))
    return word[:-1].replace("ْ", "") + "ْ" if word.endswith("ْ") else word.replace("ْ", "")
