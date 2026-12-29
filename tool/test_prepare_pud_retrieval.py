"""Small synthetic fixtures; no licensed PUD text is stored in this repo."""
import unittest
from prepare_pud_retrieval import parse_pud, prepare, prepare_validation

def block(ref, text):
    return f"# newdoc id = {ref[:-3]}\n# sent_id = {ref}\n# text = {text}\n1\tX\t_\t_\t_\t_\t0\troot\t_\t_\n\n"

class PreparePudTest(unittest.TestCase):
    def test_strict_id_and_one_text(self):
        a = block("n01001001", "  alpha   beta  ")
        self.assertEqual(parse_pud(a), {"n01001001": "alpha beta"})
        for bad in (a + a, a.replace("n01001001", "foo"), a.replace("# text = ", "# x = "),
                    a.replace("1\tX", "# 1\tX"), a.replace("# text =", "# sent_id ="), a.replace("newdoc id = n01001", "newdoc id = n01002")):
            with self.assertRaises(ValueError):
                parse_pud(bad)

    def test_sample_documents_are_disjoint_and_deterministic(self):
        refs = [f"{g}01{i:03}{j:03}" for g in "nw" for i in range(1, 21) for j in (1, 2)]
        tables = {l: {r: f"{l} reference {r}" for r in refs} for l in ("ar", "de", "en")}
        output = prepare(tables, per_genre_dev=3, per_genre_test=6)
        self.assertEqual(output, prepare({l: dict(reversed(list(t.items()))) for l,t in tables.items()},
                                         per_genre_dev=3, per_genre_test=6))
        d, t = output["development"], output["test"]
        self.assertEqual((len(d), len(t)), (6, 12))
        self.assertEqual(len({r["ref"][:-3] for r in d + t}), 18)
        # A duplicate in the source spanning actual selected partitions must
        # remove every occurrence, rather than replacing one translation.
        a, b = d[0]["ref"], t[0]["ref"]
        tables["ar"][b] = tables["ar"][a]
        output = prepare(tables, per_genre_dev=3, per_genre_test=6)
        self.assertEqual(set(output["heldCrossSplitDuplicates"]), {a, b})
        self.assertFalse({a, b} & {r["ref"] for r in output["development"] + output["test"]})
        tables["ar"].pop(a)
        with self.assertRaises(ValueError):
            prepare(tables)

    def test_validation_excludes_all_sampled_documents_and_text_repeats(self):
        refs = [f"{g}01{i:03}{j:03}" for g in "nw" for i in range(1, 25) for j in (1, 2)]
        tables = {l: {r: f"{l} reference {r}" for r in refs} for l in ("ar", "de", "en")}
        pilot = prepare(tables, per_genre_dev=3, per_genre_test=6)
        validated = prepare_validation(tables, 3, 6, 4)
        self.assertEqual(pilot["development"], validated["development"])
        self.assertEqual(validated["pilotTestRefs"], [r["ref"] for r in pilot["test"]])
        self.assertEqual(len(validated["test"]), 8)
        prior = pilot["development"] + pilot["test"]
        self.assertFalse({r["ref"][:-3] for r in prior} & {r["ref"][:-3] for r in validated["test"]})
        # Replace both rows in a validation document with a pilot sentence.
        vdoc = validated["test"][0]["ref"][:-3]
        for ref in tables["de"]:
            if ref.startswith(vdoc):
                tables["de"][ref] = pilot["test"][0]["texts"]["de"]
        validated = prepare_validation(tables, 3, 6, 4)
        self.assertFalse(any(r["ref"].startswith(vdoc) for r in validated["test"]))
        self.assertEqual(validated, prepare_validation(
            {l: dict(reversed(list(t.items()))) for l, t in tables.items()}, 3, 6, 4))
        with self.assertRaises(ValueError):
            prepare_validation(tables, 3, 6, 100)

if __name__ == "__main__":
    unittest.main()
