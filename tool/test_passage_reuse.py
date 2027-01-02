import unittest
import numpy as np
from passage_reuse import tokens, PassageIndex, competing_sources
from semantic_span_fill import span_fill


class ReuseTest(unittest.TestCase):
    def test_normalization(self):
        self.assertEqual(tokens("Júvenis, CÆLUM"),tokens("iuuenis caelum"))

    def test_parallel_sources_remain_distinct(self):
        idx = PassageIndex(["A","A","B"],["cor meum","cor meum","cor meum"],np.ones((3,1)))
        self.assertEqual([r["source"] for r in idx.rank("cor meum",np.ones(1))],["A","B"])
        self.assertEqual(idx.rank("...",np.ones(1)),[])

    def test_common_source_without_residual(self):
        a = PassageIndex(["commentary"], ["cor meum"], np.ones((1,1)))
        b = PassageIndex(["psalm"], ["cor meum"], np.ones((1,1)))
        result = competing_sources("cor meum", np.ones(1), a, b, None)
        self.assertEqual(result["paths"][0]["sharedSources"], ["psalm"])
        self.assertIsNone(result["paths"][0]["residualHits"])

    def test_order_and_evidence(self):
        idx = PassageIndex(["A","B"],["alpha beta","beta alpha"],np.ones((2,1)))
        hit = idx.rank("beta alpha",np.ones(1))[0]
        self.assertEqual(hit["source"],"B")
        self.assertEqual(hit["bigrams"],1)

    def test_strict_interior_both_directions(self):
        eye = np.eye(8)
        x = [eye[:4],eye[4:]]
        y = list(np.split(eye,8))
        other = y.copy()
        other[2] = other[1]
        anchors, additions = span_fill((x,y),(x,other))
        self.assertEqual(additions,{(0,1),(0,2)})
        self.assertFalse(anchors & additions)
        self.assertEqual(span_fill((y,x),(other,x))[1],{(1,0),(2,0)})

    def test_singleton_and_ties(self):
        side = [np.ones((1,2))]*6
        self.assertEqual(span_fill(([np.ones((6,2))],side),([np.ones((6,2))],side))[1],set())
