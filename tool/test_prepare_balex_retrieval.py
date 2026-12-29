import unittest
import xml.etree.ElementTree as ET

from prepare_balex_retrieval import GRANT, convert, reading, segments


def doc(content, grant=GRANT):
    return ET.fromstring(f'''<TEI xmlns="http://www.tei-c.org/ns/1.0">
    <teiHeader><fileDesc><publicationStmt><availability><licence target="{grant}"/>
    </availability></publicationStmt></fileDesc></teiHeader>
    <text><body><div type="edition">{content}</div></body></text></TEI>''')


class BalexRetrieval(unittest.TestCase):
    def test_selected_reading_excludes_apparatus_and_notes(self):
        node = ET.fromstring('''<seg xmlns="http://www.tei-c.org/ns/1.0">one
        <app><lem>two</lem><rdg>wrong</rdg></app> <supplied>three</supplied>
        <note>not text</note> <surplus>extra</surplus> four</seg>''')
        self.assertEqual(" ".join(reading(node).split()), "one two three four")
        for raw in ('<seg><gap/></seg>', '<seg><app><rdg>wrong</rdg></app></seg>'):
            with self.assertRaises(ValueError):
                reading(ET.fromstring(raw))

    def test_grant_and_duplicate_coordinates(self):
        for root in (
            doc('<p n="1"><seg n="1">a</seg></p>', "unknown"),
            doc('<p n="1"><seg n="1">a</seg><seg n="1">b</seg></p>'),
        ):
            with self.assertRaises(ValueError):
                segments(root)

    def test_hold_whole_mismatched_paragraph_and_exact_repeated_text(self):
        a = segments(doc('''<p n="1"><seg n="1">a</seg><seg n="2">b</seg></p>
        <p n="2"><seg n="1">repeat</seg><seg n="2">good dev</seg></p>
        <p n="40"><seg n="1">repeat</seg><seg n="2">good test</seg></p>'''))
        b = segments(doc('''<p n="1"><seg n="1">x</seg></p>
        <p n="2"><seg n="1">y</seg><seg n="2">dev target</seg></p>
        <p n="40"><seg n="1">z</seg><seg n="2">test target</seg></p>'''))
        result = convert(a, b)
        self.assertEqual(result["heldParagraphs"], [1])
        self.assertEqual(len(result["held"]), 4)
        self.assertEqual([x["ref"] for x in result["development"]], ["2.2"])
        self.assertEqual([x["ref"] for x in result["test"]], ["40.2"])
        self.assertEqual(result["test"][0]["sure"], [])
        self.assertEqual(result["test"][0]["possible"], [])


if __name__ == "__main__":
    unittest.main()
