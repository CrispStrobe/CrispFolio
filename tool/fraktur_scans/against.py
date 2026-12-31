"""A converted work against another edition of it: missing numbers and odd lengths. against.py OURS THEIRS [level …]"""

import re, sys, statistics as st


def refs(f):
    s = re.sub(r'(?s)<(head|note)\b.*?</\1>', '', open(f, encoding='utf8', errors='replace').read())
    st = []
    o = {}
    for m in re.finditer(r'<div\b([^>]*?)(/?)>|</div>|([^<]+)', s[max(0, s.find('<body')) :]):
        if m[0] == '</div>':
            st and st.pop()
        elif m[3] is None:
            if m[2]:
                continue
            n = re.search(r'\bn="([^"]*)"', m[1])
            st.append(n[1] if n and 'edition' not in m[1] else None)
        else:
            r = '.'.join(x for x in st if x)
            if r:
                o[r] = o.get(r, '') + m[0]
    return {k: len(v.split()) for k, v in o.items() if v.strip()}


def level(o, n):
    c = {}
    for k, v in o.items():
        c['.'.join(k.split('.')[:n])] = c.get('.'.join(k.split('.')[:n]), 0) + v
    return c


def show(a, b, lv, lim=(0.6, 1.65)):
    A = level(refs(a), lv)
    B = level(refs(b), lv)
    R = {k: A[k] / B[k] for k in A if k in B and B[k] > 25}
    m = st.median(R.values()) if R else 1
    print(
        '  level',
        lv,
        len(A),
        '/',
        len(B),
        'median',
        round(m, 2),
        'only there',
        [k for k in B if k not in A][:25],
        'only here',
        [k for k in A if k not in B][:25],
    )
    print('   odd', [(k, A[k], B[k], round(r / m, 2)) for k, r in R.items() if not lim[0] < r / m < lim[1]][:30])


if __name__ == '__main__':
    for lv in map(int, sys.argv[3:] or '1'):
        show(sys.argv[1], sys.argv[2], lv)
