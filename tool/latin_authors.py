"""Reproduce the two-work morphology comparison with local inputs only."""
import argparse
from hashlib import sha256
import json
from pathlib import Path
import re
import subprocess
from tempfile import TemporaryDirectory
from zipfile import ZipFile

from latin_holdout import checked, normalize, overlaps, sentences, verses, windows
from web_crispnlp import FILES

WORKS = {
    'Querolus': ('b36ee1445be0da8acb7f1c1ec3073c26d76a50c8',
                 'e0cde508fb8d2a9ff8827e8638008b9db0fa5cd99e452d7f503a9aaaac0aa540'),
    'Sabellicus': ('3e5d90601aed690fc7ef19fe00bd19d6c4dcec77',
                   '6e0b65ab8c57195045b6d12457fb219a498bde6ba50da378231f532c0ca96e39'),
}
EXPANSION = 'dbdfd0917ac29147d42aa3e8f319661eaf9cf5dda3c50ec14ec72c973b11a4c9'
DISTILLATION = 'adf54ed5f2f591aee3a4c6ec97753e91a1d09affe0826d98402765c3def07803'
CIRCSE218 = '51be34d895fcc372c04a44bba20fbec9463c76fc1e3297b0a7acd4262cbfe4b5'


def sources(folder):
    receipt = json.loads(checked(folder / 'la.expand.jsonl.receipt.json', EXPANSION).read_bytes())
    training = json.loads(checked(folder / 'distillation.json', DISTILLATION).read_bytes())['la']
    raw = receipt['raw_source']['attribution']
    if receipt['output_sha256'] != training['input'] or raw['output_sha256'] != receipt['input_sha256']:
        raise ValueError('Broken training provenance')
    with ZipFile(folder / 'latin.zip') as archive:
        for record in raw['sources']:
            data = archive.read('lat_text_latin_library-' + raw['revision'] + '/' + record['path'])
            if sha256(data).hexdigest() != record['sha256']:
                raise ValueError('Changed source ' + record['path'])
            yield data.decode('utf-8')


def source_matches(sample, texts):
    spans = {w for s in sample for w in windows(s)}
    found = set()
    for text in texts:
        words = tuple(map(normalize, re.findall(r'[^\W\d_]+', text)))
        found.update(spans.intersection(windows(words)))
    return {s for s in sample if found.intersection(windows(s))}


def blocks(path):
    result = []
    for block in path.read_text(encoding='utf-8').strip().split('\n\n'):
        (words,) = sentences(block.splitlines())
        result.append((block, words))
    return result


def screened(folder, ud, gold, circse, newer, vulgate):
    groups = {name: blocks(checked(folder / (name + '.conllu'), digest))
              for name, (_, digest) in WORKS.items()}
    sample = [s for rows in groups.values() for _, s in rows]
    prior = set()
    for line in Path(__file__).with_name('latin_holdout.sha256').read_text().splitlines():
        digest, name = line.split()
        path = circse if name == 'circse.conllu' else (gold if name.endswith('.done.conllu') else ud) / name
        with checked(path, digest).open(encoding='utf-8') as f:
            prior.update(overlaps(sample, sentences(f)))
    with checked(newer, CIRCSE218).open(encoding='utf-8') as f:
        prior.update(overlaps(sample, sentences(f)))
    biblical = overlaps(sample, verses(vulgate))
    expansion = source_matches(sample, sources(folder))
    excluded = prior | biblical | expansion
    return groups, prior, biblical, expansion, excluded


def compare(folder, ud, gold, circse, newer, vulgate, model):
    for name, digest in FILES.items():
        checked(Path('build/crispnlp') / name, digest)
    groups, prior, biblical, expansion, excluded = screened(folder, ud, gold, circse, newer, vulgate)
    results = {}
    with TemporaryDirectory() as tmp:
        paths = []
        for name, rows in groups.items():
            kept = [block for block, s in rows if s not in excluded]
            if not kept:
                raise ValueError('Empty evaluation split')
            results[name] = dict(revision=WORKS[name][0], sha256=WORKS[name][1],
                                 sentences=len(rows), retained=len(kept),
                                 prior=sum(s in prior for _, s in rows),
                                 vulgate=sum(s in biblical for _, s in rows),
                                 expansion=sum(s in expansion for _, s in rows))
            path = Path(tmp) / name
            paths.append(path)
            path.write_bytes(('\n\n'.join(kept) + '\n\n').encode())
            with Path(str(path) + '.jsonl').open('wb') as out:
                subprocess.run(['node', 'tool/latin_predict.mjs', path, model], stdout=out, check=True)
        output = subprocess.check_output(['dart', 'tool/latin_diagnostic.dart', '--syntax', *paths], text=True)
        for line in output.splitlines():
            item = json.loads(line)
            result = results[item['file']]
            result['filteredSha256'] = item['sha256']
            result['unaligned'] = item['skippedSentences']
            for mode in ('strict', 'mapped'):
                scores = item['scores'][mode + '/all']
                syntax = item['scores'][mode + '/syntax']
                if syntax['first'] != scores['context']:
                    raise ValueError('Mismatched offline baseline')
                scores.update(syntax=syntax['context'], syntaxGains=syntax['gains'],
                              syntaxLosses=syntax['losses'], contextualLemma=syntax['firstLemma'])
                result[mode] = scores
    return dict(expansion=EXPANSION, distillation=DISTILLATION,
                model=sha256(model.read_bytes()).hexdigest(), works=results)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    for arg in ('folder', 'ud', 'gold', 'circse', 'newer', 'vulgate', 'model'):
        parser.add_argument(arg, type=Path)
    print(json.dumps(compare(**vars(parser.parse_args())), indent=2))
