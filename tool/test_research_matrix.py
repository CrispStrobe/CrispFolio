import csv
import io
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

from research_matrix import write_matrix


HEADER = "pack,unit,ref,layer,value,count,per_10k,tokens,observed,missing,coverage\n"
ROWS = (
    '0001,passage,"01,α",lemma,λόγος,1,2500,5,4,1,0.8\n'
    '0001,passage,"01,α",lemma,NA,3,7500,5,4,1,0.8\n'
    '0001,passage,02,lemma,λόγος,2,10000,2,2,0,1\n'
    '0002,passage,02,lemma,,0,,3,0,3,0\n'
)
SCRIPT = Path(__file__).with_name("research_matrix.py")


def pivot(text, rates=False):
    dest = io.StringIO(newline="")
    write_matrix(io.StringIO(text), dest, per_10k=rates)
    return list(csv.DictReader(io.StringIO(dest.getvalue())))


class ResearchMatrixTest(unittest.TestCase):
    def test_counts_rates_and_missingness(self):
        x, y, z = pivot(HEADER + ROWS)
        self.assertEqual((x["pack"], x["ref"], x["lemma=NA"]), ("0001", "01,α", "3"))
        self.assertEqual((y["lemma=λόγος"], y["lemma=NA"]), ("2", "0"))
        self.assertEqual((z["lemma=λόγος"], z["lemma=NA"]), ("NA", "NA"))
        rates = pivot(HEADER + ROWS, rates=True)
        self.assertEqual(float(rates[0]["lemma=λόγος"]), 2500)
        self.assertEqual(rates[2]["lemma=λόγος"], "NA")

    def test_all_unobserved(self):
        row, = pivot(HEADER + ROWS.splitlines()[-1])
        self.assertEqual(row["missing"], "3")
        self.assertEqual(len(row), 7)

    def test_rejects_bad_inputs_before_writing(self):
        first = ROWS.splitlines()[0]
        for text in [
            HEADER,
            HEADER.rstrip() + ",reference_pack\n" + first + ",reference\n",
            HEADER + ROWS + first,
            HEADER + first,
            HEADER + ROWS.replace("lemma", "pos", 1),
            HEADER + ROWS.replace("passage", "part", 1),
            HEADER + ROWS.replace("5,4,1", "6,4,2", 1),
            HEADER + ROWS.replace(",,0,,", ",x,0,,"),
        ]:
            dest = io.StringIO()
            with self.subTest(text=text), self.assertRaises(ValueError):
                write_matrix(io.StringIO(text), dest)
            self.assertEqual(dest.getvalue(), "")

    def test_pipe(self):
        done = subprocess.run(
            [sys.executable, str(SCRIPT), "--per-10k"],
            input="\ufeff" + HEADER + ROWS, encoding="utf-8", capture_output=True, check=True,
        )
        self.assertEqual(list(csv.DictReader(io.StringIO(done.stdout))), pivot(HEADER + ROWS, True))

    @unittest.skipUnless(shutil.which("Rscript"), "Rscript is not installed")
    def test_r_parity(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "features.csv"
            path.write_text(HEADER + ROWS, encoding="utf-8")
            done = subprocess.run(
                ["Rscript", str(SCRIPT.with_suffix(".R")), str(path)],
                encoding="utf-8", capture_output=True, check=True,
            )
            self.assertEqual(list(csv.DictReader(io.StringIO(done.stdout))), pivot(HEADER + ROWS))
