"""Exact native-versus-Dart replay parity for the same E5 base window strings."""
import argparse
import json
from pathlib import Path
import numpy as np
from benchmark_parent_global import read_both


def changes(d):
    def group(keys):return {tuple(e) for k in keys for e in d[k]}
    return group(('addedCorrect','newWrong','newUnknown')),group(('removedWrong','lostCorrect','removedUnknown'))


def edge_parity(native,dart):
    if set(native)!=set(dart):raise ValueError('Different scenario inventories')
    result={}
    for key,n in native.items():
        d=dart[key]
        if n['pair']!=d['pair'] or n['units']!=d['units'] or n['methods']['skip']!=d['methods']['skip']:
            raise ValueError('Different skip baseline or reference')
        for method in ('globalBase','hybrid','overlap','either-hybrid','selected-veto','selected-recover'):
            na,nr=changes(n['methods'][method]['skip'])
            da,dr=changes(d['methods'][method]['skip'])
            diff=len(na^da)+len(nr^dr)
            row=result.setdefault(n['pair'],{}).setdefault(method,dict(scenarios=0,differentScenarios=0,differentEdgeDecisions=0))
            row['scenarios']+=1;row['differentScenarios']+=int(diff>0);row['differentEdgeDecisions']+=diff
    return result


def compare(native,dart,receipt):
    nm,nv,na=read_both(native);dm,dv,da=read_both(dart)
    if nm!=dm or na['small']!=da['small'] or na['base']['runtime']!='CrispEmbed' or da['base']['runtime']!='Dart':
        raise ValueError('Different windows or incorrect runtimes')
    if na!=receipt[native.name]['audit'] or da!=receipt[dart.name]['audit']:
        raise ValueError('Receipt does not bind supplied vectors')
    cos=np.sum(nv[1]*dv[1],axis=1)
    return dict(vectors=len(cos),mean=float(cos.mean()),worst=float(cos.min()),
                edges=edge_parity(receipt[native.name]['cases'],receipt[dart.name]['cases']))


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('receipt',type=Path);p.add_argument('directories',type=Path,nargs='+');a=p.parse_args()
    if len(a.directories)%2:raise ValueError('Expected native/Dart directory pairs')
    r=json.loads(a.receipt.read_bytes())['qualification']
    print(json.dumps({n.name:compare(n,d,r) for n,d in zip(a.directories[::2],a.directories[1::2])},sort_keys=True,separators=(',',':')))


if __name__=='__main__':main()
