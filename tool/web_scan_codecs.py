"""Stage pinned, same-origin PDF and DjVu web decoders with their licences.

The release script runs this after Flutter builds. For "flutter run -d chrome"
run "python3 tool/web_scan_codecs.py app/web/scan-codecs" once beforehand.
No npm install, package scripts or CDNs are used by the app.
"""

import argparse
import hashlib
import io
from pathlib import Path
import subprocess
import tarfile


def files(package, version, digest):
    archive = f"{package}-{version}.tgz"
    cache = Path("build/scan-codecs") / archive
    data = cache.read_bytes() if cache.is_file() else b""
    if hashlib.sha256(data).hexdigest() != digest:
        url = f"https://registry.npmjs.org/{package}/-/{archive}"
        data = subprocess.check_output(["curl", "-fsS", "--retry", "3", "--max-time", "120", url])
        if hashlib.sha256(data).hexdigest() != digest:
            raise ValueError(f"Unexpected digest for {archive}")
        cache.parent.mkdir(parents=True, exist_ok=True)
        cache.write_bytes(data)
    with tarfile.open(fileobj=io.BytesIO(data), mode="r:gz") as tgz:
        for entry in tgz:
            if entry.isfile() and entry.name.startswith("package/") and ".." not in entry.name:
                yield entry.name[len("package/"):], tgz.extractfile(entry).read()


def stage(target):
    def write(name, data):
        path = target / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)

    for name, data in files("pdfjs-dist", "6.5.438",
                            "7461aefcd27c4ef0dd76f9ca5760f09466eb6b3f934432670c12132e7b3d6faa"):
        if name in ("legacy/build/pdf.min.mjs", "legacy/build/pdf.worker.min.mjs"):
            write("pdf/" + Path(name).name, data)
        elif name == "LICENSE" or name.startswith(("cmaps/", "iccs/", "wasm/")):
            write("pdf/" + name, data)
        # useSystemFonts only fetches these two built-ins. Omit the old GPL
        # Liberation fonts bundled in pdfjs-dist and the unused Foxit fonts.
        elif name in ("standard_fonts/FoxitDingbats.pfb", "standard_fonts/FoxitSymbol.pfb",
                      "standard_fonts/LICENSE_FOXIT"):
            write("pdf/" + name, data)

    for name, data in files("djvu-rs", "0.46.0",
                            "faf96ec6749760912a09e6b05a106d5e5ab8c71203b229189eb783c5412b5a66"):
        if name.endswith((".js", ".wasm", "LICENSE", "THIRD_PARTY_NOTICES")):
            write("djvu/" + name, data)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("target", type=Path)
    stage(parser.parse_args().target)
