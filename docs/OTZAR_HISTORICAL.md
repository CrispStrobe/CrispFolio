# Historical Otzar gap batch

Otzar was used for title discovery only; every payload is an independent,
exact Sefaria version with matching live and export licence, source identity,
author topics, schema and payload hash. No Otzar text or images are imported.
The refreshed coverage audit found 726 title gaps without an active or
reserved exact edition as of the preceding HF catalogue and GitHub registry
snapshot. This count is a discovery estimate, not the number of licensable
works.

This batch reviews 44 exact candidates. 34 Tier-A witnesses (PD, CC0 or CC BY)
passed local acquisition, collision preflight and the real Dart reader-pack
conversion: **60,845 reader passages**, 49,517,887 source bytes and 5,587,895
Hebrew-script words.  Five OCR-labelled Chiddushei HaRim versions, four very
small witnesses and one author-topic mismatch were held. See
[edition registry](../tool/otzar_historical_editions.json),
[review decisions](../tool/otzar_historical_audit.json) and
[additional candidate metadata](../tool/otzar_historical_candidates.json).
The latter is discovery evidence only, not a licence clearance or publication
manifest.

Highlights include historical editions of Beit HaLevi, Ahavat Yehonatan,
Chatam Sofer, Levush HaOrah, Meshekh Chokhmah, Melammed Lehoil, two Kaf HaChayim
volume groups, Otzar Midrashim (New York 1915), Meiri, Mordechai,
Tosafot HaRosh and Tosafot Yeshanim. English witnesses include the 1862
Etheridge Targum Pseudo-Jonathan and selected responsa anthology excerpts,
not complete translations. The 1812 Rashba witness is only a fragment.
Structure is retained; scholarly completeness and proofreading are not
independently established. OCR metadata, unknown rights, conflicting
Wikisource licence metadata and mismatched source identities remain excluded.

Publication must use the single leased HF workflow with a current catalogue
collision check, exact source reacquisition and Dart pack verification.
A reader offer is enabled only on the immutable receipt; the pending
registry alone does not activate anything.

## Publication verification

HF revision `b22ac163f6408d454261717833cb28683a83a3dc`; registry SHA-256 `79161ce77af8be59dba4501ab5bd057805cb520381df2fababe3dd77355b119d`. Independent readback verified all 34 payloads, six metadata files, 17 retained upstream rights markers and 34 immutable reader pins. Publication workflow 52696705924 succeeded; local and hosted reader-pack verification passed.
