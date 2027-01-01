import unittest
from tool.publish_speculative_wave3b import clean_wikisource_html


class SpeculativeWave3BTest(unittest.TestCase):
    def test_clean_wikisource_html_strips_headers_pagenums_and_edit_links(self) -> None:
        raw = """
        <div class="ws-header"><div>Navigation Header</div></div>
        <div class="mw-parser-output">
          <p><span class="pagenum">12</span>1. La Monade, dont nous parlons ici<sup class="reference">[1]</sup>, n&#8217;est autre chose qu&#8217;une substance simple.</p>
          <h2>Notes<span class="mw-editsection">[edit]</span></h2>
          <div class="references"><p>Footnote body</p></div>
          <ol class="references"><li id="cite_note-1">↑ Backref note</li></ol>
        </div>
        """
        cleaned = clean_wikisource_html(raw)
        self.assertIn("1. La Monade, dont nous parlons ici, n’est autre chose qu’une substance simple.", cleaned)
        self.assertNotIn("Navigation Header", cleaned)
        self.assertNotIn("Footnote body", cleaned)
        self.assertNotIn("Backref note", cleaned)
        self.assertNotIn("[edit]", cleaned)
        self.assertFalse(cleaned.endswith("Notes"))


if __name__ == "__main__":
    unittest.main()
