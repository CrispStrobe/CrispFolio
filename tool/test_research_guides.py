"""Offline checks picked up by CI's existing tool unit-test discovery."""
import json
from pathlib import Path
import re
import shutil
import subprocess
import unittest
from urllib.parse import unquote, urlsplit

ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs"
GUIDES = [ROOT / "README.md", *(DOCS / f"{name}.md" for name in (
    "README", "RESEARCH_COOKBOOK", "RESEARCH_INTERFACES", "TRY_IT", "TESTING",
    "TEACHING", "METHODOLOGY", "MODELS", "CASE_STUDIES", "MCP_EXAMPLES",
    "GETTING_STARTED", "WEB_OCR",
))]


def read(path):
    return path.read_text(encoding="utf-8")


def headings(path):
    for title in re.findall(r"^#+ (.+)$", read(path), re.M):
        yield re.sub(r"[^\w -]", "", title.lower()).replace(" ", "-")


class ResearchGuides(unittest.TestCase):
    def test_links(self):
        for guide in GUIDES:
            for href in re.findall(r"\]\(([^)\s]+)\)", read(guide)):
                url = urlsplit(href)
                if url.scheme or url.netloc:
                    continue
                target = guide.parent / unquote(url.path) if url.path else guide
                with self.subTest(guide=guide.name, link=href):
                    self.assertTrue(target.exists(), str(target))
                    if url.fragment and target.suffix == ".md":
                        self.assertIn(unquote(url.fragment), set(headings(target)))

    def test_registry(self):
        index = read(DOCS / "COMMAND_INDEX.md")
        rows = re.findall(r"^\| `folio ([\w-]+)` \| `(\w+)` \| (.*) \|$", index, re.M)
        self.assertIn(f"contains {len(rows)} shared commands", index)
        tools = {name: params for _, name, params in rows}
        cli = {cmd for cmd, _, _ in rows}
        cli.update(re.findall(r"(?:case |\|\| )'([\w-]+)'(?=:| \|\|)", read(ROOT / "packages/folio_tools/lib/src/cli.dart")))
        for guide in GUIDES:
            for command in re.findall(r"(?:^|`|\| )folio ([a-z][\w-]*)", read(guide), re.M):
                with self.subTest(guide=guide.name, command=command):
                    self.assertIn(command, cli)
        calls = re.findall(r"`(\w+)` `(\{.*?\})`", read(DOCS / "RESEARCH_INTERFACES.md"))
        self.assertGreaterEqual(len(calls), 7)
        for tool, data in calls:
            with self.subTest(tool=tool):
                params = tools[tool]
                keys = set(json.loads(data))
                self.assertFalse(keys - set(re.findall(r"`(\w+)", params)))
                self.assertTrue(set(re.findall(r"`(\w+)\*", params)) <= keys)

    def test_index_matches_source(self):
        if not (ROOT / ".dart_tool/package_config.json").exists() or not shutil.which("dart"):
            self.skipTest("Run dart pub get first for live registry verification")
        subprocess.run(["dart", "tool/document_commands.dart", "--check"], cwd=ROOT, check=True)

    def test_models(self):
        src = ROOT / "packages/folio_tools/lib/src"
        catalogues = "\n".join(read(src / name) for name in ("marks.dart", "models.dart", "link_models.dart"))
        browser = read(ROOT / "app/lib/data/model_catalogue.dart")
        for guide in GUIDES:
            for model in re.findall(r"(?:`|--model=|folio get )((?:marks-|nlp-|meaning-|links-)[\w-]+)", read(guide)):
                with self.subTest(guide=guide.name, model=model):
                    self.assertIn(f"'{model}'", browser if model.startswith("nlp-") else catalogues)

    def test_latin_controls(self):
        for pack, lemma, literal in (("target", 2, 1), ("reference", 1, 1)):
            rows = [line.split("\t") for line in read(DOCS / f"research/{pack}.conllu").splitlines()
                    if line and line[0].isdigit()]
            self.assertEqual(sum(row[2] == "puer" for row in rows), lemma)
            self.assertEqual(sum(row[1] == "puer" for row in rows), literal)

    def test_exercise_references(self):
        guide = read(DOCS / "TRY_IT.md")
        for line in read(DOCS / "research/arabic-reading.txt").splitlines():
            if line:
                self.assertIn(line, guide)
        for query, passages, hits in (("lemma:λόγος", 318, 330), ("text=λόγος", 64, 67)):
            self.assertIn(f"| `{query}` | {passages} | {hits} |", guide)
        self.assertIn("**3 → 4** and **4 → 2**", guide)


if __name__ == "__main__":
    unittest.main()
