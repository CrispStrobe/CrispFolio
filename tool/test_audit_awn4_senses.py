import tempfile
import unittest
from pathlib import Path

from audit_awn4_senses import audit_awn4

SAMPLE_XML = """<?xml version="1.0" encoding="UTF-8"?>
<LexicalResource>
  <Lexicon id="awn4" label="Arabic WordNet" language="arb" version="4.0" license="https://creativecommons.org/licenses/by/4.0/">
    <LexicalEntry id="e1">
      <Lemma writtenForm="علم" partOfSpeech="n"/>
      <Sense id="s1" synset="awn4-06007902-n"/>
    </LexicalEntry>
    <LexicalEntry id="e2">
      <Lemma writtenForm="عدل" partOfSpeech="n"/>
      <Sense id="s2" synset="awn4-04857348-n"/>
    </LexicalEntry>
    <LexicalEntry id="e3">
      <Lemma writtenForm="عدل" partOfSpeech="v"/>
      <Sense id="s3" synset="awn4-00169614-v"/>
    </LexicalEntry>
    <LexicalEntry id="e4">
      <Lemma writtenForm="قانون" partOfSpeech="n"/>
      <Sense id="s4" synset="awn4-00612411-n"/>
    </LexicalEntry>
    <Synset id="awn4-06007902-n" ili="i68332">
      <Definition>كلمة غير رسمية (مستخلصة من الكلمات التي تنتهي بهذه اللاحقة) لأي فرع غير محدد من المعرفة</Definition>
    </Synset>
    <Synset id="awn4-04857348-n" ili="i62476">
      <Definition>صفة كون الشخص عادلاً أو منصفاً</Definition>
    </Synset>
    <Synset id="awn4-00169614-v" ili="i22559">
      <Definition>جعل الشيء أقل حدة</Definition>
    </Synset>
    <Synset id="awn4-00612411-n" ili="i38638">
      <Definition>المهنة العلمية</Definition>
      <Example>درس القانون في جامعة ييل</Example>
    </Synset>
  </Lexicon>
</LexicalResource>
"""


class AuditAwn4SensesTest(unittest.TestCase):
    def test_detects_calque_example_leakage_homograph_and_unlabelled_ai(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            p = Path(td) / "sample_awn4.xml"
            p.write_text(SAMPLE_XML, encoding="utf-8")
            report = audit_awn4(p)
        self.assertEqual(report["counts"]["lexical_entries"], 4)
        self.assertEqual(report["counts"]["synsets"], 4)
        self.assertEqual(report["counts"]["synsets_with_ili"], 4)
        self.assertFalse(report["evaluation_summary"]["xml_carries_inline_ai_markers"])
        self.assertEqual(report["evaluation_summary"]["english_morphology_calque_hits"], 1)
        self.assertEqual(report["evaluation_summary"]["translated_oewn_example_leakage_hits"], 1)
        self.assertEqual(report["evaluation_summary"]["multi_pos_unvocalized_homographs"], 1)
        by_term = {r["term"]: r for r in report["probes"]}
        self.assertIn("english_morphology_calque:awn4-06007902-n", by_term["علم"]["flags"])
        self.assertIn("translated_oewn_example_leakage:awn4-00612411-n", by_term["قانون"]["flags"])
        self.assertIn("unvocalized_multi_pos_homograph:n/v", by_term["عدل"]["flags"])


if __name__ == "__main__":
    unittest.main()
