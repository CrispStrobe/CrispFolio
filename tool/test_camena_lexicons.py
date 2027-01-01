"""Unit tests for tool/camena_lexicons.py."""
from __future__ import annotations

import unittest
from xml.etree import ElementTree as ET

import camena_lexicons as cl


class CamenaLexiconsTest(unittest.TestCase):
    def test_decode_camena_beta_code(self) -> None:
        self.assertEqual(cl.decode_camena_beta_code("a)po\\"), "ἀπὸ")
        self.assertEqual(cl.decode_camena_beta_code("ptwmatw/dhs2 oi)ki/a"), "πτωματώδης οἰκία")
        self.assertEqual(cl.decode_camena_beta_code("e)pipo/laios2 oi)=kos2"), "ἐπιπόλαιος οἶκος")
        self.assertEqual(cl.decode_camena_beta_code("*)/abalos2"), "Ἄβαλος")
        self.assertEqual(cl.decode_camena_beta_code("dia\\ s1hmei/wn"), "διὰ σημείων")

    def test_parse_gesner_and_tail_isolation(self) -> None:
        xml = """<TEI.2><text><body><div1><div2><pb n="12"/>
        <p><emph>ABACVS [1]</emph>, i, m. [<foreign lang="GR">a)/bac</foreign>] tabula.</p>
        <p>Continuatio articuli.</p>
        <p>ABACTOR, ABIGO, v. ABIGO.</p>
        </div2></div1></body></text></TEI.2>"""
        entries = cl.parse_gesner(ET.fromstring(xml), "test.xml")
        self.assertEqual(len(entries), 2)
        self.assertEqual(entries[0]["headword"], "ABACVS")
        self.assertEqual(entries[0]["label"], "ABACVS [1]")
        self.assertIn("ἄβαξ", entries[0]["parts"][0])
        self.assertEqual(len(entries[0]["parts"]), 2)
        self.assertEqual(entries[1]["headword"], "ABACTOR")

    def test_parse_ducange_camena_markers_and_variants(self) -> None:
        xml = """<TEI.2><text><body><div1><div2><pb n="4"/>
        <p><term>ABACINARE</term> <def><hi><orth>Abbacinare</orth>,</hi> oculis privare.+</def></p>
        <p><term>ABACISTA</term> <def>Vide <ref>Abacus</ref>.#</def></p>
        </div2></div1></body></text></TEI.2>"""
        entries = cl.parse_ducange_camena(ET.fromstring(xml), "a-c.xml")
        self.assertEqual(len(entries), 2)
        self.assertEqual(entries[0]["headword"], "ABACINARE")
        self.assertEqual(entries[0]["variants"], ["Abbacinare"])
        self.assertIn("opening excerpt only (+)", entries[0]["note"])
        self.assertIn("complete (#)", entries[1]["note"])

    def test_parse_junius_preserves_chapter_and_greek(self) -> None:
        xml = """<TEI.2><text><body><div1><div2><head>DE AEDIFICIIS.</head><pb n="1"/>
        <p><term>Aedes ruinosae</term> <foreign lang="GR">ptwmatw/dhs2 oi)ki/a</foreign>. AL. Fellig Hausz.</p>
        </div2></div1></body></text></TEI.2>"""
        entries = cl.parse_term_direct(ET.fromstring(xml), "junius.xml")
        self.assertEqual(len(entries), 1)
        self.assertEqual(entries[0]["headword"], "Aedes ruinosae")
        self.assertIn("πτωματώδης οἰκία", entries[0]["parts"][0])
        self.assertIn("DE AEDIFICIIS.", entries[0]["note"])

    def test_clean_headword_skips_gap_placeholder(self) -> None:
        self.assertEqual(cl.clean_headword("[Greek word(s)]"), ("", ""))

    def test_parse_div2_head_with_greek_beta_code(self) -> None:
        xml = """<TEI.2><text><body><div1><pb n="5"/>
        <div2 type="section"><head>Quid Paroemiae proprium.</head>
        <p>Pertinent duo, <foreign lang="GR">to\\ qrullou/menon, kai\\ kaino/ths2,</foreign> hoc est.</p>
        </div2></div1></body></text></TEI.2>"""
        entries = cl.parse_div2_head(ET.fromstring(xml), "Manutius_adagia_01.xml")
        self.assertEqual(len(entries), 1)
        self.assertEqual(entries[0]["headword"], "Quid Paroemiae proprium")
        self.assertIn("τὸ θρυλλούμενον, καὶ καινότης", entries[0]["parts"][0])
        self.assertIn("Erasmus / Manuzio 1603", entries[0]["note"])

    def test_parse_weinrich_div3_extracts_german_variants(self) -> None:
        xml = """<TEI.2><text><body><div1><div2 type="chapter"><head>DE SCHOLARUM.</head><pb n="1"/>
        <div3 type="section"><head>Gymnasium <foreign lang="GE">Land-Schul, Fürsten-Schul.</foreign></head>
        <p>Illustris ludus. Patriis fundata Lycea sub oris.</p>
        </div3></div2></div1></body></text></TEI.2>"""
        entries = cl.parse_weinrich_div3(ET.fromstring(xml), "Weinrich_aerarium_1.xml")
        self.assertEqual(len(entries), 1)
        self.assertEqual(entries[0]["headword"], "Gymnasium")
        self.assertEqual(entries[0]["variants"], ["Land-Schul", "Fürsten-Schul"])
        self.assertIn("Weinrich 1677 · DE SCHOLARUM.", entries[0]["note"])

    def test_parse_div3_head_and_rossi_lonitzer_cleaning(self) -> None:
        parabolae = """<TEI.2><text><body><div1><div2><head>A</head><pb n="3"/>
        <div3><head>Abstinentia.</head><p>Vt medici abstinere iubent.</p></div3>
        </div2></div1></body></text></TEI.2>"""
        entries = cl.parse_div3_head(ET.fromstring(parabolae), "Lycosthenes_parabolae.xml")
        self.assertEqual(len(entries), 1)
        self.assertEqual(entries[0]["headword"], "Abstinentia")
        self.assertIn("Lycosthenes / Erasmus 1602 · A", entries[0]["note"])

        rossi = """<TEI.2><text><body><div1><div2><head>IV. FVLVIVS VRSINVS.</head>
        <p>Vir clarissimus.</p></div2></div1></body></text></TEI.2>"""
        r_entries = cl.parse_div2_head(ET.fromstring(rossi), "Rossi_pinacotheca_1.xml")
        self.assertEqual(r_entries[0]["headword"], "FVLVIVS VRSINVS")

        lon = """<TEI.2><text><body><div1><div2><head>SYCOMORUS. Caput I.</head>
        <p>Arbor est.</p></div2></div1></body></text></TEI.2>"""
        l_entries = cl.parse_div2_head(ET.fromstring(lon), "Lonitzer_historia_2.xml")
        self.assertEqual(l_entries[0]["headword"], "SYCOMORUS")

    def test_wave5_parsers_lauterbach_lotichius_pexenfelder_dupuy(self) -> None:
        laut = """<TEI.2><text><body>
        <div1><div2><head>I. 1. DE IUSTITIA ET IURE.</head>
        <p>Iurisprudentia [<foreign lang="GR">di/kaion</foreign>] est civilis prudentia.</p></div2></div1>
        <div1><head>INDEX.</head><div2><head>A.</head><p>Abigeatus. p. 674.</p></div2></div1>
        </body></text></TEI.2>"""
        laut_e = cl.parse_div2_head(ET.fromstring(laut), "Lauterbach_compendium_1.xml")
        self.assertEqual(len(laut_e), 1)
        self.assertEqual(laut_e[0]["headword"], "DE IUSTITIA ET IURE")
        self.assertIn("δίκαιον", laut_e[0]["parts"][0])
        self.assertIn("Lauterbach c. 1697", laut_e[0]["note"])

        lot = """<TEI.2><text><body>
        <div1><head>PARS TERTIA</head><div2><head>CONRADUS CELTES, Francus.</head><p>Poeta.</p></div2></div1>
        <div1><head>EPISTOLAE aliquot ad LOTICHIUM.</head><div2><head>Amico meo.</head><p>Salve.</p></div2></div1>
        </body></text></TEI.2>"""
        lot_e = cl.parse_div2_head(ET.fromstring(lot), "Lotichius_bibliotheca_3.xml")
        self.assertEqual(len(lot_e), 1)
        self.assertEqual(lot_e[0]["headword"], "CONRADUS CELTES, Francus")

        pex = """<TEI.2><text><body>
        <div1><head>JURIDICA VOCABULA.</head><div2><head>A.</head><pb n="1"/>
        <p>ABintestato, da kein letzter Will verhanden.</p></div2></div1>
        <div1><head>Index V. Germanico-Latinus.</head><div2><head>A.</head><pb n="50"/>
        <p>AAl / anguilla, sehr gross / decumana.</p></div2></div1>
        </body></text></TEI.2>"""
        jur = cl.parse_pexenfelder_juridica(ET.fromstring(pex), "pexenfelderindices.xml")
        de_la = cl.parse_pexenfelder_german(ET.fromstring(pex), "pexenfelderindices.xml")
        self.assertEqual(len(jur), 1)
        self.assertEqual(jur[0]["headword"], "ABintestato")
        self.assertIn("Juridica Vocabula", jur[0]["note"])
        self.assertEqual(len(de_la), 1)
        self.assertEqual(de_la[0]["headword"], "AAl")
        self.assertIn("Index Germanico-Latinus", de_la[0]["note"])

        dupuy = """<TEI.2><text><body><div1><div2><pb n="2"/>
        <p><term>Abbatis-villa.</term> Abbeville.</p>
        </div2></div1></body></text></TEI.2>"""
        dup_e = cl.parse_term_grouped(ET.fromstring(dupuy), "Dupuy_nomina.xml")
        self.assertEqual(len(dup_e), 1)
        self.assertEqual(dup_e[0]["headword"], "Abbatis-villa")
        self.assertIn("Dupuy 1634", dup_e[0]["note"])


if __name__ == "__main__":
    unittest.main()
