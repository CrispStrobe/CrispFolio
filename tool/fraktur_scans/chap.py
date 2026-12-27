"""Chapters: headings that begin with a number, in their order; a misread number is taken when it fits."""
import re
R=dict(I=1,V=5,X=10,L=50,C=100)
def roman(s):
    v=[R[c] for c in s]; return sum(-a if a<max(v[i:]) else a for i,a in enumerate(v))
def num(t):
    m=re.match(r'\W{0,2}(\d{1,3})[.,]\s*(?=\S)',t)
    if m: return int(m[1]),t[m.end():]
    m=re.match(r'\W{0,2}([IVXLC]{1,8})[.,]\s*(?=\S)',t)
    if m: return roman(m[1]),t[m.end():]
    m=re.match(r'\W{0,2}[A-Za-z]?(\S{1,4})[.,]\s*(?=\S)',t)
    if m and (d:=re.sub(r'\D','',m[1].replace('I','1').replace('l','1').replace('O','0').replace('o','0'))): return int(d),t[m.end():]
    return None,t
def chapters(P):
    out=[]; n=0
    for pg,k,t in P:
        if k=='head':
            x,rest=num(t); y=None
            if re.match(r'\W?II[.,]',t) and n==10: x=11
            if x is not None and n<x<=n+3: y=x
            elif x is not None and x<=n and out and n+1<200 and str(n+1)[-1]==str(x)[-1]: y=n+1
            if y: n=y; out.append([y,pg,rest,[]]); continue
        if out: out[-1][3].append((k,t))
    return out
if __name__=='__main__':
    import sys,scan
    P,H=scan.stream(sys.argv[1],int(sys.argv[2]),int(sys.argv[3])); C=chapters(P); have=[c[0] for c in C]; print(have,'missing',[i for i in range(1,max(have or [0])+1) if i not in have])
    for c in C: print(c[0],c[1],c[2][:90],'|',len(c[3]),sum(len(t.split()) for _,t in c[3]),[t[:40] for k,t in c[3] if k!='p'])
