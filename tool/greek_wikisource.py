#!/usr/bin/env python3
"""Choose modern Greek books, and old translations into modern Greek, from Wikimedia's dump of Greek Wikisource.

    python3 tool/greek_wikisource.py FOLDER [HOMER]

Writes tool/greek_wikisource.json. FOLDER keeps the dump (50 MB), as for tool/mishneh_torah_gaps.py. The app gets the pages by
their numbers in the dump from the interface of Hugging Face, and checks them by a digest. `3.12` is paragraph 12 of page 3.

HOMER is the folder data/tlg0012 of github.com/PerseusDL/canonical-greekLit. The verses of the two translations of Homer have the
numbers of the Greek ones that they render: Polylas has a line for each of Homer's, Eftaliotis nearly so. Where one of them has
fewer or more lines, the names and the words that both languages share tell which line is missing or stands for two.
"""
from __future__ import annotations

import collections
import glob
import hashlib
import json
import math
import os
import re
import sys
import unicodedata

import pyarrow.parquet as pq

from mishneh_torah_gaps import DUMP, HERE, fetch

ALPHABET = "αβγδεζηθικλμνξοπρστυφχψω"

# id: page at Wikisource, or the names of the pages, author, title, kind, translator.
WORKS = {
    "homer-iliad-polylas": ("Ιλιάδα (Πολυλάς)", "Homer", "Iliad", "translation", "Iakovos Polylas"),
    "homer-odyssey-eftaliotis": ("Οδύσσεια (Μετάφραση Εφταλιώτη)", "Homer", "Odyssey", "translation", "Argyris Eftaliotis"),
    "aeschylus-agamemnon-gryparis": ("Αγαμέμνων (μετάφραση Γρυπάρη)", "Aeschylus", "Agamemnon", "translation", "Ioannis Gryparis"),
    "aeschylus-eumenides-gryparis": ("Ευμενίδες (μετάφραση Γρυπάρη)", "Aeschylus", "Eumenides", "translation", "Ioannis Gryparis"),
    "aeschylus-prometheus-zervos": ("Προμηθεύς Δεσμώτης (μετάφραση Ζερβού)", "Aeschylus", "Prometheus Bound", "translation", "Ioannis Zervos"),
    "lucian-alexander-kondylakis": ("Αλέξανδρος ή Ψευδομάντις (μετάφραση)", "Lucian of Samosata", "Alexander", "translation", "Ioannis Kondylakis"),
    "virgil-georgics-theotokis": ("Γεωργικά", "Virgil", "Georgics", "translation", "Konstantinos Theotokis"),
    "gospels-pallis": ("Η Νέα Διαθήκη κατά το Βατικανό χειρόγραφο", "", "The four Gospels in modern Greek", "translation", "Alexandros Pallis"),
    "shakespeare-hamlet-polylas": ("Αμλέτος", "William Shakespeare", "Hamlet", "translation", "Iakovos Polylas"),
    "shakespeare-macbeth-vikelas": ("Μάκβεθ", "William Shakespeare", "Macbeth", "translation", "Dimitrios Vikelas"),
    "shakespeare-romeo-vikelas": ("Ρωμαίος και Ιουλιέτα", "William Shakespeare", "Romeo and Juliet", "translation", "Dimitrios Vikelas"),
    "moliere-gentilhomme-polemis": ("Ο αρχοντοχωριάτης", "Molière", "Le Bourgeois gentilhomme", "translation", "Ioannis Polemis"),
    "makrygiannis-memoirs": ("Απομνημονεύματα Μακρυγιάννη", "Ioannis Makrygiannis", "Απομνημονεύματα", "history"),
    "nomarchia": ("Ελληνική Νομαρχία", "Anonymous", "Ελληνική Νομαρχία", "history"),
    "galaxidi-chronicle": ("Χρονικό του Γαλαξειδίου", "Euthymios, monk", "Χρονικό του Γαλαξειδίου", "history"),
    "paparrigopoulos-slavs": ("Περί της εποικήσεως σλαβικών τινών φυλών εις την Πελοπόννησον", "Konstantinos Paparrigopoulos",
                              "Περί της εποικήσεως σλαβικών τινών φυλών εις την Πελοπόννησον", "history"),
    "andreadis-loans": ("Ιστορία των Εθνικών Δανείων", "Andreas Andreadis", "Ιστορία των εθνικών δανείων", "history"),
    "anninos-attic-days": ("Αττικαί ημέραι", "Babis Anninos", "Αττικαί ημέραι", "history"),
    "dragoumis-army": ("Στρατός και άλλα", "Ion Dragoumis", "Στρατός και άλλα", "history"),
    "psycharis-journey": ("Το ταξίδι μου", "Psycharis", "Το ταξίδι μου", "history"),
    "psycharis-roses": ("Ρόδα και μήλα", "Psycharis", "Ρόδα και μήλα", "history"),
    "vizyinos-beauty": ("Ψυχολογικαί μελέται επί του καλού - Πνευματικαί ιδιοφυίαι|Ψυχολογικαί μελέται επί του καλού - Αι αρχαί των τεχνών", "Georgios Vizyinos", "Ψυχολογικαί μελέται επί του καλού", "history"),
    "vizyinos-plotinus": ("Η φιλοσοφία του καλού παρά Πλωτίνω", "Georgios Vizyinos", "Η φιλοσοφία του καλού παρά Πλωτίνω", "history"),
    "roidis-joan": ("Η Πάπισσα Ιωάννα", "Emmanouil Roidis", "Η Πάπισσα Ιωάννα", "story"),
    "vikelas-laras": ("Λουκής Λάρας", "Dimitrios Vikelas", "Λουκής Λάρας", "story"),
    "vizyinos-stories": ("Το αμάρτημα της μητρός μου|Μεταξύ Πειραιώς και Νεαπόλεως|Αι Συνέπειαι της Παλαιάς Ιστορίας/Μέρος Α|"
                         "Αι Συνέπειαι της Παλαιάς Ιστορίας/Μέρος Β|Αι Συνέπειαι της Παλαιάς Ιστορίας/Μέρος Γ|Αι Συνέπειαι της Παλαιάς Ιστορίας/Μέρος Δ|"
                         "Ποίος ήτον ο φονεύς του αδελφού μου|Το μόνον της ζωής του ταξείδιον|Διατί η Μηλιά δεν έγινε Μηλέα|Ο Μοσκώβ Σελήμ",
                         "Georgios Vizyinos", "Διηγήματα", "story"),
    "papadiamantis-murderess": ("Η Φόνισσα", "Alexandros Papadiamantis", "Η Φόνισσα", "story"),
    "papadiamantis-politicians": ("Οι χαλασοχώρηδες", "Alexandros Papadiamantis", "Οι χαλασοχώρηδες", "story"),
    "papadiamantis-stories": ("Το χριστόψωμο|Η Χήρα παπαδιά|Η Τελευταία βαπτιστική|Υπηρέτρα|Η Σταχομαζώχτρα|Εξοχική Λαμπρή|Ο σημαδιακός|"
                              "Πάσχα ρωμέικο|Η Μαυρομαντηλού|Παιδική Πασχαλιά|Στο Χριστό στο Κάστρο|Ο φτωχός άγιος|Θέρος Έρος|Αποκριάτικη νυχτιά|"
                              "Ο τυφλοσύρτης|Ναυαγίων ναυάγια|Οι παραπονεμένες|Της κοκόνας το σπίτι|Λαμπριάτικος Ψάλτης|Τα συχαρίκια|Ωχ βασανάκια|"
                              "Ο Κακόμης|Ο ξεπεσμένος δερβίσης|Ο Έρωτας στα χιόνια|Ο πανδρολόγος|Χωρίς στεφάνι|Τα Χριστούγεννα του τεμπέλη|"
                              "Έρως Ήρως|Για την περηφάνια|Τ' αγνάντεμα|Τα Δαιμόνια στο ρέμα|Αμαρτίας φάντασμα|Όνειρο στο κύμα|Η Φαρμακολύτρια|"
                              "Οι μάγισσες|Απόλαυσις στη γειτονιά|Ο γείτονας με το λαγούτο|Υπό την βασιλικήν δρυν|Στρίγγλα Μάννα|"
                              "Ο Κοσμολαΐτης|Ο Αλιβάνιστος|Η χτυπημένη|Η Ντελησυφέρω|Ρεμβασμός του Δεκαπενταυγούστου|Το μοιρολόγι της φώκιας|"
                              "Τα δυο τέρατα|Η πιτρόπισσα|Η πεποικιλμένη|Η επίσκεψις του Αγίου Δεσπότη", "Alexandros Papadiamantis", "Διηγήματα", "story"),
    "karkavitsas-beggar": ("Ο ζητιάνος", "Andreas Karkavitsas", "Ο ζητιάνος", "story"),
    "eftaliotis-gerodimos": ("Φυλλάδες του Γεροδήμου", "Argyris Eftaliotis", "Φυλλάδες του Γεροδήμου", "story"),
    "eftaliotis-mazochtra": ("Μαζώχτρα", "Argyris Eftaliotis", "Μαζώχτρα", "story"),
    "psycharis-agni": ("Αγνή", "Psycharis", "Αγνή", "story"),
    "psycharis-gyges": ("Το δαχτυλίδι του Γύγη", "Psycharis", "Το δαχτυλίδι του Γύγη", "story"),
    "christomanos-doll": ("Η κερένια κούκλα", "Konstantinos Christomanos", "Η κερένια κούκλα", "story"),
    "chatzopoulos-autumn": ("Φθινόπωρο (Χατζόπουλος)", "Konstantinos Chatzopoulos", "Φθινόπωρο", "story"),
    "chatzopoulos-tower": ("Ο πύργος του ακροπόταμου", "Konstantinos Chatzopoulos", "Ο πύργος του ακροπόταμου", "story"),
    "theotokis-honour": ("Η Τιμή και το Χρήμα", "Konstantinos Theotokis", "Η τιμή και το χρήμα", "story"),
    "granitsas-wild": ("Τα άγρια και τα ήμερα του βουνού και του λόγγου", "Stefanos Granitsas", "Τα άγρια και τα ήμερα του βουνού και του λόγγου", "story"),
    "delta-homeland": ("Για την πατρίδα", "Penelope Delta", "Για την πατρίδα", "story"),
    "delta-tale": ("Παραμύθι χωρίς όνομα", "Penelope Delta", "Παραμύθι χωρίς όνομα", "story"),
    "delta-basil": ("Τον καιρό του Βουλγαροκτόνου", "Penelope Delta", "Τον καιρό του Βουλγαροκτόνου", "story"),
    "delta-christ": ("Η ζωή του Χριστού", "Penelope Delta", "Η ζωή του Χριστού", "story"),
    "vyzantios-babel": ("Βαβυλωνία", "Dimitrios Vyzantios", "Βαβυλωνία", "drama"),
    "polemis-king": ("Ο Βασιλιάς Ανήλιαγος", "Ioannis Polemis", "Ο βασιλιάς Ανήλιαγος", "drama"),
    "souris-fasoulis": ("Ο Φασουλής φιλόσοφος", "Georgios Souris", "Ο Φασουλής φιλόσοφος", "drama"),
    "palamas-flute": ("Η φλογέρα του Βασιλιά", "Kostis Palamas", "Η φλογέρα του βασιλιά", "drama"),
    # Modern Greek translations & classics (el)
    "thucydides-venizelos": ("Ιστορία του Πελοποννησιακού Πολέμου (μετάφραση Βενιζέλου)", "Thucydides", "History of the Peloponnesian War", "translation", "Eleftherios Venizelos"),
    "homer-iliad-pallis": ("Ιλιάδα (Μετάφραση Πάλλη)", "Homer", "Iliad (demotic)", "translation", "Alexandros Pallis"),
    "kornaros-erotokritos": ("Ερωτόκριτος", "Vitsentzos Kornaros", "Ερωτόκριτος", "drama"),
    "morea-chronicle": ("Χρονικόν του Μορέως", "Anonymous", "Χρονικόν του Μορέως", "history"),
    "machairas-chronicle": ("Κρόνακα", "Leontios Machairas", "Χρονικόν της Κύπρου (Κρόνακα)", "history"),
    "delta-marsh": ("Στα μυστικά του βάλτου", "Penelope Delta", "Στα μυστικά του βάλτου", "story"),
    "delta-mangas": ("Μάγκας", "Penelope Delta", "Μάγκας", "story"),
    "delta-trelantonis": ("Τρελαντώνης", "Penelope Delta", "Τρελαντώνης", "story"),
    # Patristic & Byzantine Greek in clean polytonic Unicode (grc)
    "skylitzes-synopsis": ("Σύνοψις Ιστοριών", "John Skylitzes", "Σύνοψις Ἱστοριῶν (Synopsis of Histories)", "patristic"),
    "psellos-chronographia": ("Χρονογραφία", "Michael Psellos", "Χρονογραφία (Chronographia)", "patristic"),
    "symeon-catecheses": ("Κατηχήσεις και ευχαριστίαι", "Symeon the New Theologian", "Κατηχήσεις καὶ Εὐχαριστίαι (Catecheses and Thanksgivings)", "patristic"),
    "isaac-syrian-ascetica": ("Ασκητικά", "Isaac of Nineveh (St. Isaac the Syrian)", "Ἀσκητικά (Ascetical Homilies and Epistles)", "patristic"),
    "maximus-thalassium": ("Ερωταποκρίσεις προς Θαλάσσιον περί διαφόρων απόρων της Θείας Γραφής", "Maximus the Confessor", "Πρὸς Θαλάσσιον (Quaestiones ad Thalassium)", "patristic"),
    "cosmas-topography": ("Χριστιανική Τοπογραφία", "Cosmas Indicopleustes", "Χριστιανικὴ Τοπογραφία (Christian Topography)", "patristic"),
    "theodoret-psalms": ("Του μακαρίου Θεοδωρήτου επισκόπου Κύρου ερμηνεία εις τους ψαλμούς", "Theodoret of Cyrus", "Ἑρμηνεία εἰς τοὺς Ψαλμούς (Commentary on the Psalms, Part 1: Pss 1–70)", "patristic"),
}

# Works in Patristic or Byzantine Greek (tagged as `grc` so Ancient Greek morphology activates).
GRC = {
    "skylitzes-synopsis", "psellos-chronographia", "symeon-catecheses",
    "isaac-syrian-ascetica", "maximus-thalassium", "cosmas-topography", "theodoret-psalms",
}

# What is missing at Wikisource, or in the dump.
EDITION = {
    "homer-odyssey-eftaliotis": "books 1–21, all that is translated",
    "homer-iliad-pallis": "books 1–12 and 14–24 (book 13 absent in dump)",
    "psycharis-journey": "without the prologue and the first eight chapters",
    "psycharis-gyges": "without two pages",
    "anninos-attic-days": "19 of 25 pieces",
    "theodoret-psalms": "Psalms 1–70 (Part 1), clean polytonic Unicode",
}

# Another division of the same book.
LEFT = {
    "makrygiannis-memoirs": re.compile(r"/\d+$"),
}
NAMES = ["Σημείωμα του συγγραφέα", "Πρόλογος", "Υπόθεσις", "Πίναξ", "Εισαγωγή", "Μελέτη εις τον Αμλέτον", "Προλεγόμενα", "Κατά το Μαθθαίο", "Κατά το Μάρκο",
         "Κατά το Λουκά", "Κατά τον Ιωάνη", "Πράξις Πρώτη", "Πράξις Δευτέρα", "Πράξις Τρίτη", "Πράξις Τετάρτη", "Πράξις Πέμπτη",
         "Πράξις πρώτη", "Πράξις δευτέρα", "Πράξις τρίτη", "Πράξις τέταρτη", "Πράξις πέμπτη"]
LAST = ["Επίλογος", "Σημειώσεις", "Ο μύθος του Αμλέτου", "Αποσπάσματα κριτικών"]


def numeral(letters: str) -> int:
    """`ΙΣΤ΄` is 16. Some have Latin letters."""
    raw = "".join(c for c in unicodedata.normalize("NFD", letters) if not unicodedata.combining(c))
    if raw.lower() == "ς":
        return 6
    letters = raw.upper().translate(str.maketrans("ABEZHIK", "ΑΒΕΖΗΙΚ")).replace("ΣΤ", "ϛ")
    values = dict(zip("ΑΒΓΔΕϛΖΗΘΙΚΛΜΝΞΟΠ", [*range(1, 10), *range(10, 90, 10)]))
    return sum(values[c] for c in letters if c in values)


def order(name: str, homer: bool) -> tuple:
    if homer:
        return (1, ALPHABET.index(plain(name)))
    if name in NAMES:
        return (0, NAMES.index(name))
    if name in LAST:
        return (2, LAST.index(name))
    if m := re.fullmatch(r"\d+", name):
        return (1, int(m[0]))
    if m := re.fullmatch(r"([ΑΒΓΔ])(\d+)", name):  # The parts and chapters of Makrygiannis.
        return (1, numeral(m[1]), int(m[2]))
    if m := re.fullmatch(r"(Επιστολή|Λόγος) ([^\W\d_]{1,5})[΄'’]?", name):
        return (1, 0 if m[1] == "Επιστολή" else 1, numeral(m[2]))
    if m := re.fullmatch(r"(?:Κεφάλαιο |Μέρος |Πράξις |ΣΚΗΝΗ |Βιβλίο )?([^\W\d_]{1,5})[΄'’]?(?:[ :.].*)?", name):
        return (1, numeral(m[1]))
    raise ValueError(name)


def plain(text: str) -> str:
    return "".join(c for c in unicodedata.normalize("NFD", text.lower()) if not unicodedata.combining(c)).replace("ς", "σ")


def beginnings(line: str) -> set[str]:
    """Of names and of words that did not change much since Homer."""
    words = [w for w in re.findall("[α-ω]+", plain(line)) if len(w) >= 4]
    return {w[:4] for w in words} | {w[:6] for w in words if len(w) >= 6}


def homer(folder: str, work: str) -> list[list[tuple[int, str]]]:
    with open(glob.glob(f"{folder}/{work}/*grc*.xml")[0], encoding="utf-8") as f:
        books = re.split(r'<div[^>]*subtype="[Bb]ook"[^>]*>', f.read())[1:]
    out = []
    for book in books:
        lines: list[tuple[int, str]] = []
        for m in re.finditer(r"<l\b([^>]*)>(.*?)</l>", book, re.S):
            n = re.search(r'\bn="(\d+)', m[1])
            lines.append((int(n[1]) if n else lines[-1][0] + 1, re.sub("<[^>]+>", "", m[2])))
        out.append(lines)
    return out


def numbers(greek: list[tuple[int, str]], lines: list[str]) -> list[int]:
    """The numbers of the Greek verses that the lines render."""
    known = dict(greek)
    greek = [(n, known.get(n, "")) for n in range(1, greek[-1][0] + 1)]  # Some editions leave verses out.
    ours, theirs = [beginnings(line) for line in lines], [beginnings(line) for _, line in greek]
    often = collections.Counter(b for s in ours for b in s) | collections.Counter(b for s in theirs for b in s)
    gap, wide = 20.0, 15
    best: dict[tuple[int, int], tuple[float, int]] = {(0, 0): (0.0, 0)}
    for i in range(len(lines) + 1):
        for j in range(max(0, i - wide), min(len(greek), i + wide) + 1):
            ways = [best[i, j]] if (i, j) in best else []
            if (i - 1, j - 1) in best:
                same = sum(math.log(len(greek) / often[b]) for b in sorted(ours[i - 1] & theirs[j - 1]))
                ways.append((best[i - 1, j - 1][0] + same, 1))
            if (i, j - 1) in best:
                ways.append((best[i, j - 1][0] - gap, 2))
            if (i - 1, j) in best:
                ways.append((best[i - 1, j][0] - gap, 3))
            if ways:
                best[i, j] = max(ways, key=lambda w: w[0])
    out, i, j = [0] * len(lines), len(lines), len(greek)
    while i or j:
        way = best[i, j][1]
        if way != 2:
            i -= 1
        if way != 3:
            j -= 1
        if way != 2:
            out[i] = greek[max(0, j if way == 1 else j - 1)][0]
    return out


# The page of the whole book, if it has names for the chapters or something else than their numbers.
FRONT = {
    "shakespeare-macbeth-vikelas": "Πρόσωπα",
    "shakespeare-romeo-vikelas": "Πρόσωπα",
    "moliere-gentilhomme-polemis": "Πρόσωπα",
    "polemis-king": "Πρόσωπα",
    "christomanos-doll": "Πρόλογος",
    "delta-basil": "Αφιέρωση",
    "delta-christ": "Αφιέρωση",
    **dict.fromkeys(["homer-odyssey-eftaliotis", "anninos-attic-days", "vizyinos-plotinus", "delta-homeland", "delta-tale"], "Περιεχόμενα"),
}


def main(folder: str, perseus: str = "") -> None:
    existing_path = os.path.join(HERE, "greek_wikisource.json")
    prior = {w["id"]: w for w in json.loads(open(existing_path, encoding="utf-8").read())["works"]} if os.path.exists(existing_path) else {}
    file = pq.ParquetFile(fetch(folder, "p0.parquet", DUMP.replace(".he/", ".el/").replace("0000%d-of-00003", "00000-of-00001")))
    rows = file.read(columns=["title", "text"]).to_pylist()
    at = {p["title"]: i for i, p in enumerate(rows)}
    works = []
    for slug, (book, author, title, kind, *translator) in WORKS.items():
        is_aligned_homer = slug in ("homer-iliad-polylas", "homer-odyssey-eftaliotis")
        use_alpha = is_aligned_homer or slug == "homer-iliad-pallis"
        if is_aligned_homer and not perseus and slug in prior:
            works.append(prior[slug])
            continue
        if "|" in book:
            pages = [(name, at[name]) for name in book.split("|")]
            page = "Συγγραφέας:" + {"Georgios Vizyinos": "Γεώργιος Βιζυηνός"}.get(author, "Αλέξανδρος Παπαδιαμάντης")
        else:
            parts = [name for name in at if name.startswith(book + "/") and not (slug in LEFT and LEFT[slug].search(name))]
            # The page of a book in parts has only a table of contents.
            pages = [(name, at[name]) for name in sorted(parts, key=lambda n: order(n[len(book) + 1:], use_alpha))] or [(book, at[book])]
            if slug in FRONT:
                pages.insert(0, (book, at[book]))
            page = book
        digest = hashlib.sha256()
        for name, row in pages:
            digest.update(f"{name}\n{rows[row]['text']}\n".encode())
        runs: list[list] = []
        original = homer(perseus, "tlg001" if title == "Iliad" else "tlg002") if is_aligned_homer else []
        i = 0
        for name, row in pages:
            part = name[len(book) + 1:] if "|" not in book else ""
            if len(pages) == 1:
                runs.append(["", row, 0, 1])
            elif name == book or part in NAMES + LAST and not part.startswith("Πράξις"):
                runs.append([part or FRONT[slug], row, 0, 1])
            else:
                chapter = re.fullmatch(r"([ΑΒΓΔ])\d+", part)  # `Β3`, book 2, chapter 3.
                known = chapter[1] if chapter else ""
                i = i + 1 if not runs or runs[-1][0] == known or not chapter else 1
                if original:
                    verses = [line for line in rows[row]["text"].split("\n") if line.strip()]
                    places = numbers(original[i - 1], verses)
                    absent = sorted({*range(1, original[i - 1][-1][0] + 1)} - {*places})
                    twice = [n + 1 for n in range(1, len(places)) if places[n] == places[n - 1]]
                    runs.append(["", row, i, 1, absent, twice])
                elif runs and runs[-1][2] and runs[-1][0] == known and runs[-1][1] + runs[-1][3] == row:
                    runs[-1][3] += 1
                else:
                    runs.append([known, row, i, 1])
        works.append({"id": slug, "author": author, "title": title, "kind": kind,
                      **({"lang": "grc"} if slug in GRC else {}),
                      "edition": EDITION.get(slug, ""), **({"translator": translator[0]} if translator else {}),
                      "page": page, "sha256": digest.hexdigest(),
                      "bytes": sum(len(rows[row]["text"].encode()) for _, row in pages), "parts": runs})
        print(slug, len(pages), "pages", works[-1]["bytes"] // 1000, "kB", " ; ".join(name[len(book) + 1:] for name, _ in pages)[:300])
        if original:
            print("  ", [(r[2], *r[4:]) for r in runs if any(r[4:])])
    with open(existing_path, "w", encoding="utf-8") as f:
        f.write('{"works": [\n' + ",\n".join(json.dumps(w, ensure_ascii=False) for w in works) + "\n]}\n")


if __name__ == "__main__":
    main(*sys.argv[1:3])
