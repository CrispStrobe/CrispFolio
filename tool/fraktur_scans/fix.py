"""The misread words: {word: right word}, from the words of all volumes together."""
import pickle,re,subprocess,collections,json
c,good=pickle.load(open('lex.pkl','rb'))
P=['bh','hb','fs','sf','nu','un','vp','pv','db','bd','ij','tk','BV','VB','RN','NR','SG','ce','ec','xr','rx','lt','UA','KR','RK','CE','JI','il','li','rt']
cand={}
for w,k in c.items():
    if len(w)<3 or good[w] or k>60: continue
    best=None
    for p in P:
        for m in re.finditer(p[0],w):
            v=w[:m.start()]+p[1]+w[m.end():]
            if c[v]>=max(12,12*k) and (not best or c[v]>c[best]): best=v
    if not best and len(w)>5: # two letters
        L=[w]
        for _ in range(2): L=[x[:m.start()]+p[1]+x[m.end():] for x in L for p in ('bh','fs','nu','un') for m in re.finditer(p[0],x)]
        L=[v for v in L if c[v]>=max(20,20*k)]; best=max(L,key=lambda v:c[v]) if L else None
    if best: cand[w]=best
r=subprocess.run(['hunspell','-d','de_DE','-i','utf-8','-l'],input='\n'.join(cand)+'\n',capture_output=True,text=True).stdout.split()
fix={w:cand[w] for w in r if w in cand}; json.dump(fix,open('fix.json','w'),ensure_ascii=False)
print(len(cand),len(fix),sum(c[w] for w in fix)); import random; random.seed(3); print(' '.join(f'{w}>{v}' for w,v in random.sample(sorted(fix.items()),170)))
print('KEPT',' '.join(f'{w}({cand[w]})' for w in sorted(set(cand)-set(fix),key=lambda w:-c[w])[:60]))
