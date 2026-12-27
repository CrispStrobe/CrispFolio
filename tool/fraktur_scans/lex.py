import re,glob,collections,pickle
c=collections.Counter()
for f in glob.glob('ocr/*/*.txt'):
    s=open(f,encoding='utf8').read().replace('ſ','s'); s=re.sub(r'[⸗¬=-]\n','',s)
    c.update(re.findall(r"[A-Za-zÄÖÜäöüß]+",s))
good=collections.Counter()
import json,html
for f in glob.glob('../bkv/d/*/*.gz'):
    import gzip; good.update(re.findall(r"[A-Za-zÄÖÜäöüß]+",re.sub('<[^>]+>',' ',html.unescape(gzip.open(f,'rt',encoding='utf8').read()))))
for f in glob.glob('tei/fathers-de/*.xml'): good.update(re.findall(r"[A-Za-zÄÖÜäöüß]+",re.sub('<[^>]+>',' ',html.unescape(open(f,encoding='utf8').read()))))
pickle.dump((c,good),open('lex.pkl','wb')); print(sum(c.values()),len(c),sum(good.values()),len(good))
pairs=[('b','h'),('h','b'),('f','s'),('s','f'),('v','p'),('p','v'),('u','n'),('n','u'),('c','e'),('e','c'),('i','j'),('j','i'),('B','V'),('V','B'),('R','N'),('N','R'),('k','t'),('t','k'),('r','x'),('x','r'),('d','b'),('b','d'),('A','U'),('U','A'),('m','n'),('ä','a'),('ü','u'),('ü','üu'),('ü','uü'),('ö','o'),('o','ö'),('l','i'),('i','l'),('C','E'),('E','C'),('G','S'),('S','G'),('K','R'),('R','K'),('g','q'),('t','r'),('r','t'),('l','t'),('ff','ss'),('o','v'),('H','S'),('J','I')]
n=collections.Counter(); ex=collections.defaultdict(list)
for w,k in c.items():
    if len(w)<3 or k>40 or good[w]: continue
    best=None
    for a,b in pairs:
        for m in re.finditer(a,w):
            v=w[:m.start()]+b+w[m.end():]
            if c[v]>=max(20,15*k) and (not best or c[v]>c[best[0]]): best=(v,a+b)
    if best: n[best[1]]+=k; ex[best[1]].append((k,w,best[0]))
print(sum(n.values()),n.most_common(40))
for p in list(n)[:0]: pass
for p,_ in n.most_common(24): print(p,[f'{w}>{v}:{k}' for k,w,v in sorted(ex[p],reverse=True)[:9]])
