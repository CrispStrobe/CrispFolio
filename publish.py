"""One-time, parent-guarded update from verified Hebrew witnesses."""
from pathlib import Path
import hashlib
import json
import shutil
import sys
import urllib.request

repo = 'cstr/crispfolio-sources'
ref = '28782981fdaacea1d42ba2afddc70af72d47b53d'
root = Path('build/hf-crispfolio-sources')
prior = Path('build/old')
delta = Path('build/delta')
def stage():
    sys.path.insert(0, str(Path('tool').resolve()))
    from build_hf_catalog import Catalog, add_sefaria
    shutil.copytree(root, delta)
    c = Catalog(str(delta))
    snapshot = Path('tool/sefaria_vocalized_works.json')
    (root/'audit').mkdir(exist_ok=True)
    shutil.copyfile(snapshot,root/'audit'/snapshot.name)
    add_sefaria(c, {'works': json.loads(snapshot.read_bytes())['works'][-8:]})
    c.write()
    for path in ['README.md','manifest.jsonl'] + ['catalog/'+s+'.jsonl' for s in ['authors','works','sources','variants']]:
        f = prior / path
        f.parent.mkdir(parents=True,exist_ok=True)
        with urllib.request.urlopen(f'https://huggingface.co/datasets/{repo}/resolve/{ref}/{path}',timeout=90) as r:
            f.write_bytes(r.read())
    (root/'catalog').mkdir(exist_ok=True)
    def load(p):
     lines=p.read_bytes().splitlines()
     obj={json.loads(line)['id']:line for line in lines}
     assert len(obj)==len(lines)
     return obj
    catalog={}
    for name in ['authors','works','sources','variants','manifest']:
     path=Path('catalog' if name!='manifest' else '')/(name+'.jsonl')
     old=load(prior/path)
     rows=load(delta/path)
     assert all(json.loads(rows[k])==json.loads(old[k]) for k in rows.keys() & old.keys())
     added=rows.keys()-old.keys()
     data={**rows,**old}
     (root/path).write_bytes(b'\n'.join(data[k] for k in sorted(data))+b'\n')
     catalog[name]=load(root/path)
     print(name,len(old),len(added),len(data))
     assert all(old[k]==catalog[name][k] for k in old)
     assert len(added)==(6 if name=="authors" else 8)
    assert catalog['variants'].keys()==catalog['manifest'].keys()
    for k in added:
     row=json.loads(catalog['manifest'][k]);v=json.loads(catalog['variants'][k])
     for name in ['author','work','source']:
      assert row[name]==json.loads(catalog[name+'s'][row[name]['id']])
     assert all(row['variant'][key]==v[key] for key in row['variant'])
     assert (root/v['path']).read_bytes()==(delta/v['path']).read_bytes()
    tot=sum(json.loads(v)['bytes'] for v in catalog['variants'].values())
    card=(prior/'README.md').read_text()
    card=card.replace('Mei HaShiloach (CC0). Public-domain','Mei HaShiloach (CC0). Also available under CC0 are eight\n  commentaries by Rashi, Radak, Ramban, Sforno, Kli Yakar and Or HaChaim. Public-domain')
    card=re.sub(r'^Cataloged source texts total .+$',f"Cataloged source texts total **{len(catalog['variants']):,} files** and **{tot/1e6:.1f} MB**.",card,flags=re.M)
    (root/'README.md').write_text(card)
    print(len([p for p in root.rglob('*') if p.is_file()]),tot)

if sys.argv[1] == 'stage':
    import re
    stage()
elif sys.argv[1] == 'publish':
    from huggingface_hub import HfApi, CommitOperationAdd
    hashes = json.loads(Path('checksums.json').read_bytes())
    assert len(hashes) == 15
    api = HfApi()
    assert api.repo_info(repo_id=repo, repo_type='dataset').sha == ref
    new = [p for p in hashes if p.startswith('authors/')]
    assert not api.get_paths_info(repo_id=repo,paths=new,repo_type='dataset',revision=ref)
    ops = []
    for path, digest in hashes.items():
        data = (root/path).read_bytes()
        assert hashlib.sha256(data).hexdigest() == digest, path
        ops.append(CommitOperationAdd(path_in_repo=path, path_or_fileobj=data))
    print(api.create_commit(repo_id=repo, repo_type='dataset', revision='main',
          parent_commit=ref, operations=ops,
          commit_message='Add eight CC0 Bible commentaries with per-edition rights and verified source files').oid)
