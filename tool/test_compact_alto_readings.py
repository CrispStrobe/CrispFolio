import tempfile
import unittest
from pathlib import Path
from lxml import etree as ET
from compact_alto_readings import compact, line_text, lname, commit_retry_delay

SAMPLE='''<?xml version="1.0"?><alto xmlns="http://www.loc.gov/standards/alto/ns-v4#"><Description><sourceImageInformation><fileName>book</fileName></sourceImageInformation></Description><Tags><OtherTag ID="img" LABEL="scan.jpg" TYPE="CrispFolioImage"/></Tags><Layout><Page PHYSICAL_IMG_NR="1" WIDTH="100" HEIGHT="200"><PrintSpace><TextBlock ID="b1" TAGREFS="img"><TextLine ID="l1" HPOS="1" VPOS="3" WIDTH="8" HEIGHT="6"><String CONTENT="alpha" WC="0.8" HPOS="1"/><SP/><String CONTENT="beta" WC="0.6" HPOS="6"/><HYP CONTENT="-"/><Shape><Polygon POINTS="1,3 9,3 9,9 1,9"/></Shape></TextLine><TextLine ID="l2" BASELINE="1,5 9,5"><String CONTENT="gamma"/><String CONTENT="delta"/></TextLine></TextBlock></PrintSpace><TopMargin><TextBlock ID="m"><TextLine ID="ml"><String CONTENT="header"/></TextLine></TextBlock></TopMargin></Page><Page PHYSICAL_IMG_NR="2"><PrintSpace><TextBlock ID="b2"><TextLine ID="l3"><String CONTENT="&amp; Arabic ابن"/></TextLine></TextBlock></PrintSpace></Page></Layout></alto>'''

class CompactAltoTest(unittest.TestCase):
    def test_conflict_retry_is_bounded_and_not_immediate(self):
        delays=[commit_retry_delay(i) for i in range(10)]
        self.assertEqual(delays[:4],[15,30,60,120])
        self.assertEqual(delays[-1],180)
        self.assertEqual(delays,sorted(delays))

    def test_exact_line_text_and_pages(self):
        with tempfile.TemporaryDirectory() as td:
            source=Path(td)/'source.xml';dest=Path(td)/'reading.xml'
            source.write_text(SAMPLE)
            result=compact(source,dest)
            self.assertEqual((result['pages'],result['blocks'],result['lines']),(2,3,4))
            doc=ET.parse(dest)
            lines=[e for e in doc.iter() if lname(e)=='TextLine']
            self.assertEqual([line_text(l)[0] for l in lines],['alpha beta-','gamma delta','header','& Arabic ابن'])
            self.assertAlmostEqual(line_text(lines[0])[1],.7)
            self.assertTrue(any(lname(e)=='OtherTag' and e.get('LABEL')=='scan.jpg' for e in doc.iter()))
            self.assertTrue(any(lname(e)=='TopMargin' for e in doc.iter()))
            self.assertTrue(any(lname(e)=='Polygon' for e in doc.iter()))
            self.assertEqual(len([e for e in doc.iter() if lname(e)=='String']),4)
    def test_empty_and_unsafe_held(self):
        with tempfile.TemporaryDirectory() as td:
            source=Path(td)/'source.xml';dest=Path(td)/'reading.xml'
            for markup in ['<alto><Layout><Page/></Layout></alto>','<!DOCTYPE alto [<!ENTITY x "evil">]><alto><Layout><Page/></Layout></alto>']:
                source.write_text(markup)
                with self.assertRaises(ValueError): compact(source,dest)
