import re,gzip,html,statistics as st
def page(f):
    """[(top, left, right, height of the small letters' line, gap words, text)] of a page."""
    s=gzip.open(f,'rt',encoding='utf8').read(); out=[]; pw=re.search(r"class='ocr_page'[^>]*bbox 0 0 (\d+) (\d+)",s); 
    for m in re.finditer(r"<span class='(ocr_\w+)' id='[^']*' title=\"bbox (\d+) (\d+) (\d+) (\d+);(.*?)\">(.*?)(?=<span class='ocr_(?:line|header|textfloat|caption)|</p>)",s,re.S):
        W=re.findall(r"title='bbox (\d+) (\d+) (\d+) (\d+); x_wconf (\d+)'[^>]*>(.*?)</span>",m[7],re.S)
        t=' '.join(html.unescape(re.sub('<[^>]+>','',w[5])).strip() for w in W); xs=re.search(r'x_size ([\d.]+)',m[6]); 
        if t.strip(): 
            # width of a letter: the best sign of the size
            n=sum(len(html.unescape(re.sub('<[^>]+>','',w[5])).strip()) for w in W); b=sum(int(w[2])-int(w[0]) for w in W)
            out.append(dict(kind=m[1],top=int(m[3]),bot=int(m[5]),left=int(m[2]),right=int(m[4]),x=float(xs[1]) if xs else 0,w=b/max(n,1),conf=st.mean(int(w[4]) for w in W),t=t))
    return (int(pw[1]),int(pw[2])),out
if __name__=='__main__':
    import sys
    for f in sys.argv[1:]:
        z,L=page(f); print('##',f,z)
        for l in L: print(l['kind'][4:8],l['top'],l['left'],l['right'],l['x'],round(l['w'],1),round(l['conf']),l['t'][:90])
