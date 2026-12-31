"""Run ordinary Dart browser suites as groups to avoid a dart2js process per file."""

from contextlib import ExitStack
import json
from pathlib import Path
import re
import subprocess
import tempfile


def suite(files):
    imports = ["import 'package:test/test.dart';"]
    groups = []
    separate = []
    for i, file in enumerate(files):
        text = file.read_text(encoding="utf-8")
        # Let the test runner interpret metadata, including platform restrictions.
        # Member overrides on fixture classes do not configure a test library.
        if (re.search(r"^\s*@(?!override\b)", text, re.M) or
                not re.search(r"^void main\(\) \{", text, re.M)):
            separate.append(file)
            continue
        path = json.dumps(file.as_posix()).replace("$", r"\$")
        imports.append(f"import {path} as t{i};")
        groups.append(f"  group({path}, t{i}.main);")
    return "\n".join([*imports, "void main() {", *groups, "}"]) if groups else "", separate


def main():
    for package in ("folio_core", "folio_translate"):
        files = sorted(Path("packages", package, "test").rglob("*_test.dart"))
        if not files:
            raise SystemExit(f"No tests in {package}")
        # Bound retained test state and keep each compiler input small.
        with ExitStack() as stack:
            targets = []
            for start in range(0, len(files), 8):
                source, separate = suite(files[start:start + 8])
                targets.extend(separate)
                if source:
                    out = stack.enter_context(tempfile.NamedTemporaryFile(
                        mode="w", dir=".", suffix="_test.dart", encoding="utf-8"))
                    out.write(source)
                    out.flush()
                    targets.append(Path(out.name).relative_to(Path.cwd()))
            print(f"{package}: {len(files)} files in {len(targets)} suites", flush=True)
            subprocess.run(["dart", "test", "-p", "chrome", "--reporter", "expanded", "-j", "2", *targets], check=True)


if __name__ == "__main__":
    main()
