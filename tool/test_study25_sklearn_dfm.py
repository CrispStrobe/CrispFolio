import copy
import importlib.util
import unittest

from study25_sklearn_dfm import compare_corpus, lexical, normalize, reference


class UnicodeReferenceTest(unittest.TestCase):
    def test_normalization_and_eligibility(self):
        self.assertEqual(normalize("Ἄνθρωπος", "grc"), "ανθρωποσ")
        self.assertEqual(normalize("Straße", "de"), "strasse")
        self.assertEqual(normalize("ٱلْكِتَابَة", "ar"), "الكتابه")
        self.assertTrue(lexical("Ἄνθρωπος"))
        self.assertFalse(lexical("123"))
        self.assertFalse(lexical("ـ"))


@unittest.skipUnless(importlib.util.find_spec("sklearn"), "targeted reference environment")
class SklearnReferenceTest(unittest.TestCase):
    def setUp(self):
        texts = ["the cat cat", "the dog", "the dog", "bird"]
        self.corpus = {"language": "en", "sample_sha256": "fixture",
                       "eligible_documents": 4, "lexical_tokens": 8, "raw_sample_tokens": 8,
                       "documents": [{"forms": text.split(), "eligible": [True] * len(text.split())}
                                     for text in texts]}
        self.ref = reference(self.corpus)
        self.observed = {"language": "en", "sample_sha256": "fixture",
                         "documents": self.ref["none"]["ids"], "eligible_tokens": 8, "policies": []}
        for name, result in self.ref.items():
            self.observed["policies"].append({
                "policy": name, "features": result["features"], "doc_freq": result["doc_freq"],
                "documents": [{"id": name, "tokens": n} for name, n in zip(result["ids"], result["lengths"])],
                "min_docs": result["min_docs"], "max_docs": result["max_docs"],
                "matrix_exclusions": result["matrix_exclusions"],
                "matrices": {k: result[k].tolist() for k in ("raw", "per10k", "tfidf")}
            })

    def test_hand_checked_feature_and_document_counts(self):
        result = self.ref["combined"]
        self.assertEqual(result["features"], ["dog"])
        self.assertEqual(result["doc_freq"], [2])
        self.assertEqual(result["raw"].tolist(), [[0], [1], [1], [0]])
        self.assertEqual(result["per10k"].tolist(), [[0], [5000], [5000], [0]])
        self.assertTrue(compare_corpus(self.corpus, self.observed)["passed"])

    def test_malformed_observations_cannot_pass(self):
        for field in ("tfidf", "raw", "per10k"):
            altered = copy.deepcopy(self.observed)
            altered["policies"][0]["matrices"][field][0][0] += 1
            with self.assertRaises(ValueError):
                compare_corpus(self.corpus, altered)
        altered = copy.deepcopy(self.observed)
        altered["policies"][1]["documents"][0]["tokens"] = 2
        with self.assertRaises(ValueError):
            compare_corpus(self.corpus, altered)
