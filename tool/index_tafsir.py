"""Generate reader metadata from verified immutable publication audits."""
import json
from pathlib import Path
from publish_tafsir import checked, sha

def index(releases):
    works = []
    for path, revision, digest in releases:
        root = Path(path)
        raw = (root/'audit.json').read_bytes()
        if sha(raw) != digest:
            raise ValueError('publication audit mismatch')
        for record in checked(raw, lambda p: (root/p).read_bytes()):
            v = record['variants']
            item = {k:v[k] for k in ('id','path','sha256','bytes','credit','notes','source_url','source','licence')}
            source = 'OpenITI · Tier B' if v['licence_tier']=='B' else 'Tafsir Center'
            works.append(dict(item,revision=revision,author=record['authors']['name'],
                              collection=record['sources']['collection'],title=record['works']['title'],
                              edition=v['notes'].split('. ',2)[0]+'. '+v['notes'].split('. ',2)[1]+' · '+source))
    return works

if __name__ == '__main__':
    import sys
    releases = json.loads(Path(__file__).with_name('tafsir_releases.json').read_text())
    if len(sys.argv)-1 != len(releases):
        raise SystemExit('Supply prepared folders in release order')
    result = index([(p,*r) for p,r in zip(sys.argv[1:], releases)])
    Path(__file__).with_name('tafsir_index.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
