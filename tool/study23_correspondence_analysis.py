"""Direct SciPy SVD comparison of correspondence-analysis inputs and geometry."""
import argparse
import hashlib
import json
from pathlib import Path

import numpy as np
import scipy
from scipy.linalg import svd

PROTOCOL = "study23-correspondence-svd-v1"
EIGEN_TOL = 1e-8
PERCENT_TOL = 1e-6
GEOMETRY_TOL = 1e-7
FIXTURES = {"zero", "single-row", "single-column", "independent", "pruned",
            "tied-features", "repeated-full", "repeated-split", "production-scope"}
CASE_IDS = FIXTURES | {f"generated-{i}" for i in range(48)}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def compare(case):
    table, actual = case["table"], case["result"]
    require(type(case["dims"]) is int and case["dims"] > 0, "invalid dimensions")
    require(type(case["max_columns"]) is int and case["max_columns"] > 0, "invalid cap")
    totals = {}
    for row in table.values():
        for key, n in row.items():
            require(type(n) is int and n >= 0, "invalid count")
            totals[key] = totals.get(key, 0) + n
    cols = sorted((k for k in totals if totals[k] > 0),
                  key=lambda k: (-totals[k], k))[:case["max_columns"]]
    rows = [r for r in table if any(table[r].get(c, 0) > 0 for c in cols)]
    excluded = [r for r in table if r not in rows]
    counts = np.asarray([[table[r].get(c, 0) for c in cols] for r in rows], dtype=float)
    require(actual["retained_rows"] == rows and actual["retained_columns"] == cols
            and actual["excluded_rows"] == excluded, "row/feature selection differs")
    require(actual["input_tokens"] == sum(totals.values()) and
            actual["retained_tokens"] == int(counts.sum()), "population differs")
    errors = {"eigen": 0.0, "percent": 0.0, "geometry": 0.0}
    axes = 0
    compared_geometry = False
    if len(rows) < 2 or len(cols) < 2:
        require(actual["total_inertia"] == 0 and not actual["eigenvalues"] and
                not actual["explained_inertia_pct"] and not actual["rows"] and
                not actual["columns"], "degenerate table produced coordinates")
        return errors, axes, compared_geometry

    p = counts / counts.sum()
    rm, cm = p.sum(axis=1), p.sum(axis=0)
    expected = np.outer(rm, cm)
    residual = (p - expected) / np.sqrt(expected)
    u, singular, vh = svd(residual, full_matrices=False)
    eigen = singular ** 2
    total_inertia = float(eigen.sum())
    selected = eigen[eigen > 1e-12][:min(case["dims"], len(rows)-1, len(cols)-1)]
    axes = len(selected)
    require(len(actual["eigenvalues"]) == axes and len(actual["explained_inertia_pct"]) == axes,
            "rank differs")

    def check(key, left, right, tolerance):
        x, y = np.asarray(left, dtype=float), np.asarray(right, dtype=float)
        require(x.shape == y.shape and np.all(np.isfinite(x)) and np.all(np.isfinite(y)),
                f"invalid {key} shape or non-finite value")
        error = float(np.max(np.abs(x - y), initial=0))
        errors[key] = max(errors[key], error)
        require(error <= tolerance, f"{key} mismatch ({error})")

    check("eigen", actual["total_inertia"], total_inertia, EIGEN_TOL)
    check("eigen", actual["eigenvalues"], selected, EIGEN_TOL)
    check("percent", actual["explained_inertia_pct"],
          100 * selected / total_inertia if axes else [], PERCENT_TOL)
    if not axes:
        require(not actual["rows"] and not actual["columns"], "zero rank produced coordinates")
        return errors, axes, compared_geometry

    require(set(actual["rows"]) == set(rows) and set(actual["columns"]) == set(cols),
            "coordinate labels differ")
    r = np.asarray([actual["rows"][k] for k in rows], dtype=float)
    c = np.asarray([actual["columns"][k] for k in cols], dtype=float)
    require(r.shape == (len(rows), axes) and c.shape == (len(cols), axes),
            "coordinate shape differs")
    r = r * np.sqrt(rm)[:, None]
    c = c * np.sqrt(cm)[:, None]
    # Principal coordinates satisfy singular equations and weighted orthogonality,
    # even when axis signs differ or a repeated eigenspace is rotated.
    sigma = np.sqrt(selected)
    check("geometry", r.T @ r, np.diag(selected), GEOMETRY_TOL)
    check("geometry", c.T @ c, np.diag(selected), GEOMETRY_TOL)
    check("geometry", residual @ c, r * sigma, GEOMETRY_TOL)
    check("geometry", residual.T @ r, c * sigma, GEOMETRY_TOL)
    # A complete eigenspace has an invariant truncated residual reconstruction.
    # A cutoff through a repeated singular value admits multiple valid subspaces.
    if axes == len(eigen) or abs(eigen[axes-1] - eigen[axes]) > 1e-9:
        check("geometry", (r / sigma) @ c.T, (u[:, :axes] * singular[:axes]) @ vh[:axes],
              GEOMETRY_TOL)
        compared_geometry = True
    return errors, axes, compared_geometry


def validate(data):
    require(data["protocol"] == PROTOCOL, "protocol differs")
    cases = data["cases"]
    require(len(cases) == len(CASE_IDS) and {c["id"] for c in cases} == CASE_IDS,
            "incomplete/duplicate comparison panel")
    fixture = next(c for c in cases if c["id"] == "production-scope")
    require(fixture["table"] == {"1": {"a": 2, "b": 1}, "2": {"b": 2, "a": 1},
                                 "3": {"rare": 1}}, "scoped production fixture differs")
    maxima = {"eigen": 0.0, "percent": 0.0, "geometry": 0.0}
    axis_count = reconstruction_count = 0
    for case in cases:
        try:
            errors, axes, reconstructed = compare(case)
        except (ValueError, KeyError, TypeError) as exc:
            raise ValueError(f"{case['id']}: {exc}") from exc
        for key in maxima:
            maxima[key] = max(maxima[key], errors[key])
        axis_count += axes
        reconstruction_count += int(reconstructed)
    return {
        "protocol": PROTOCOL, "scipy_version": scipy.__version__,
        "numpy_version": np.__version__, "cases_compared": len(cases),
        "production_cases": 1, "axes_compared": axis_count,
        "reconstruction_cases": reconstruction_count,
        "max_absolute_errors": maxima,
        "tolerances": {"eigen": EIGEN_TOL, "percent": PERCENT_TOL, "geometry": GEOMETRY_TOL},
        "passed": True,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("observations", type=Path)
    parser.add_argument("receipt", type=Path)
    args = parser.parse_args()
    raw = args.observations.read_bytes()
    receipt = validate(json.loads(raw))
    receipt["observations_sha256"] = hashlib.sha256(raw).hexdigest()
    args.receipt.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(receipt))


if __name__ == "__main__":
    main()
