// Made by tool/generate_works.py. Do not change by hand.

import 'bonaventure.g.dart' as bonaventure;
import 'coptic.g.dart' as coptic;
import 'csel.g.dart' as csel;
import 'dfhg.g.dart' as dfhg;
import 'diorisis.g.dart' as diorisis;
import 'edcs.g.dart' as edcs;
import 'editions.g.dart' as editions;
import 'first1k.g.dart' as first1k;
import 'glaux.g.dart' as glaux;
import 'isicily.g.dart' as isicily;
import 'lacus_curtius.g.dart' as lacus_curtius;
import 'latin_library.g.dart' as latin_library;
import 'papyri.g.dart' as papyri;
import 'patrologia_graeca.g.dart' as patrologia_graeca;
import 'patrologia_latina.g.dart' as patrologia_latina;
import 'perseus_greek.g.dart' as perseus_greek;
import 'perseus_latin.g.dart' as perseus_latin;
import 'scta.g.dart' as scta;
import 'sefaria.g.dart' as sefaria;
import 'syriac.g.dart' as syriac;

/// The index of a collection, a work on each line.
String rowsOf(String collection) => switch (collection) {
  'perseus-greek' => perseus_greek.rows,
  'perseus-latin' => perseus_latin.rows,
  'first1k' => first1k.rows,
  'glaux' => glaux.rows,
  'diorisis' => diorisis.rows,
  'patrologia-graeca' => patrologia_graeca.rows,
  'csel' => csel.rows,
  'patrologia-latina' => patrologia_latina.rows,
  'editions' => editions.rows,
  'dfhg' => dfhg.rows,
  'lacus-curtius' => lacus_curtius.rows,
  'latin-library' => latin_library.rows,
  'papyri' => papyri.rows,
  'isicily' => isicily.rows,
  'edcs' => edcs.rows,
  'syriac' => syriac.rows,
  'coptic' => coptic.rows,
  'sefaria' => sefaria.rows,
  'bonaventure' => bonaventure.rows,
  'scta' => scta.rows,
  _ => '',
};
