r"""Convert a local, unprotected DictUnifier dictionary to CrispFolio TEI.

Example:
    python3 tool/import_apple_dictionary.py georges_lat-de.dictionary georges.xml \
        --language la --numbered-headwords

Use only with resources you may convert. The output contains dictionary text
and inherits the source's terms. No dictionary files are uploaded or fetched.
"""

import argparse
from pathlib import Path
import re
import struct
import zlib

from dictionary_tei import _Entry, write_tei


# The DictUnifier layout has a little-endian section header at byte 64,
# followed by independent zlib blocks. Each contains whole UTF-8 entries.
_MAX_BLOCK = 16 * 1024 * 1024


def _body(source):
    if source.is_file():
        return source
    for folder in ("Contents", "Contents/Resources"):
        candidate = source / folder / "Body.data"
        if candidate.is_file():
            return candidate
    raise ValueError("Expected a .dictionary directory or Body.data file")


def _read(stream, length):
    data = stream.read(length)
    if len(data) != length:
        raise ValueError("Truncated Body.data")
    return data


def _records(stream):
    header = _read(stream, 96)
    size, offset, blocks = struct.unpack_from("<Q4xI4xI", header, 64)
    end = 64 + size
    if offset != 32 or not blocks or end > stream.seek(0, 2):
        raise ValueError("Unsupported or incomplete Body.data header")
    stream.seek(96)
    for block in range(1, blocks + 1):
        length, inner, expected = struct.unpack("<III", _read(stream, 12))
        if not (8 < length <= _MAX_BLOCK and inner == length - 4
                and 0 < expected <= _MAX_BLOCK and stream.tell() + length - 8 <= end):
            raise ValueError(f"Invalid frame in block {block}")
        decoder = zlib.decompressobj()
        data = decoder.decompress(_read(stream, length - 8), expected + 1)
        if not decoder.eof or decoder.unused_data or len(data) != expected:
            raise ValueError(f"Invalid compressed data in block {block}")
        pos = 0
        while pos < len(data):
            if pos + 4 > len(data):
                raise ValueError(f"Missing entry length in block {block}")
            length, = struct.unpack_from("<I", data, pos)
            pos += 4
            if not length or pos + length > len(data):
                raise ValueError(f"Invalid entry length in block {block}")
            yield data[pos:pos + length].decode("utf-8")
            pos += length
    if stream.tell() != end:
        raise ValueError("Unexpected data after the last dictionary block")


def _entry(raw, numbered):
    article = _Entry()
    article.feed(raw)
    article.close()
    title = " ".join((article.title or "").split())
    body = "".join(article.parts).strip()
    if not article.closed:
        raise ValueError("Incomplete d:entry")
    # Keep homographs as separate entries. PackBuilder disambiguates repeated
    # references, and the original title remains available in the source TEI.
    word = re.sub(r"(?<=\S)\s*\([0-9]+\)$", "", title) if numbered else title
    return title, word, body


def convert(source, output, language, numbered=False):
    """Stream plain TEI to a new file, leaving no partial file on bad input."""
    with _body(Path(source)).open("rb") as stream:
        return write_tei(output, language, (_entry(raw, numbered) for raw in _records(stream)))


def main():
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter,
    )
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--language", required=True, help="Headword language, e.g. la or grc")
    parser.add_argument("--numbered-headwords", action="store_true",
                        help="Remove trailing (1), (2), etc. from lookup keys")
    args = parser.parse_args()
    try:
        count = convert(args.source, args.output, args.language, args.numbered_headwords)
    except (OSError, ValueError, zlib.error) as error:
        parser.error(str(error))
    print(f"{count} entries written to {args.output}")


if __name__ == "__main__":
    main()
