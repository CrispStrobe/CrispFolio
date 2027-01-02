"""Small no-network checks; scientific scoring tests require existing NumPy/SciPy."""
import importlib.util
import json
from pathlib import Path
import tempfile
import unittest

from prepare_parallel_robustness import damage, pack, scenarios, windows, permute

HAS_SCIENCE = all(importlib.util.find_spec(m) is not None for m in ("numpy","scipy"))


class PreparationTest(unittest.TestCase):
    def test_exact_transformations(self):
        self.assertEqual(damage("αβγ δέλتا العربية quartus quintus sextus septimus"),
                         "αβγ δέλتا العربي quartus sextus septimus")
        a=[(str(i),f"left passage {i} is here today") for i in range(8)]
        b=[(str(i),f"right passage {i} is here today") for i in range(8)]
        cases=scenarios(a,b)
        self.assertEqual(len(cases),10)
        self.assertNotEqual(permute(b),b)
        self.assertEqual(set(permute(b)),set(b))
        self.assertEqual(len(cases["target-omissions"][1]),6)
        self.assertFalse({r for r,_ in cases["disjoint"][0]}&
                         {r for r,_ in cases["disjoint"][1]})

    def test_compact_windows_include_endpoints_without_labels(self):
        rows=[dict(ref=f"SECRETREF{i}", source=" ".join(f"a{i}-{j}" for j in range(100)),
                   target=" ".join(f"b{i}-{j}" for j in range(100))) for i in range(6)]
        panel=dict(id="demo",pair="x-y",labelKind="test",availablePairs=6,inputs=[],rows=rows)
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            pack([panel],root,"development",3)
            raw=(root/"encoding.json").read_text()
            self.assertNotIn("SECRETREF",raw)
            m=json.loads((root/"manifest.json").read_text())
            self.assertEqual(m["maxWindowsPerUnit"],3)
            first=m["panels"][0]["cases"]["intact"][0][0]
            text=[r["source"] for r in json.loads(raw)["pairs"]["windows"]["rows"]]
            all_windows=windows(rows[0]["source"])
            self.assertEqual([text[i] for i in first["windows"]],
                             [all_windows[0],all_windows[2],all_windows[4]])


@unittest.skipUnless(HAS_SCIENCE,"NumPy and SciPy are optional local benchmark dependencies")
class RobustnessTest(unittest.TestCase):
    def test_repair_keeps_unrelated_edges_and_abstains_without_overlap(self):
        from benchmark_parallel_robustness import extend
        policy=dict(mode="repair",floor=.72,windowMargin=.002,centerMargin=.04,
                    anchors=2,overlap=.25)
        base={(0,1),(1,0),(2,2)}
        features=([],[((0,0),.9,.02,.1),((1,1),.9,.02,.1)])
        self.assertEqual(extend(base,features,policy,4),{(0,0),(1,1),(2,2)})
        self.assertEqual(extend(base,([],features[1][:1]),policy,4),base)
        weak=([],[((0,0),.9,.02,.02),((1,1),.9,.02,.03)])
        self.assertEqual(extend(base,weak,policy,4),base)

    def test_pair_repair_requires_two_margins_and_minimum_support(self):
        from benchmark_parallel_refinement import apply_repair
        policy = dict(mode="pairRepair", pair=["trimmed", "centered"],
                      floor=.8, firstMargin=.01, secondMargin=.04,
                      anchors=2, overlap=.25)
        base = {(0, 1), (1, 0), (2, 2)}
        good = [((0, 0), .9, .02, .05), ((1, 1), .9, .03, .06)]
        key = ("trimmed", "centered")
        self.assertEqual(apply_repair(base, None, {key: good}, policy, 4),
                         {(0, 0), (1, 1), (2, 2)})
        self.assertEqual(apply_repair(base, None, {key: good[:1]}, policy, 4), base)
        weak = [good[0], ((1, 1), .9, .03, .04)]
        self.assertEqual(apply_repair(base, None, {key: weak}, policy, 4), base)

    def test_views_are_order_independent_and_do_not_read_refs(self):
        import numpy as np
        from benchmark_parallel_robustness import views
        from benchmark_tatoeba_retrieval import mutual
        rng=np.random.default_rng(42)
        v=rng.normal(size=(8,8));v/=np.linalg.norm(v,axis=1,keepdims=True)
        a=[dict(windows=[i],ref="wrong") for i in range(4)]
        b=[dict(windows=[i],ref="irrelevant") for i in range(4,8)]
        _,m=views(a,b,v)
        _,n=views(a,list(reversed(b)),v)
        for k in m:
            np.testing.assert_allclose(m[k],n[k][:,::-1],atol=1e-12)
            self.assertEqual(mutual(m[k]),{(i,3-j) for i,j in mutual(n[k])})

    def test_reused_prefix_must_match_text_model_and_norm(self):
        from reuse_parallel_vectors import identity,prefix
        from benchmark_tatoeba_retrieval import MODEL,json_bytes
        with tempfile.TemporaryDirectory() as tmp:
            p=Path(tmp);raw=json_bytes({"pairs":{"windows":{"rows":[{"source":"a","target":"b"}]}}})
            (p/"enc").write_bytes(raw)
            row={"index":0,"truncated":False,"vector":[1.]+[0.]*383}
            (p/"cache").write_bytes(json_bytes(identity(raw,MODEL))+b"\n"+json_bytes(row)+b"\n"+b'{"index"')
            self.assertEqual(set(prefix(p/"enc",p/"cache",MODEL)[0]),{"a"})
            with self.assertRaises(ValueError):prefix(p/"enc",p/"cache",MODEL,True)
            row["vector"][0]=.5
            (p/"cache").write_bytes(json_bytes(identity(raw,MODEL))+b"\n"+json_bytes(row)+b"\n")
            with self.assertRaises(ValueError):prefix(p/"enc",p/"cache",MODEL)


if __name__=="__main__":
    unittest.main()
