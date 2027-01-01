from pathlib import Path
import tempfile
import unittest
import xml.etree.ElementTree as ET

from htr_layout_band import prune_layout


class LayoutBandTest(unittest.TestCase):
    def test_removes_only_lines_wholly_inside_the_reviewed_band(self):
        from PIL import Image

        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            image = root / 'scan.png'
            Image.new('RGB', (100, 40)).save(image)
            source, filtered = root / 'input.xml', root / 'filtered.xml'
            source.write_text('''
                <PcGts xmlns="http://schema.primaresearch.org/PAGE/gts/pagecontent/2019-07-15">
                  <Page imageWidth="100" imageHeight="40" imageFilename="scan.png">
                    <TextRegion id="region">
                      <TextLine id="marginal"><Coords points="85,1 94,1 94,8 85,8"/></TextLine>
                      <TextLine id="scale"><Coords points="92,10 97,10 97,18 92,18"/></TextLine>
                      <TextLine id="body">
                        <Coords points="12,20 80,20 80,28 12,28"/>
                        <Baseline points="12,27 80,27"/>
                      </TextLine>
                    </TextRegion>
                  </Page>
                </PcGts>
            ''')
            receipt = prune_layout(source, image, filtered, 'right', 0.1)
            self.assertEqual(receipt['retained_lines'], 2)
            self.assertEqual([line['line_id'] for line in receipt['excluded_lines']], ['scale'])
            self.assertEqual(len(ET.parse(source).findall('.//{*}TextLine')), 3)
            kept = ET.parse(filtered).findall('.//{*}TextLine')
            self.assertEqual([line.get('id') for line in kept], ['marginal', 'body'])
            self.assertEqual(kept[1].find('./{*}Baseline').get('points'), '12,27 80,27')


if __name__ == '__main__':
    unittest.main()
