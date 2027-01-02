import copy
import unittest

from study23_correspondence_analysis import compare, validate


class CorrespondenceTest(unittest.TestCase):
    def setUp(self):
        self.case = {
            "id": "pruned", "dims": 2, "max_columns": 2,
            "table": {"a": {"alpha": 10, "beta": 5}, "b": {"alpha": 5, "beta": 10},
                      "excluded": {"rare": 1}},
            "result": {
                "retained_rows": ["a", "b"], "retained_columns": ["alpha", "beta"],
                "excluded_rows": ["excluded"], "input_tokens": 31, "retained_tokens": 30,
                "total_inertia": 1/9, "eigenvalues": [1/9], "explained_inertia_pct": [100],
                "rows": {"a": [1/3], "b": [-1/3]},
                "columns": {"alpha": [1/3], "beta": [-1/3]},
            },
        }

    def test_exact_profile_and_sign_invariance(self):
        _, axes, reconstructed = compare(self.case)
        self.assertEqual(axes, 1)
        self.assertTrue(reconstructed)
        for key in ("rows", "columns"):
            for coords in self.case["result"][key].values():
                coords[0] *= -1
        compare(self.case)

    def test_rejects_misleading_geometry_and_population(self):
        for field, value in (("retained_rows", ["a", "b", "excluded"]),
                             ("retained_tokens", 31),
                             ("explained_inertia_pct", [10000]),
                             ("rows", {"a": [0.0], "b": [0.0]}),
                             ("columns", {"alpha": [-1/3], "beta": [1/3]})):
            case = copy.deepcopy(self.case)
            case["result"][field] = value
            with self.assertRaises(ValueError):
                compare(case)

    def test_missing_panel_rejected(self):
        with self.assertRaises(ValueError):
            validate({"protocol": "study23-correspondence-svd-v1", "cases": [self.case]})


if __name__ == "__main__":
    unittest.main()
