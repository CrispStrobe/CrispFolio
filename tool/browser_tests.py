"""Runs a package's tests in Chrome as one program.

`dart test -p chrome` compiles every test file on its own, which takes most of the time. This writes
one file that calls them all, compiles that, and removes it again:

    python3 tool/browser_tests.py packages/folio_core packages/folio_translate
"""

import re
import subprocess
import sys
from pathlib import Path

TOGETHER = "all_in_browser_test.dart"


def for_browsers(source):
    """Whether a test file may run in a browser: it does not name another platform."""
    platform = re.search(r"^@TestOn\(\s*(['\"])(.*?)\1", source, re.M)
    if platform is None:
        return True
    if platform[2] == "vm":
        return False
    raise ValueError(f"Say in tool/browser_tests.py what @TestOn('{platform[2]}') means here")


def together(names):
    """One test file that runs all [names], each in a group with its name."""
    names = sorted(names)
    lines = ["import 'package:test/test.dart';", ""]
    lines += [f"import '{name}' as t{i};" for i, name in enumerate(names)]
    lines += ["", "void main() {"]
    lines += [f"  group('{name}:', t{i}.main);" for i, name in enumerate(names)]
    return "\n".join([*lines, "}", ""])


def run(package):
    tests = Path(package) / "test"
    names = [
        f.relative_to(tests).as_posix()
        for f in tests.rglob("*_test.dart")
        if f.name != TOGETHER and for_browsers(f.read_text(encoding="utf-8"))
    ]
    if not names:
        raise SystemExit(f"No tests for browsers in {package}")
    entry = tests / TOGETHER
    entry.write_text(together(names), encoding="utf-8")
    try:
        print(f"{package}: {len(names)} test files", flush=True)
        return subprocess.call(["dart", "test", "-p", "chrome", f"test/{TOGETHER}"], cwd=package)
    finally:
        entry.unlink(missing_ok=True)


if __name__ == "__main__":
    # All packages, to show everything that is wrong.
    sys.exit(max([run(package) for package in sys.argv[1:]], default=2))
