"""Convert a local single-part Dictan FDB v3 dictionary into TEI for personal import."""

import argparse
from contextlib import closing
from pathlib import Path
import re
import sqlite3
import struct
import zlib

from dictionary_tei import _Entry, write_tei

_LIMIT = 16 * 1024 * 1024


def _articles(blob):
    # The block key is the first word ID. A big-endian size table precedes
    # concatenated UTF-8 articles and a zero-length resource table.
    decoder = zlib.decompressobj()
    data = decoder.decompress(blob, _LIMIT + 1)
    if len(data) > _LIMIT or not decoder.eof or decoder.unused_data or len(data) < 8:
        raise ValueError("Invalid or oversized FDB block")
    count, = struct.unpack_from(">I", data)
    start = 4 + 4 * count
    if not count or start > len(data) - 4:
        raise ValueError("Invalid FDB size table")
    for offset in range(4, start, 4):
        size, = struct.unpack_from(">I", data, offset)
        end = start + size
        if not size or end > len(data) - 4:
            raise ValueError("Invalid FDB article length")
        yield data[start:end].decode("utf-8")
        start = end
    if data[start:] != bytes(4):
        raise ValueError("Unexpected FDB resources or trailing data")


def _entries(db, georges):
    props = dict(db.execute("SELECT base_property_key, base_property FROM base_properties"))
    if (props.get("format.name"), props.get("format.version"), props.get("base.type")) != (
        "FDB", "3", "DICTIONARY"
    ):
        raise ValueError("Expected a Dictan FDB v3 dictionary")
    if any(props.get(key, "0") != "0" for key in (
        "words.mappings.number", "words.relations.number", "media.resources.number",
        "abbreviations.number"
    )):
        raise ValueError("Mapped words, relations, media and abbreviation tables are unsupported")
    words = iter(db.execute("SELECT word_id, word FROM words ORDER BY word_id"))
    blocks = db.execute("SELECT article_block_id, article_block FROM article_blocks ORDER BY article_block_id")
    index = 0
    for first, blob in blocks:
        if first != index:
            raise ValueError("FDB block and article IDs disagree")
        for raw in _articles(blob):
            record = next(words, None)
            if not record or record[0] != index:
                raise ValueError("FDB word and article IDs disagree")
            title = record[1]
            word = re.sub(r",?[⁰¹²³⁴⁵⁶⁷⁸⁹]+$|,$", "", title) if georges else title
            article = _Entry()
            article.feed(raw)
            article.close()
            yield title, word, "".join(article.parts)
            index += 1
    if (not index or next(words, None) or
            index != int(props["articles.number"]) or index != int(props["words.number"])):
        raise ValueError("FDB article count mismatch")


def convert(source, output, language, georges=False):
    uri = Path(source).resolve().as_uri() + "?mode=ro&immutable=1"
    with closing(sqlite3.connect(uri, uri=True)) as db:
        db.execute("PRAGMA trusted_schema=OFF")
        db.execute("PRAGMA query_only=ON")
        if hasattr(db, "setlimit"):
            db.setlimit(sqlite3.SQLITE_LIMIT_LENGTH, _LIMIT)
        return write_tei(output, language, _entries(db, georges))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--language", required=True, help="Headword language, e.g. la")
    parser.add_argument("--georges", action="store_true",
                        help="Remove trailing commas and superscript homograph numbers from lookup keys")
    args = parser.parse_args()
    try:
        print(convert(args.source, args.output, args.language, args.georges), "entries")
    except (ValueError, KeyError, OSError, sqlite3.Error, zlib.error) as error:
        parser.error(str(error))
