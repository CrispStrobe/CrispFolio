"""Corpus licence allowlist; never infer clearance merely from a title's age."""
import json

A = frozenset({
    "CC0-1.0", "LicenseRef-Public-Domain", "public_domain", "Public domain (worldwide)",
    "CC-BY-2.0", "CC-BY-2.0-FR", "CC-BY-2.5", "CC-BY-3.0", "CC-BY-4.0",
    "Unlicense", "MIT", "BSD-2-Clause", "BSD-3-Clause", "Apache-2.0", "MPL-2.0",
    "LicenseRef-Etalab-2.0", "LicenseRef-OGL-UK-3.0", "LicenseRef-WORDS",
})
B = frozenset({
    "CC-BY-SA-2.0", "CC-BY-SA-2.5", "CC-BY-SA-3.0", "CC-BY-SA-3.0-US", "CC-BY-SA-4.0",
    "CC-BY-NC-2.0", "CC-BY-NC-2.5", "CC-BY-NC-3.0", "CC-BY-NC-4.0",
    "LicenseRef-CC-BY-NC-SA-3.0-US", "LicenseRef-CC-BY-NC-SA-2.5-IT", "LicenseRef-CC-BY-NC-SA-3.0-IT", "CC-BY-NC-SA-2.0", "CC-BY-NC-SA-2.5", "CC-BY-NC-SA-3.0", "CC-BY-NC-SA-4.0",
    "GPL-2.0-only", "GPL-2.0-or-later", "GPL-3.0-only", "GPL-3.0-or-later",
    "LGPL-2.1-only", "LGPL-2.1-or-later", "LGPL-3.0-only", "LGPL-3.0-or-later",
    "AGPL-3.0-only", "AGPL-3.0-or-later", "ODbL-1.0", "LicenseRef-ODbL-1.0",
})
def tier(licence):
    if licence in A:
        return "A"
    if licence in B:
        return "B"
    return "excluded"


def tier_index(manifest):
    """Snapshot of the effective variant licence, not a blanket grant."""
    rows = []
    for key, entry in sorted(manifest.items()):
        variant = entry["variant"]
        licence = variant.get("licence")
        t = tier(licence)
        rows.append(dict(id=key, licence=licence, licence_tier=t,
                         store_eligible=t == "A", commercial_training_candidate=t == "A" and
                         variant.get("commercial_training_candidate", True) is True))
    return "".join(json.dumps(row, ensure_ascii=False) + "\n" for row in rows).encode()
