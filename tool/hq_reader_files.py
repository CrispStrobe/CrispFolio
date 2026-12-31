"""Read the generated HQ catalogue in Dart part order for release checks."""
from pathlib import Path


def generated_rows(name):
    directory = Path(__file__).resolve().parents[1] / "packages/folio_import/lib/src/works"
    stem = name.replace("-", "_")
    single = directory / f"{stem}.g.dart"
    parts = list(directory.glob(f"{stem}_[0-9]*.g.dart"))
    files = [directory / f"{stem}_{i}.g.dart" for i in range(1, len(parts) + 1)]
    if not files or single.exists():
        if files:
            raise ValueError(f"{name} has both split and unsplit catalogues")
        files = [single]
    header = "// Made by tool/generate_works.py. Do not change by hand.\n\nconst rows = r'''\n"
    footer = "\n''';\n"
    rows = []
    for path in files:
        text = path.read_text(encoding="utf-8")
        if not text.startswith(header) or not text.endswith(footer):
            raise ValueError(f"Unexpected catalogue format in {path.name}")
        rows.extend(text[len(header):-len(footer)].splitlines())
    return rows
