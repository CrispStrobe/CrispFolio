import unittest
import numpy as np
from semantic_work_retrieval import anchors, scores
from benchmark_work_retrieval import scenarios, evaluate, prepare


class RetrievalTest(unittest.TestCase):
    def test_symmetric_scores(self):
        x=np.array([[.8,.9,.7],[.71,.78,.85]])
        for key,v in scores(x).items():
            self.assertAlmostEqual(v,scores(x.T)[key])
        self.assertAlmostEqual(scores(x)["balancedTop1"],(.9+.85)/4+(.8+.9+.85)/6)

    def test_strict_reciprocal_and_null(self):
        for method in ("direct","csls"):
            self.assertEqual(anchors(np.full((3,3),.9),method),())
            self.assertEqual(anchors(np.array([[.9,.8]]),method),())
            self.assertEqual({(i,j) for i,j,_,_ in anchors(np.eye(3),method)},
                             {(i,i) for i in range(3)})

    def test_omissions_and_disjoint(self):
        rows=list(scenarios(4))
        self.assertEqual(len(rows),15)
        self.assertEqual(sum(not set(a)&set(b) for _,a,b in rows),6)
        identity={}
        for i in range(4):
            for j in range(4):
                raw=np.full((2,2),.9 if i==j else .7)
                identity[f"dev/{i}/{j}"]=(i==j,None,raw,None,None)
        cases=prepare(identity)
        s,_=evaluate(dict(score="balancedTop1",method="direct",rawFloor=.8,margin=0),cases)
        self.assertEqual(s["intactCorrect"],4)
        self.assertEqual(s["correct"],s["gold"])
        self.assertEqual(s["false"],0)

    def test_invalid_scores(self):
        with self.assertRaises(ValueError):scores(np.array([[float("nan")]]))


if __name__=="__main__":unittest.main()
