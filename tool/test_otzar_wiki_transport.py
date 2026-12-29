import subprocess,unittest
from unittest.mock import patch
import otzar_wikisource as wiki

class TransportTest(unittest.TestCase):
    def err(self,code,stderr):
        return subprocess.CalledProcessError(code,["curl"],stderr=stderr.encode())
    def test_transient_and_permanent(self):
        for status in (429,500,502,503,504):
            self.assertTrue(wiki._transient_wiki_error(self.err(22,f"curl: (22) The requested URL returned error: {status}")))
        for status in (400,401,403,404,410):
            self.assertFalse(wiki._transient_wiki_error(self.err(22,f"curl: (22) The requested URL returned error: {status}")))
        self.assertTrue(wiki._transient_wiki_error(self.err(28,"timeout")))
    def test_retry_uses_global_cooldown(self):
        with patch.object(wiki,"_wiki_request",side_effect=[self.err(22,"HTTP 429"),{"error":{"code":"maxlag"}},{"parse":{"revid":42}}]) as read,patch.object(wiki,"_wiki_cooldown") as delay:
            self.assertEqual(wiki.api({"oldid":42})["parse"]["revid"],42)
            self.assertEqual(read.call_count,3);self.assertEqual([x.args[0] for x in delay.call_args_list],[4,8])
        with patch.object(wiki,"_wiki_request",side_effect=self.err(22,"HTTP 403")) as read,patch.object(wiki,"_wiki_cooldown") as delay:
            with self.assertRaises(RuntimeError):wiki.api({"oldid":42})
            self.assertEqual(read.call_count,1);delay.assert_not_called()
if __name__=="__main__":unittest.main()
