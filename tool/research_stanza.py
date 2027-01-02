"""Annotate pretokenized CoNLL-U with previously installed Stanza models.

    folio tag-external mylatin --backend=stanza --cmd="python3 tool/research_stanza.py la"
    python3 tool/research_stanza.py la input.conllu --model-dir models > tagged.conllu

Install Stanza and the language's tokenize,pos,lemma,depparse models separately.
One input sentence is one model sentence. Only the six basic annotation fields
change. Enhanced DEPS and MISC remain as supplied and may need separate review.
"""

import argparse
from contextlib import nullcontext, redirect_stdout
from itertools import islice
import shutil
import sys
import tempfile


def sentences(source):
    comments, rows = [], []
    for number, line in enumerate(source, 1):
        line = line.rstrip("\r\n")
        if not line:
            if rows:
                yield comments, rows
                comments, rows = [], []
            elif comments:
                raise ValueError(f"Line {number}: comments without tokens")
        elif line.startswith("#"):
            if rows:
                raise ValueError(f"Line {number}: missing sentence separator before comment")
            comments.append(line)
        else:
            fields = line.split("\t")
            if len(fields) != 10 or not fields[1].strip():
                raise ValueError(f"Line {number}: expected 10 CoNLL-U fields and a token form")
            if "-" in fields[0] or "." in fields[0]:
                raise ValueError(f"Line {number}: multi-word ranges and empty nodes unsupported")
            if fields[0] != str(len(rows) + 1):
                raise ValueError(f"Line {number}: expected consecutive IDs starting at 1")
            rows.append(fields)
    if rows:
        yield comments, rows
    elif comments:
        raise ValueError("Trailing comments without tokens")


def check_tree(heads, sentence):
    if heads[1:].count(0) != 1:
        raise ValueError(f"Sentence {sentence}: expected one root")
    done = {0}
    for token in range(1, len(heads)):
        path = set()
        while token not in done:
            if token in path:
                raise ValueError(f"Sentence {sentence}: cyclic dependency")
            path.add(token)
            token = heads[token]
        done.update(path)


def annotate(source, destination, pipeline):
    """Batch inference by sentence, committing no output if alignment fails."""
    data = sentences(source)
    total = 0
    with tempfile.SpooledTemporaryFile(mode="w+t", max_size=2**20, encoding="utf-8") as out:
        while batch := list(islice(data, 32)):
            forms = [[row[1] for row in rows] for _, rows in batch]
            doc = pipeline(forms)
            if len(doc.sentences) != len(batch):
                raise ValueError(f"Sentence count changed after sentence {total}")
            for (comments, rows), sentence in zip(batch, doc.sentences):
                total += 1
                if len(sentence.words) != len(rows):
                    raise ValueError(f"Sentence {total}: token count changed")
                for comment in comments:
                    print(comment, file=out)
                heads = [0]
                for fields, word in zip(rows, sentence.words):
                    where = f"Sentence {total}, token {fields[0]}"
                    if str(word.id) != fields[0] or word.text != fields[1]:
                        raise ValueError(f"{where}: token ID or form changed")
                    if word.upos in (None, "", "_") or word.deprel in (None, "", "_"):
                        raise ValueError(f"{where}: missing UPOS or dependency relation")
                    head = word.head
                    if not isinstance(head, int) or not 0 <= head <= len(rows):
                        raise ValueError(f"{where}: invalid dependency head")
                    if (head == 0) != (word.deprel == "root"):
                        raise ValueError(f"{where}: inconsistent root annotation")
                    heads.append(head)
                    pred = [word.lemma, word.upos, word.xpos, word.feats, str(head), word.deprel]
                    fields[2:8] = [value or "_" for value in pred]
                    if any(c in value for value in fields for c in "\r\n\t"):
                        raise ValueError(f"{where}: invalid field separator")
                    print("\t".join(fields), file=out)
                check_tree(heads, total)
                print(file=out)
        if not total:
            raise ValueError("No CoNLL-U tokens found")
        out.seek(0)
        shutil.copyfileobj(out, destination)


def load_pipeline(lang, model_dir):
    try:
        import stanza
    except ImportError as error:
        raise RuntimeError(f"Install Stanza and its models before use ({error})") from error
    options = {"dir": model_dir} if model_dir else {}
    return stanza.Pipeline(
        lang=lang, processors="tokenize,pos,lemma,depparse", tokenize_pretokenized=True,
        download_method=None, verbose=False, **options,
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("lang", help="Stanza language code, e.g. la")
    parser.add_argument("input", nargs="?", default="-", help="CoNLL-U file, default stdin")
    parser.add_argument("--model-dir", help="Local Stanza resources directory")
    args = parser.parse_args()
    sys.stdin.reconfigure(encoding="utf-8-sig")
    sys.stdout.reconfigure(encoding="utf-8", newline="\n")
    try:
        source = (nullcontext(sys.stdin) if args.input == "-"
                  else open(args.input, encoding="utf-8-sig"))
        # Reserve stdout for the CoNLL-U stream even if a model logs on load.
        destination = sys.stdout
        with source as stream, redirect_stdout(sys.stderr):
            annotate(stream, destination, load_pipeline(args.lang, args.model_dir))
    except Exception as error:
        parser.exit(1, f"Stanza ({args.lang}): {error}\n")
