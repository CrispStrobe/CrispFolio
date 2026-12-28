"""Publish the three reviewed independent witnesses and citation audit atomically."""
import argparse
import json
from pathlib import Path
import tempfile
from urllib.request import Request, urlopen

from prepare_vn_commentaries import prepare, HAYDUCK, TAYLOR, sha

HERE = Path(__file__).resolve().parent
REPO = 'cstr/crispfolio-sources'


def read(url):
    with urlopen(Request(url, headers={'User-Agent':'CrispFolio-mirror/1.0'}),timeout=120) as r:
        return r.read()


def files(hayduck, taylor):
    with tempfile.TemporaryDirectory() as temp:
        rows=prepare(hayduck,taylor,temp)
        expected=json.loads((HERE/'vn_commentary_editions.json').read_text())
        if rows != expected:
            raise ValueError('Prepared payloads differ from reviewed receipt')
        result={r['path']:(Path(temp)/r['path']).read_bytes() for r in rows}
    for name in ('vn_commentary_editions.json','vn_commentary_inventory.json'):
        result['audit/'+name]=(HERE/name).read_bytes()
    return result


def verify(revision, payloads):
    for path, data in payloads.items():
        remote=read(f'https://huggingface.co/datasets/{REPO}/resolve/{revision}/{path}')
        if len(data)!=len(remote) or sha(data)!=sha(remote):
            raise ValueError(f'Immutable payload mismatch: {path}')
        print(f'Verified {path}: {len(data)} bytes SHA-256 {sha(data)}',flush=True)
    print(f'Verified HF revision: {revision}',flush=True)


def publish(payloads):
    import os
    from huggingface_hub import HfApi, CommitOperationAdd
    from huggingface_hub.errors import HfHubHTTPError
    token=os.environ.get('HF_TOKEN')
    if not token:
        raise RuntimeError('HF_TOKEN missing')
    api=HfApi(token=token)
    for attempt in range(2):
        parent=api.repo_info(REPO,repo_type='dataset',revision='main',token=False).sha
        present=[path for path in payloads if api.file_exists(REPO,path,repo_type='dataset',revision=parent,token=False)]
        if present:
            if len(present)!=len(payloads):
                raise RuntimeError('Partial existing publication; refusing overwrite')
            verify(parent,payloads)
            return
        try:
            result=api.create_commit(repo_id=REPO,repo_type='dataset',revision='main',parent_commit=parent,
                operations=[CommitOperationAdd(path_in_repo=p,path_or_fileobj=b) for p,b in payloads.items()],
                commit_message='Add independent Greek commentary partitions, historical Taylor extracts and VN citation audit')
        except HfHubHTTPError as e:
            if attempt==0 and e.response.status_code in (409,412):
                continue
            raise
        verify(result.oid,payloads)
        return
    raise RuntimeError('Dataset head changed; no publication performed')


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--hayduck',type=Path)
    p.add_argument('--taylor',type=Path)
    p.add_argument('--publish',action='store_true')
    a=p.parse_args()
    with tempfile.TemporaryDirectory() as temp:
        h=a.hayduck or Path(temp)/'hayduck.xml'
        t=a.taylor or Path(temp)/'taylor.txt'
        if not a.hayduck:
            h.write_bytes(read(HAYDUCK))
        if not a.taylor:
            t.write_bytes(read(TAYLOR))
        result=files(h,t)
        for path, data in result.items():
            print(f'Prepared {path}: {len(data)} bytes SHA-256 {sha(data)}')
        if a.publish:
            publish(result)
