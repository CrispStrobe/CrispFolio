# Expanded opt-in lexical presets (v2)

The original v1 lists remain exactly unchanged. Version 2 additionally offers
small manually curated exploratory lists for Italian, Spanish, Portuguese,
Dutch, Persian, Sanskrit, Pali (romanized), Polish, Russian and Turkish.
These lists are conservative starting points, not comprehensive linguistic
inventories or validated optimal features. They intentionally retain common
negation forms, are exact folded-token matches, and do not infer clitics,
inflections, morphology, word boundaries or meaning.

The standalone Statistics and Research recipe preset buttons offer v2 lists
as editable exact terms. Candidate filtering still leaves all original token
positions, counts and denominators intact. Existing candidate profiles are
unchanged because they already store explicit terms. Unrecognized languages
return an empty preset.

Topic models continue using v1 by default, preserving prior recipes: for a
monolingual selection in a newly supported language, the topic stopword dialog
offers an explicit editable expanded list. This switches off the legacy
default toggle and keeps the actual selected list in the modelling receipt;
multilingual selections do not receive a global language-specific list.
A researcher may instead set their own exact stopwords or use no exclusion.

These additions need independent accuracy/utility ablations on licensed
corpora before any change to research defaults. The lists are not suitable as
automatic preprocessing of syntax, stylometry, authorship, concordance offsets
or citation evidence. For Sanskrit/Pali, Persian, and other morphologically
complex languages, verify the edition's script, segmentation and orthography;
an unsegmented clitic is not an individual token.
