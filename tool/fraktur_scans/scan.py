"""Clean text of a volume: paragraphs with their kind, from the hOCR of its pages."""
import re,glob,json,statistics as st,sys,difflib,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from hocr import page
FIX=json.load(open(os.path.dirname(os.path.abspath(__file__))+'/../fix.json'))
GREEK=re.compile('[\u0370-\u03ff\u1f00-\u1fff]')
def trim(L,size):
    W,H=size; L=[l for l in L if len(re.findall(r'\w',l['t']))>1 and l['conf']>25 and l['bot']>H*.02 and l['top']<H*.985]
    L.sort(key=lambda l:l['top']); out=[]
    for l in L:
        # two halves of one printed line
        if out and abs(out[-1]['top']-l['top'])<22 and (l['left']>out[-1]['right']-10 or l['right']<out[-1]['left']+10):
            a,b=(out[-1],l) if out[-1]['left']<l['left'] else (l,out[-1]); out[-1]=dict(a,t=a['t']+' '+b['t'],right=b['right'],top=min(a['top'],b['top'])); continue
        out.append(l)
    return out
def split(L,size):
    """(head line, body, notes)"""
    head=None
    if L and L[0]['top']<size[1]*.09 and len(L)>1 and (re.search(r'\d|[⁰-⁹]',L[0]['t']) or L[1]['top']-L[0]['top']>95) and len(L[0]['t'])<75: head,L=L[0],L[1:]
    if len(L)<2: return head,L,[]
    pitch=[b['top']-a['top'] for a,b in zip(L,L[1:])]; P=st.median(pitch)
    best=None
    for i in range(1,len(L)):
        gap=L[i]['top']-L[i-1]['top']; rest=L[i:]; mark=re.match(r"\W{0,2}(?:[\dIlſi*]{1,2}|\*{1,3})\s?[)“”\"?]|[\W\d]{0,2}\)",rest[0]['t'])
        full=[l for l in rest if l['right']-l['left']>.75*size[0]*.8]; before=[l for l in L[:i] if l['right']-l['left']>.75*size[0]*.8]
        small=full and before and st.median(l['w'] for l in full)<.95*st.median(l['w'] for l in before)
        rp=[b['top']-a['top'] for a,b in zip(rest,rest[1:])]; bp=[b['top']-a['top'] for a,b in zip(L[:i],L[1:i])]; tight=len(rp)>1 and len(bp)>1 and st.median(rp)<.94*st.median(bp)
        small=small and rest[0]['w']<1.02*st.median(l['w'] for l in before) and not re.match(r'\W?[\dIVXL]+\. ',rest[0]['t'])
        if gap>1.3*P and (mark or (tight and small)) or mark and (tight or small) and gap>1.05*P: best=i; break
    return (head,L,[]) if best is None else (head,L[:best],L[best:])
def norm(t):
    t=t.replace('ſ','s').replace('⸗','¬').replace('—-','—').replace('- —','—').replace("''",'“')
    return re.sub(r'\s+',' ',t).strip()
def mend(t):
    t=re.sub(r"[A-Za-zÄÖÜäöüß]+",lambda m:FIX.get(m[0],m[0]),t)
    # marks of the notes: 1) ) ?) “) 2)
    t=re.sub(r"(?<=[\w.,;:!?“])\s?[\d*¹²³⁴⁵⁶⁷⁸⁹]{1,2}\s?\)(?=\W|$)","",t); t=re.sub(r"(?<=[.,;:!“])\s?[?*“”\"']?\)(?=\s|$|[.,;:])","",t)
    return re.sub(r'\s+([.,;:!?])',r'\1',t)
def stream(v,a,b):
    """[(page, kind, text)]: kind `head` is centred or spaced, `p` a paragraph."""
    out=[]; heads=[]
    for n in range(a,b+1):
        f=f'ocr/{v}/{n:04}.hocr.gz'
        if not os.path.exists(f): continue
        size,L=page(f); L=trim(L,size); head,body,notes=split(L,size); heads.append(head and head['t'])
        if not body: continue
        full=[l for l in body if l['right']-l['left']>size[0]*.68]; 
        if not full: 
            out.append([n,'title',' '.join(norm(l['t']) for l in body),False]); continue
        left=st.median(l['left'] for l in full); right=st.median(l['right'] for l in full); wide=st.median(l['w'] for l in full)
        for i,l in enumerate(body):
            t=norm(l['t']); ind=l['left']-left; short=right-l['right']
            spaced=l['w']>1.14*wide; centred=ind>60 and short>60 and abs(ind-short)<.35*(ind+short)
            kind='head' if (spaced and (len(t)>12 or centred)) or (centred and short>90) else 'p'
            prev=out[-1] if out else None
            new= not prev or prev[1]!=kind or (kind=='p' and 45<ind<260 and (prev[3] or True)) or (kind=='head' and re.match(r'\d+\.|[IVXLC]+\.',t))
            if kind=='head' and prev and prev[1]=='head' and not re.match(r'\d+\.|[IVXLC]+\.',t): new=False
            if new: out.append([n,kind,t,False])
            else:
                p=prev[2]; prev[2]=p[:-1]+t if re.search(r'\w[¬-]$',p) and (re.match('[a-zäöüß]',t) ) else (p[:-1]+'-'+t if p.endswith('¬') else p+' '+t)
            out[-1][3]=short>60
    # a wide line in the middle of a paragraph is no heading
    res=[]
    for n,k,t,_ in out:
        broken=res and res[-1][1]=='p' and not re.search(r'[.!?:;)“”"]$',res[-1][2])
        if k=='head' and not re.match(r'\W?[\dIVXLCA]+\d*[.,]',t) and (broken or re.match('[a-zäöü]',t)): k='p'
        if k=='p' and res and res[-1][1]=='p' and (broken or re.match('[a-zäöü]',t)):
            p=res[-1][2]; res[-1][2]=p[:-1]+t if re.search(r'\w[¬-]$',p) and re.match('[a-zäöüß]',t) else p+' '+t; continue
        res.append([n,k,t])
    return [(n,k,mend(t.replace('¬ ','').replace('¬','-'))) for n,k,t in res],heads
if __name__=='__main__':
    P,H=stream(sys.argv[1],int(sys.argv[2]),int(sys.argv[3]))
    for x in P: print(x[0],x[1].upper(),x[2][:int(sys.argv[4]) if len(sys.argv)>4 else 160])
