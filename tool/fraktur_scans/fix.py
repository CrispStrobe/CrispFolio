"""The misread words: {word: right word}, from the words of all volumes together. And the words that are known, to part joined ones."""

import re, subprocess, collections, json
from hocr import WORK

c, good = map(collections.Counter, json.load(open(WORK + '/words.json', encoding='utf8')))
P = [
    x.split('/')
    for x in 'b/h h/b f/s s/f n/u u/n v/p p/v d/b b/d i/j t/k k/t B/V V/B R/N N/R S/G G/S C/E E/C c/e e/c x/r r/x x/k l/t U/A A/U K/R R/K J/I i/l l/i r/t t/r A/U ce/c ci/e u/ü ü/u a/ä o/ö ss/s sss/ss m/in in/m ni/m m/ni ei/e ie/e tt/t ll/l nn/n rr/r ee/e ff/f st/ft ft/st G/E E/G S/E T/E T/C C/T F/J J/F D/O O/D H/S M/W W/M R/B B/R ck/k k/ck gg/g ö/o ä/a'.split()
]


def alike(w):
    for a, b in P:
        for m in re.finditer(a, w):
            v = w[: m.start()] + b + w[m.end() :]
            if v != w:
                yield v


def unknown(words):
    r = subprocess.run(['hunspell', '-d', 'de_DE', '-i', 'utf-8', '-l'], input='\n'.join(words) + '\n', capture_output=True, text=True)
    return set(r.stdout.split())


bad = unknown(w for w in c if len(w) > 2)
fix = {}
for w in bad:
    k = c[w]
    if good[w] > 0:
        continue
    # a misreading that is frequent itself, `beiligen`, needs a right word that is much more so
    L = [v for v in alike(w) if c[v] >= max(12 if len(w) < 8 else 5, (12 if k <= 60 else 30) * k)]
    # letters that are much alike: a frequent word needs less to win
    if not L and len(w) > 5:
        L = [
            v
            for a, b in ('fs', 'sf', 'bh', 'hb', 'SG')
            for v in {w[: m.start()] + b + w[m.end() :] for m in re.finditer(a, w)}
            if v not in bad and c[v] >= max(15, (4 if k <= 60 else 12) * k)
        ]
    if k > 60 and not L:
        continue
    if not L and len(w) > 5:
        L = [v for x in alike(w) for v in alike(x) if c[v] >= max(20, 20 * k)]
    # a capital before the word: AUnd
    if not L and re.match('[A-ZÄÖÜ]{2}[a-z]', w):
        L = [v for v in (w[1:], w[1:].lower()) if c[v] >= 20]
    # `häretischem` is as right as `häretischen`
    if L and not (re.search('[a-zäöü]{3}(?:isch|lich|ig|born)em$|ächtem$', w) and w[:-1] + 'n' in L):
        fix[w] = max(L, key=lambda v: c[v])
NOT = set(
    '''händen hände zufloßen graden Jessai Speier Beischluß ansahen macher Lobpreisungen Hintritt hervorbrächte vermöcht Geth müthig inen Dollmetscher Gothien Blattern Märtyrers erführen Schatzung behend Beter Kon schläge cilien sien Heher vernähmen Mahn Veste haltest ächt Auktorität bekömmt daten beigibt Bischofe Neisse Niedner Allelu Anbietung Bache Bede Begen Bel Büch Cebeten Dunste Dien Eras Gall Geden Haber Hande Handen Har Herrschet Händeln Helfet Besitzet Juba Jug Kom Kosen Kämpfet Lehret Leidenszeit Leset Loh Mariä Martia Medier Mägen Prediget Rei Räthe Sem Semen Sems Sen Seufzet Sic Sin Sinner Sunde Tert Theätet Tiefse Tob Trachtens Träbern Tödten Uber Ungelegenheiten Valer Vorr Weid Weisse Welte Well Wolfe Zahne aliter angedeu beifallen beigehen beikommen beikommt beistimmt beistimmten beiziehen beisset bereiter bedarfs brinnen durfen einheit erschein feindet feist feiste feisten frommet gabe gebören gewirrt gewägt glanden gien heiliget heisser heissere heisseren heiten herr het hät höch ien kömmt labet leihet lechte leiche leichen lossen mehrerem perlichen reben reichet rem saen schein schürzt schwert seihen seihet siehen siehet stärket thur verrauschen vielte vorkömmt wahret weilet weisse weisser währe währet zukömmt dauen Vergehung dringet bedenket gederen see che cher lus dici dicis eist cit rie dit ici bel bet ait ube uben por pom Gott ann inn gei Gat mil Mil Wit tief ader Golt daben Sott Läßt eigner vollbrächte geheimnißvollem äusserem Tödte Vergil erbar Bekennet Befreiet Taufet Taufer Bereiter feistem hafter ausstand Rade hieben gewahre voraufgegangen voraufgegangenen Forschet Korh Leidensjahre ausfuhr Caius Korinthiern konnt lautern lautre verliessen Auftreibung Regier vorzüglichstem eigenthümlichem eit sche schie'''.split()
)
fix = {w: v for w, v in fix.items() if w not in NOT and (len(w) > 3 or c[v] > 400)}
for _ in range(3):
    fix = {w: fix.get(v, v) for w, v in fix.items()}
fix = {w: v for w, v in fix.items() if w != v and (v not in bad or c[v] >= 60)}
# misread so often, in the running heads of his volumes, that it seems to be a word
fix = {w: 'Eusebius' if v == 'Eusebins' else v for w, v in fix.items()} | {'Eusebins': 'Eusebius'}
# their right words are not frequent enough, or two are
fix |= {
    'Augustinns': 'Augustinus',
    'Angustinus': 'Augustinus',
    'Felir': 'Felix',
    'Erdes': 'Erbes',
    'Rahe': 'Ruhe',
    'bedenten': 'bedeuten',
    'bingen': 'hingen',
    'beile': 'heile',
    'Dieienigen': 'Diejenigen',
    'ansfahren': 'ausfahren',
    'Heligen': 'Heiligen',
    'weiben': 'weihen',
    'Schen': 'Scheu',
    'Ahnlichleit': 'Ähnlichkeit',
}
# the dots of capitals are small, and often lost: Agypten, Ubel
dots = {w: dict(zip('AOU', 'ÄÖÜ'))[w[0]] + w[1:] for w in bad if w[0] in 'AOU'}
low = unknown(v.lower() for v in dots.values())
new = {v for v in unknown(dots.values()) if v.lower() in low}
OLD = r'Ä(gypt|hnl|thiop|rgern)|Ü(ber..|bel..)|Öl(baum|berg)'
PLAIN = {'Ander', 'Ara', 'Atzung', 'Außerkirchlichen', 'Augt', 'Olass', 'Ose', 'Ubera'}
fix |= {w: fix.get(v, v) for w, v in dots.items() if w not in PLAIN and (v not in new or re.match(OLD, v))}
# scraps of words, `em` and `ch`, are frequent in so much text; the more text, the more often
enough = max(25, sum(c.values()) // 200000)
known = sorted(w for w in c if len(w) > 1 and (c[w] >= (enough if len(w) > 2 else 200) and w not in bad or good[w] > 1 and len(w) > 2))
seen = sorted(w for w in c if len(w) > 3 and c[w] > 1 and w not in bad)
json.dump(seen, open(WORK + '/seen.json', 'w'), ensure_ascii=False)
json.dump(fix, open(WORK + '/fix.json', 'w'), ensure_ascii=False)
json.dump({w: c[w] for w in known}, open(WORK + '/known.json', 'w'), ensure_ascii=False)
json.dump(sorted(bad), open(WORK + '/bad.json', 'w'), ensure_ascii=False)
print(len(bad), 'unknown to the dictionary,', len(fix), 'put right,', len(known), 'known')
