"""Select release compiles for a PR's merge diff. Main always builds both."""

import re
import subprocess
from pathlib import Path


def web_builds(files, changes):
    # Check newly introduced switches and changed lines that already use
    # them. Dependencies and bootstrap edits affect both variants.
    shared = any(
        name.startswith((".github/", "app/web/", "app/assets/"))
        or name in {"tool/build_web.sh", "tool/web_startup.py", "tool/ci_web.py"}
        or Path(name).name in {"pubspec.yaml", "pubspec.lock", "pubspec_overrides.yaml"}
        for name in files
    )
    if shared or re.search(rb"\b(FOLIO_STORE_BUILD|storeBuild|forStore)\b", changes):
        return "both"
    # Unknown paths get full coverage. Only skip compilation for known
    # non-shipping inputs. Tests, analysis and licence checks still run.
    source = False
    for name in files:
        if name.startswith(("docs/", "server/", "app/test/")) or name.endswith(".md"):
            continue
        if re.match(r"packages/[^/]+/test/", name):
            continue
        if name.startswith("app/lib/") or re.match(r"packages/[^/]+/lib/", name):
            source = True
        else:
            return "both"
    return "standard" if source else "none"


def select():
    diff = ["git", "diff", "--no-renames", "--no-ext-diff", "--no-textconv"]
    try:
        raw = subprocess.check_output([*diff, "--name-only", "-z", "HEAD^1", "HEAD"])
        files = [p.decode() for p in raw.split(b"\0") if p]
        if not files:
            return "both"
        changes = subprocess.check_output([*diff, "-U0", "HEAD^1", "HEAD", "--", "*.dart"])
        return web_builds(files, changes)
    except (subprocess.CalledProcessError, UnicodeError):
        return "both"


if __name__ == "__main__":
    print(f"builds={select()}")
