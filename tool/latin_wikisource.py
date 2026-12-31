#!/usr/bin/env python3
"""Choose medieval and early modern Latin works from Wikimedia's dump of Latin Wikisource.

    python3 tool/latin_wikisource.py FOLDER

Writes tool/latin_wikisource.json. FOLDER keeps the dump (330 MB), as for tool/mishneh_torah_gaps.py. The app gets the pages by
their numbers in the dump from the interface of Hugging Face, and checks them by a digest.

A work is a page, or all the pages below it by the numbers in their names; ORDER has those that go by other names. The pages have
only their numbers: `3.12` is paragraph, or verse, 12 of page 3.
"""
from __future__ import annotations

import hashlib
import json
import os
import re
import sys

import pyarrow.parquet as pq

from mishneh_torah_gaps import DUMP, HERE, fetch

# id: page at Wikisource, author, title, kind.
WORKS = {
    # Ancient
    "servius-aeneid": ("In Vergilii Aeneidem commentarii", "Servius", "In Vergilii Aeneidem commentarii", "ancient"),
    "hyginus-fabulae": ("Genealogiarum liber", "Hyginus", "Fabulae", "ancient"),
    "anthimus-ciborum": ("De observatione ciborum", "Anthimus", "De observatione ciborum", "ancient"),
    "philoponus-de-anima": ("In De anima commentarium", "John Philoponus, translated by William of Moerbeke", "In Aristotelis De anima III commentarium", "philosophy"),
    # Philosophy
    "alexander-de-intellectu": ("De intellectu", "Alexander of Aphrodisias, translated by Gerard of Cremona", "De intellectu", "philosophy"),
    "alfarabi-de-intellectu": ("De intellectu et intellecto", "al-Fārābī, translated in the 12th century", "De intellectu et intellecto", "philosophy"),
    "abelard-de-intellectibus": ("Tractatus de intellectibus", "Peter Abelard", "Tractatus de intellectibus", "philosophy"),
    "grosseteste-de-sphaera": ("De sphaera", "Robert Grosseteste", "De sphaera", "science"),
    "grosseteste-de-impressionibus": ("De impressionibus aeris", "Robert Grosseteste", "De impressionibus aeris seu de prognosticatione", "science"),
    "grosseteste-de-motu": ("De motu supercaelestium", "Robert Grosseteste", "De motu supercaelestium", "science"),
    "albert-quindecim-problemata": ("De quindecim problematibus", "Albertus Magnus", "De quindecim problematibus", "philosophy"),
    "dante-quaestio": ("Quaestio de aqua et terra", "Dante", "Quaestio de aqua et terra", "science"),
    "ockham-summa-logicae": ("Summa logicae", "William of Ockham", "Summa logicae", "philosophy"),
    "cusanus-apologia": ("Apologia doctae ignorantiae", "Nicholas of Cusa", "Apologia doctae ignorantiae", "philosophy"),
    "cusanus-de-coniecturis": ("De coniecturis", "Nicholas of Cusa", "De coniecturis", "philosophy"),
    "cusanus-idiota-de-mente": ("Idiota de mente", "Nicholas of Cusa", "Idiota de mente", "philosophy"),
    "cusanus-de-possest": ("Trialogus de possest", "Nicholas of Cusa", "Trialogus de possest", "philosophy"),
    "cusanus-de-non-aliud": ("Directio speculantis, seu De non aliud", "Nicholas of Cusa", "Directio speculantis seu De non aliud", "philosophy"),
    "cusanus-de-apice-theoriae": ("De apice theoriae", "Nicholas of Cusa", "De apice theoriae", "philosophy"),
    "pico-conclusiones": ("Conclusiones sive Theses DCCCC", "Giovanni Pico della Mirandola", "Conclusiones DCCCC", "philosophy"),
    "cajetan-de-nominum-analogia": ("De nominum analogia", "Tommaso de Vio Cajetan", "De nominum analogia", "philosophy"),
    "bruno-de-magia": ("De Magia", "Giordano Bruno", "De magia", "philosophy"),
    "campanella-civitas-solis": ("Civitas solis", "Tommaso Campanella", "Civitas solis", "philosophy"),
    "bacon-nova-atlantis": ("Nova Atlantis", "Francis Bacon", "Nova Atlantis", "philosophy"),
    "grotius-mare-liberum": ("Mare liberum", "Hugo Grotius", "Mare liberum", "law"),
    "descartes-regulae": ("Regulae ad directionem ingenii", "René Descartes", "Regulae ad directionem ingenii", "philosophy"),
    "spinoza-de-intellectus-emendatione": ("Tractatus de intellectus emendatione, et de via qua optime in veram rerum cognitionem dirigitur", "Baruch Spinoza", "Tractatus de intellectus emendatione", "philosophy"),
    "spinoza-tractatus-politicus": ("Tractatus Politicus", "Baruch Spinoza", "Tractatus politicus", "philosophy"),
    "leibniz-confessio-philosophi": ("Confessio philosophi", "Gottfried Wilhelm Leibniz", "Confessio philosophi", "philosophy"),
    "jaures-de-primis-socialismi": ("De primis socialismi germanici lineamentis apud Lutherum, Kant, Fichte, Hegel", "Jean Jaurès", "De primis socialismi Germanici lineamentis apud Lutherum, Kant, Fichte, Hegel", "philosophy"),
    # History
    "dudo-normannia": ("De moribus et actis primorum Normannorum ducum", "Dudo of Saint-Quentin", "De moribus et actis primorum Normanniae ducum", "history"),
    "henry-historia-anglorum": ("Historia Anglorum", "Henry of Huntingdon", "Historia Anglorum", "history"),
    "geoffrey-historia-regum": ("Historia Regum Britanniae", "Geoffrey of Monmouth", "Historia regum Britanniae", "history"),
    "comestor-historia-scholastica": ("Historia Scholastica", "Peter Comestor", "Historia scholastica", "history"),
    "expugnatio-terrae-sanctae": ("Libellus de expugnatione Terrae Sanctae per Saladinum", "Unknown author", "Libellus de expugnatione Terrae Sanctae per Saladinum", "history"),
    "devizes-de-rebus-gestis": ("De rebus gestis Ricardi primi", "Richard of Devizes", "De rebus gestis Ricardi primi", "history"),
    "gesta-hungarorum": ("Gesta Hungarorum", "Anonymus, notary of King Béla", "Gesta Hungarorum", "history"),
    "sacconi-de-catharis": ("Summa de Catharis et Leonistis", "Rainerius Sacconi", "Summa de Catharis et Leonistis", "history"),
    "historia-dulcini": ("Historia fratris Dulcini heresiarche", "Unknown author", "Historia fratris Dulcini heresiarche", "history"),
    "informatio-marchie": ("Informatio super statu provincie Marchie Anconitane", "Jean de Perrer", "Informatio super statu provincie Marchie Anconitane", "history"),
    "dlugosz-banderia": ("Banderia Prutenorum", "Jan Długosz", "Banderia Prutenorum", "history"),
    "miechow-sarmatia": ("Tractatus de duabus Sarmatiis Europiana et Asiana et de contentis in eis", "Maciej of Miechów", "Tractatus de duabus Sarmatiis", "history"),
    "herberstein-moscovia": ("Rerum Moscoviticarum Commentarii", "Sigismund von Herberstein", "Rerum Moscoviticarum commentarii", "history"),
    "reicherstorffer-moldavia": ("Moldaviae quae olim Daciae pars chorographia", "Georg Reicherstorffer", "Moldaviae quae olim Daciae pars chorographia", "history"),
    "varenius-iaponia": ("Descriptio Regni Iaponiae", "Bernhard Varenius", "Descriptio regni Iaponiae", "history"),
    "cantemir-moldavia": ("Descriptio Moldaviae", "Dimitrie Cantemir", "Descriptio Moldaviae", "history"),
    "nestor-chronica": ("Nestoris Chronica", "Nestor, translated by Franz Miklosich", "Chronica Nestoris (to 1050)", "history"),
    "pax-westphalica": ("Instrumenta pacis Westphalicae", "The parties to the Peace of Westphalia", "Instrumenta pacis Westphalicae", "law"),
    "cardano-de-vita-propria": ("De vita propria", "Girolamo Cardano", "De vita propria", "history"),
    # Literature
    "navigatio-brendani": ("Navigatio Sancti Brendani Abbatis", "Unknown author", "Navigatio sancti Brendani abbatis", "literature"),
    "geoffrey-vita-merlini": ("Vita Merlini", "Geoffrey of Monmouth", "Vita Merlini", "poetry"),
    "paulinus-polla": ("De Paulino et Polla libellus", "Richard of Venosa", "De Paulino et Polla libellus", "poetry"),
    "historia-septem-sapientium": ("Historia Septem Sapientium", "Unknown author", "Historia septem sapientium", "literature"),
    "historia-de-septem-sapientibus": ("Historia de septem sapientibus", "Unknown author", "Historia de septem sapientibus", "literature"),
    "petrarch-africa": ("Africa", "Petrarch", "Africa", "poetry"),
    "petrarch-bucolicum-carmen": ("Bucolicum carmen (Petrarca)", "Petrarch", "Bucolicum carmen", "poetry"),
    "petrarch-epistolae-metricae": ("Epistolae metricae", "Petrarch", "Epistolae metricae", "poetry"),
    "petrarch-collatio-laureationis": ("Collatio laureationis", "Petrarch", "Collatio laureationis", "literature"),
    "petrarch-rerum-memorandarum": ("Rerum memorandarum libri", "Petrarch", "Rerum memorandarum libri", "literature"),
    "petrarch-secretum": ("De secreto conflictu curarum mearum", "Petrarch", "De secreto conflictu curarum mearum", "literature"),
    "petrarch-de-otio-religioso": ("De otio religioso", "Petrarch", "De otio religioso", "literature"),
    "petrarch-contra-quendam": ("Invectiva contra quendam magni status", "Petrarch", "Invectiva contra quendam magni status hominem", "literature"),
    "petrarch-collatio-iohanne": ("Collatio coram domino Iohanne, francorum rege", "Petrarch", "Collatio coram domino Iohanne, Francorum rege", "literature"),
    "petrarch-de-ignorantia": ("De suis ipsius et multorum ignorantia", "Petrarch", "De sui ipsius et multorum ignorantia", "literature"),
    "petrarch-posteritati": ("Posteritati", "Petrarch", "Posteritati", "literature"),
    "petrarch-contra-eum": ("Invectiva contra eum qui maledixit Italiam", "Petrarch", "Invectiva contra eum qui maledixit Italie", "literature"),
    "petrarch-de-gestis-cesaris": ("De gestis Cesaris", "Petrarch", "De gestis Cesaris", "literature"),
    "boccaccio-genealogia": ("De genealogiis deorum gentilium", "Giovanni Boccaccio", "Genealogie deorum gentilium", "literature"),
    "boccaccio-de-casibus": ("De casibus virorum illustrium", "Giovanni Boccaccio", "De casibus virorum illustrium", "literature"),
    "boccaccio-de-montibus": ("De montibus, silvis, fontibus, lacubus, fluminibus, stagnis seu paludis, et de nominibus maris", "Giovanni Boccaccio", "De montibus, silvis, fontibus, lacubus, fluminibus, stagnis seu paludibus et de nominibus maris", "literature"),
    "bruni-de-interpretatione": ("De interpretatione recta", "Leonardo Bruni", "De interpretatione recta", "literature"),
    "bruni-de-studiis": ("De studiis et litteris", "Leonardo Bruni", "De studiis et litteris", "literature"),
    "alberti-momus": ("Momus sive de principe", "Leon Battista Alberti", "Momus sive de principe", "literature"),
    "alberti-apologi": ("Apologi Centum", "Leon Battista Alberti", "Apologi centum", "literature"),
    "alberti-canis": ("Canis (Leon Battista Alberti)", "Leon Battista Alberti", "Canis", "literature"),
    "alberti-musca": ("Musca", "Leon Battista Alberti", "Musca", "literature"),
    "piccolomini-de-duobus-amantibus": ("De duobus amantibus historia", "Enea Silvio Piccolomini (Pius II)", "De duobus amantibus historia", "literature"),
    "piccolomini-chrysis": ("Chrysis", "Enea Silvio Piccolomini (Pius II)", "Chrysis", "literature"),
    "pontano-charon": ("Charon", "Giovanni Pontano", "Charon", "literature"),
    "pontano-parthenopeus": ("Parthenopeus", "Giovanni Pontano", "Parthenopeus", "poetry"),
    "pontano-hendecasyllabi": ("Hendecasyllaborum seu Baiarum libri duo", "Giovanni Pontano", "Hendecasyllaborum seu Baiarum libri duo", "poetry"),
    "pontano-de-amore-coniugali": ("De amore coniugali", "Giovanni Pontano", "De amore coniugali", "poetry"),
    "pontano-de-tumulis": ("De tumulis", "Giovanni Pontano", "De tumulis", "poetry"),
    "pontano-eridanus": ("Eridanus", "Giovanni Pontano", "Eridanus", "poetry"),
    "reuchlin-scaenica-progymnasmata": ("Scaenica progymnasmata", "Johannes Reuchlin", "Scaenica progymnasmata (Henno)", "poetry"),
    "epistolae-obscurorum-virorum": ("Epistolae obscurorum virorum", "Crotus Rubeanus, Ulrich von Hutten and others", "Epistolae obscurorum virorum (first part)", "literature"),
    "erasmus-iulius-exclusus": ("Dialogus, Iulius exclusus e coelis", "Erasmus (attributed)", "Iulius exclusus e coelis", "literature"),
    "erasmus-de-pronuntiatione": ("De recta latini graecique sermonis pronuntiatione 1643", "Erasmus", "De recta Latini Graecique sermonis pronuntiatione", "literature"),
    "hussovianus-de-bisonte": ("Carmen de statura feritate ac venatione bisontis", "Nicolaus Hussovianus", "Carmen de statura, feritate ac venatione bisontis", "poetry"),
    "folengo-zanitonella": ("Zanitonella", "Teofilo Folengo", "Zanitonella", "poetry"),
    "bidermann-cenodoxus": ("Cenodoxus", "Jakob Bidermann", "Cenodoxus", "poetry"),
    # Science
    "copernicus-monetae": ("Monetae cudendae ratio", "Nicolaus Copernicus", "Monetae cudendae ratio", "science"),
    "biel-de-monetis": ("Tractatus de potestate et utilitate monetarum", "Gabriel Biel", "Tractatus de potestate et utilitate monetarum", "law"),
    "telesio-de-coloribus": ("Libellus de coloribus", "Antonio Telesio", "Libellus de coloribus", "science"),
    "linnaeus-praeludia": ("Praeludia Sponsaliorum Plantarum", "Carl Linnaeus", "Praeludia sponsaliorum plantarum", "science"),
    # Philosophy, Reformation & Scripture (added 2026-12-29)
    "descartes-principia": ("Principia philosophiae", "René Descartes", "Principia philosophiae", "philosophy"),
    "abelard-ethica": ("Ethica seu scito teipsum", "Peter Abelard", "Ethica seu Scito teipsum", "philosophy"),
    "grosseteste-de-libero-arbitrio": ("De Libero Arbitrio (Grosseteste)", "Robert Grosseteste", "De libero arbitrio", "philosophy"),
    "valla-de-libero-arbitrio": ("De Libero Arbitrio (Valla)", "Lorenzo Valla", "De libero arbitrio", "philosophy"),
    "dante-de-monarchia": ("De monarchia", "Dante", "De monarchia", "philosophy"),
    "erasmus-moriae-encomium": ("Moriae encomium", "Erasmus", "Moriae encomium", "literature"),
    "melanchthon-confessio-augustana": ("Confessio Augustana", "Philipp Melanchthon", "Confessio Augustana (1530)", "religion"),
    "luther-catechismus-minor": ("Catechismus minor", "Martin Luther", "Catechismus minor (Enchiridion)", "religion"),
    "castellio-novum-testamentum": ("Biblia Sacra interprete Sebastiano Castellione", "Sebastian Castellio", "Novum Testamentum (tr. Castellio, 1551)", "religion"),
    "bridget-revelationes": ("Revelationes", "Bridget of Sweden", "Revelationes caelestes", "religion"),
    "polydore-vergil-anglica-historia": ("Anglica Historia", "Polydore Vergil", "Anglica Historia", "history"),
    # Scholastic Theology, Philosophy, Science & Law (added 2026-12-30; all verified PD editions)
    "abelard-theologia-scholarium": ("Theologia scholarium", "Peter Abelard", "Theologia scholarium", "religion"),
    "aquinas-compendium-theologiae": ("Compendium theologiae", "Thomas Aquinas", "Compendium theologiae", "religion"),
    "descartes-meditationes-at": ("Meditationes de prima philosophia (Adam et Tannery)", "René Descartes", "Meditationes de prima philosophia (Adam & Tannery)", "philosophy"),
    "kepler-somnium": ("Somnium seu opus posthumum de astronomia lunari", "Johannes Kepler", "Somnium seu opus posthumum de astronomia lunari (1634)", "science"),
    "pomponazzi-de-immortalitate": ("Tractatus de immortalitate animae", "Pietro Pomponazzi", "Tractatus de immortalitate animae (1516)", "philosophy"),
    "oresme-de-monetis": ("Tractatus de origine, natura iura et mutationibus monetarum", "Nicole Oresme", "Tractatus de origine, natura, iure et mutationibus monetarum", "law"),
    "justinian-codex": ("Codex Iustinianus", "Justinian I", "Codex Iustinianus", "law"),
    "justinian-institutiones": ("Imperatoris Iustiniani Institutiones", "Justinian I", "Institutiones Iustiniani", "law"),
    "gregory-ix-decretales": ("Libri V decretalium Gregorii IX", "Pope Gregory IX", "Decretales Gregorii IX (Liber Extra)", "law"),
}

# The page of the work itself has a preface besides the list of the others.
WITH_PREFACE = {"comestor-historia-scholastica", "boccaccio-de-casibus"}

# Pages to leave out: a table of contents with the numbers of printed pages.
LEFT = {"boccaccio-genealogia": "Index"}

# Canonical 27-book New Testament subset of Castellio's Latin Bible (complete NT; OT in dump is partial).
CASTELLIO_NT = [
    "Evangelium auctore Matthaeo", "Evangelium auctore Marco", "Evangelium auctore Luca", "Evangelium auctore Joanne",
    "Acta apostolorum", "Pauli epistola ad Romanos", "Pauli epistola I ad Corinthios", "Pauli epistola II ad Corinthios",
    "Pauli epistola ad Galatas", "Pauli epistola ad Ephesios", "Pauli epistola ad Philippenses",
    "Pauli epistola ad Colossenses", "Pauli epistola I ad Thessalonicenses", "Pauli epistola II ad Thessalonicenses",
    "Pauli epistola I ad Timotheum", "Pauli epistola II ad Timotheum", "Pauli epistola ad Titum",
    "Pauli epistola ad Philemonem", "Epistola ad Hebraeos", "Jacobi epistola", "Petri epistola I",
    "Petri epistola II", "Joannis epistola I", "Joannis epistola II", "Joannis epistola III",
    "Judae epistola", "Apocalypsis",
]

ORDER = {
    "comestor-historia-scholastica": ["Genesis", "Exodus", "Leviticus", "Numbers", "Deuteronomy", "Joshua", "Judges", "Ruth", "I Kings",
                                      "II Kings", "III Kings", "IV Kings", "Tobias", "Ezekiel", "Daniel", "Judith", "Esther", "I Machabees",
                                      "II Machabees", "Evangelists", "Acts"],
    "ockham-summa-logicae": ["Epistola", "Prologus", "Pars I :", "Pars II :", "Pars III - 1", "Pars III - 2", "Pars III - 3", "Pars III - 4"],
    "castellio-novum-testamentum": CASTELLIO_NT,
    "descartes-meditationes-at": ["Epistola", "Praefatio", "Synopsis", "Meditatio I", "Meditatio II", "Meditatio III",
                                  "Meditatio IV", "Meditatio V", "Meditatio VI"],
    "gregory-ix-decretales": ["bulla", "1", "2", "3", "4", "5"],
}
FIRST = ("epistula", "dedicatio", "prologus", "praefatio", "prohemium")

UNITS = {"prim": 1, "secund": 2, "terti": 3, "quart": 4, "quint": 5, "sext": 6, "septim": 7, "octav": 8, "non": 9, "decim": 10,
         "undecim": 11, "duodecim": 12}


def numbers(name: str) -> list[int]:
    """The numbers in the name of a page: figures, Roman figures or ordinals, of which `quartus decimus` is 14."""
    out = []
    for word in re.findall(r"\w+", name):
        ordinal = UNITS.get(re.sub(r"(us|um)$", "", word.lower()))
        if word.isdigit():
            out.append(int(word))
        elif re.fullmatch("[IVXL]+", word):
            value = [{"I": 1, "V": 5, "X": 10, "L": 50}[c] for c in word]
            out.append(sum(-a if a < b else a for a, b in zip(value, value[1:] + [0])))
        elif ordinal == 10 and out:
            out[-1] += 10
        elif ordinal:
            out.append(ordinal)
    return out


def main(folder: str) -> None:
    found: dict[str, list] = {slug: [] for slug in WORKS}
    names = {page: slug for slug, (page, *_) in WORKS.items()}
    before = 0
    for i in range(2):
        file = pq.ParquetFile(fetch(folder, f"p{i}.parquet", DUMP.replace(".he/", ".la/").replace("of-00003", "of-00002") % i))
        for group in range(file.num_row_groups):
            for row, page in enumerate(file.read_row_group(group, columns=["title", "text"]).to_pylist(), before):
                book, _, path = page["title"].partition("/")
                if slug := names.get(book):
                    found[slug].append((path, row, page["title"], page["text"]))
            before += file.metadata.row_group(group).num_rows
    works = []
    for slug, (page, author, title, kind) in WORKS.items():
        # The page of the work itself has only a list of the others.
        pages = [p for p in found[slug] if p[0] != LEFT.get(slug)]
        if slug == "castellio-novum-testamentum":
            allowed = set(CASTELLIO_NT)
            pages = [p for p in pages if p[0] in allowed]
        if len(pages) > 1:
            own = [p for p in pages if not p[0]]
            pages = [p for p in pages if p[0] or slug in WITH_PREFACE]
            if own and "-v" in sys.argv:
                print("   ", slug, "own page:", repr(own[0][3][:300]))

        def place(entry):
            name = entry[0]
            if not name:
                return (-1,)
            if slug in ORDER:
                return (next(i for i, start in enumerate(ORDER[slug]) if name.startswith(start)),)
            return (0 if name.lower().startswith(FIRST) else 2 if name == "Appendix" else 1), numbers(name)
        pages.sort(key=place)
        digest = hashlib.sha256()
        for _, _, name, text in pages:
            digest.update(f"{name}\n{text}\n".encode())
        runs: list[list] = []
        for i, (_, row, *_) in enumerate(pages, 1):
            if runs and runs[-1][1] + runs[-1][3] == row:
                runs[-1][3] += 1
            else:
                runs.append(["", row, i if len(pages) > 1 else None, 1])
        works.append({"id": slug, "author": author, "title": title, "kind": kind, "edition": "", "page": page,
                      "sha256": digest.hexdigest(), "bytes": sum(len(p[3].encode()) for p in pages), "parts": runs})
        print(slug, len(pages), "pages", works[-1]["bytes"] // 1000, "kB", " ; ".join(p[0][:24] for p in pages))
    with open(os.path.join(HERE, "latin_wikisource.json"), "w", encoding="utf-8") as f:
        f.write('{"works": [\n' + ",\n".join(json.dumps(w, ensure_ascii=False) for w in works) + "\n]}\n")
    print(len(works), "works,", sum(w["bytes"] for w in works) // 10**6, "MB")


if __name__ == "__main__":
    main(sys.argv[1])
