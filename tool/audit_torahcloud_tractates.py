import concurrent.futures,urllib.request,urllib.parse,json
from pathlib import Path
ROOT=Path(__file__).resolve().parent.parent
lines=(ROOT/'packages/folio_import/lib/src/works/sefaria.g.dart').read_text().splitlines()
rows=[]
for l in lines:
 if not l.startswith(('sefaria.mishnah.','sefaria.bavli.')):continue
 id,lang,kb,author,title,edition,path,licence,*_=l.split('\t')
 t=('Mishnah '+title.split(', ',1)[1]) if id.startswith('sefaria.mishnah.') else title.split(', ',1)[1]
 if id=='sefaria.mishnah.pirkei-avot': t='Pirkei Avot'
 rows.append(dict(id=id,title=t,edition=edition,path=path,registered_licence=licence or None))
def check(r):
 url='https://www.sefaria.org/api/texts/versions/'+urllib.parse.quote(r['title'].replace(' ','_'),safe='')
 r['rights_api']=url
 try:
  with urllib.request.urlopen(urllib.request.Request(url,headers={'User-Agent':'CrispFolio historical text rights audit/1.0'}),timeout=15) as f:j=json.load(f)
  if not isinstance(j,list):raise ValueError(str(j))
  matches=[v for v in j if v.get('language')=='he' and v.get('versionTitle')==r['edition']]
  r['current_license']=matches[0].get('license') if len(matches)==1 else None
  r['alternative_editions']=[dict(title=v['versionTitle'],license=v['license'],source=v.get('versionSource')) for v in j if v.get('language')=='he' and v.get('license') in ('Public Domain','PD','CC0','CC-BY','CC-BY-SA','CC-BY-NC','CC-BY-NC-SA') and v.get('versionTitle')!=r['edition']]
 except Exception as e:r['error']=str(e)
 return r
with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool:out=list(pool.map(check,rows))
print('rows',len(out))
from collections import Counter
print(Counter((r['id'].split('.')[1],r.get('current_license')) for r in out))
print('errors',sum('error' in r for r in out))
(ROOT/'tool/torahcloud_tractate_rights.json').write_text(json.dumps({'checked':'2026-12-28','scope':'version metadata only, not payload/coverage verification','tractates':out},indent=2,ensure_ascii=False)+'\n')
