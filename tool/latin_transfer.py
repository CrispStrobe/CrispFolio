"""Reproduce the ranking comparison with local, screened CoNLL-U inputs."""
import argparse
import json
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

from latin_authors import screened
from latin_holdout import checked, FILES


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ('authors', 'ud', 'gold', 'circse', 'newer', 'vulgate',
                 'tragedy', 'annales', 'model'):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    for name, digest in FILES.items():
        checked(Path('build/crispnlp') / name, digest)
    groups, _, _, _, excluded = screened(args.authors, args.ud, args.gold, args.circse,
                                         args.newer, args.vulgate)
    pinned = json.loads(Path('docs/benchmarks/latin-authors.json').read_text())['works']
    with TemporaryDirectory() as tmp:
        samples = []
        for name, rows in groups.items():
            kept = [block for block, words in rows if words not in excluded]
            path = Path(tmp) / name
            path.write_bytes(('\n\n'.join(kept) + '\n\n').encode())
            samples.append(checked(path, pinned[name]['filteredSha256']))
        for name, source, digest in [
            ('Tragedy', args.tragedy, 'f24a7820ea6a99d436967b949c782be6532ccbaceb187f9677a0293ee9a8517b'),
            ('Annales', args.annales, '57b3b90b6c484bbab0ec1f001e93f7f90646db4fde77d3b92821177f2f0241c2'),
        ]:
            path = Path(tmp) / name
            path.write_bytes(checked(source, digest).read_bytes())
            samples.append(path)
        for path in samples:
            with Path(str(path) + '.jsonl').open('wb') as out:
                subprocess.run(['node', 'tool/latin_predict.mjs', path, args.model], stdout=out, check=True)
        dev = sorted(args.ud.glob('la_*-ud-test.conllu')) + [args.circse]
        if len(dev) != 6:
            raise ValueError('Expected five UD files and CIRCSE')
        subprocess.run(['dart', 'tool/latin_transfer.dart', *dev, '--', *samples], check=True)


if __name__ == '__main__':
    main()
