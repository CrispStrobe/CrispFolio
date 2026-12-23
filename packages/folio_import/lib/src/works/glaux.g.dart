// Made by tool/generate_works.py. Do not change by hand.

const rows = r'''
glaux.0012-001	grc	21385	Homerus	Ilias	GLAUx, after Perseus · 8th c. BC · syntax by hand: Perseus Ancient Greek Dependency Treebank	0012-001		GLAUx, Alek Keersmaekers, KU Leuven; Perseus Ancient Greek Dependency Treebank; text: Perseus, CC BY-SA 4.0
glaux.0012-002	grc	17220	Homerus	Odyssea	GLAUx, after Perseus · 8th c. BC · syntax by hand: Perseus Ancient Greek Dependency Treebank	0012-002		GLAUx, Alek Keersmaekers, KU Leuven; Perseus Ancient Greek Dependency Treebank; text: Perseus, CC BY-SA 4.0
glaux.0012-003	grc	4	Homerus	Epigrammata	GLAUx, after Perseus · 8th c. BC	0012-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0020-001	grc	1337	Hesiodus	Theogonia	GLAUx, after Perseus · 8th c. BC to 7th c. BC · syntax by hand: Perseus Ancient Greek Dependency Treebank	0020-001		GLAUx, Alek Keersmaekers, KU Leuven; Perseus Ancient Greek Dependency Treebank; text: Perseus, CC BY-SA 4.0
glaux.0020-002	grc	1147	Hesiodus	Opera et dies	GLAUx, after Perseus · 8th c. BC to 7th c. BC · syntax by hand: Perseus Ancient Greek Dependency Treebank	0020-002		GLAUx, Alek Keersmaekers, KU Leuven; Perseus Ancient Greek Dependency Treebank; text: Perseus, CC BY-SA 4.0
glaux.0020-003	grc	633	Hesiodus	Scutum	GLAUx, after Perseus · 8th c. BC to 7th c. BC · syntax by hand: Perseus Ancient Greek Dependency Treebank	0020-003		GLAUx, Alek Keersmaekers, KU Leuven; Perseus Ancient Greek Dependency Treebank; text: Perseus, CC BY-SA 4.0
glaux.0020-006	grc	6	Hesiodus	Fragmenta astronomica	GLAUx, after en.wikisource.org · 8th c. BC to 7th c. BC	0020-006		GLAUx, Alek Keersmaekers, KU Leuven; text: en.wikisource.org, CC BY-SA 3.0
glaux.0020-008	grc	1	Hesiodus	Fragmentum	GLAUx, after Perseus · 8th c. BC to 7th c. BC	0020-008		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0232-003	grc	4	Archilochus	Epigrammata	GLAUx, after Perseus · 7th c. BC	0232-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1296-001	grc	68	Cypria	Cypria	GLAUx, after First1K · 7th c. BC	1296-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.1444-001	grc	64	Ilias Parva	Ilias parva	GLAUx, after zenodo.org · 7th c. BC	1444-001		GLAUx, Alek Keersmaekers, KU Leuven; text: zenodo.org, CC BY 4.0
glaux.1445-001	grc	16	Iliu Persis	Iliu persis	GLAUx, after zenodo.org · 7th c. BC	1445-001		GLAUx, Alek Keersmaekers, KU Leuven; text: zenodo.org, CC BY 4.0
glaux.0013-001	grc	30	Hymni Homerici	Fragmenta hymni in Bacchum	GLAUx, after Perseus · 7th c. BC	0013-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-005	grc	395	Hymni Homerici	In Venerem	GLAUx, after Perseus · 7th c. BC	0013-005		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-009	grc	11	Hymni Homerici	In Dianam	GLAUx, after Perseus · 7th c. BC	0013-009		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0255-002	grc	3	Mimnermus	Epigramma	GLAUx, after Perseus · 7th c. BC	0255-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1737-001	grc	21	Titanomachia	Titanomachia	GLAUx, after zenodo.org · 7th c. BC	1737-001		GLAUx, Alek Keersmaekers, KU Leuven; text: zenodo.org, CC BY 4.0
glaux.0242-003	grc	16	Asius	Fragmenta epica	GLAUx, after zenodo.org · 7th c. BC to 6th c. BC	0242-003		GLAUx, Alek Keersmaekers, KU Leuven; text: zenodo.org, CC BY 4.0
glaux.1274-002	grc	12	Cleobulus	Epigrammata	GLAUx, after Perseus · 7th c. BC to 6th c. BC	1274-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1541-001	grc	6	Nostoi	Nostoi	GLAUx, after zenodo.org · 7th c. BC to 6th c. BC	1541-001		GLAUx, Alek Keersmaekers, KU Leuven; text: zenodo.org, CC BY 4.0
glaux.0013-006	grc	25	Hymni Homerici	In Venerem	GLAUx, after Perseus · 7th c. BC to 6th c. BC	0013-006		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-007	grc	84	Hymni Homerici	In Bacchum	GLAUx, after Perseus · 7th c. BC to 6th c. BC	0013-007		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-010	grc	8	Hymni Homerici	In Venerem	GLAUx, after Perseus · 7th c. BC to 6th c. BC	0013-010		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-011	grc	7	Hymni Homerici	In Minervam	GLAUx, after Perseus · 7th c. BC to 6th c. BC	0013-011		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-012	grc	6	Hymni Homerici	In Junonem	GLAUx, after Perseus · 7th c. BC to 6th c. BC	0013-012		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-013	grc	5	Hymni Homerici	In Cererem	GLAUx, after Perseus · 7th c. BC to 6th c. BC	0013-013		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-014	grc	8	Hymni Homerici	In matrem deorum	GLAUx, after Perseus · 7th c. BC to 6th c. BC	0013-014		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-016	grc	7	Hymni Homerici	In Aesculapium	GLAUx, after Perseus · 7th c. BC to 6th c. BC	0013-016		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-017	grc	6	Hymni Homerici	In Dioscuros	GLAUx, after Perseus · 7th c. BC to 6th c. BC	0013-017		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-021	grc	8	Hymni Homerici	In Apollinem	GLAUx, after Perseus · 7th c. BC to 6th c. BC	0013-021		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-022	grc	10	Hymni Homerici	In Neptunum	GLAUx, after Perseus · 7th c. BC to 6th c. BC	0013-022		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-023	grc	5	Hymni Homerici	In Jovem	GLAUx, after Perseus · 7th c. BC to 6th c. BC	0013-023		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-024	grc	6	Hymni Homerici	In Vestam	GLAUx, after Perseus · 7th c. BC to 6th c. BC	0013-024		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-025	grc	10	Hymni Homerici	In Musas et Apollinem	GLAUx, after Perseus · 7th c. BC to 6th c. BC	0013-025		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-026	grc	17	Hymni Homerici	In Bacchum	GLAUx, after Perseus · 7th c. BC to 6th c. BC	0013-026		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-027	grc	26	Hymni Homerici	In Dianam	GLAUx, after Perseus · 7th c. BC to 6th c. BC	0013-027		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-028	grc	23	Hymni Homerici	In Minervam	GLAUx, after Perseus · 7th c. BC to 6th c. BC	0013-028		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-029	grc	19	Hymni Homerici	In Vestam	GLAUx, after Perseus · 7th c. BC to 6th c. BC	0013-029		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-030	grc	26	Hymni Homerici	In Tellurem matrem omnium	GLAUx, after Perseus · 7th c. BC to 6th c. BC	0013-030		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1607-002	grc	15	Phoronis	Phoronis	GLAUx, after zenodo.org · 7th c. BC to 6th c. BC	1607-002		GLAUx, Alek Keersmaekers, KU Leuven; text: zenodo.org, CC BY 4.0
glaux.0288-001	grc	5	Pisander	Heraclea	GLAUx, after zenodo.org · 7th c. BC to 6th c. BC	0288-001		GLAUx, Alek Keersmaekers, KU Leuven; text: zenodo.org, CC BY 4.0
glaux.0288-003	grc	6	Pisander	Epigramma	GLAUx, after Perseus · 7th c. BC to 6th c. BC	0288-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0631-002	grc	1	Pittacus	Epigramma	GLAUx, after Perseus · 7th c. BC to 6th c. BC	0631-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0009-002	grc	14	Sappho	Epigrammata	GLAUx, after Perseus · 7th c. BC to 6th c. BC · syntax by hand: Pedalion Trees	0009-002		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: Perseus, CC BY-SA 4.0
glaux.0237-004	grc	75	Anacreon	Epigrammata	GLAUx, after Perseus · 6th c. BC	0237-004		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0622-001	grc	7	Cleobuli Epistula	Epistula	GLAUx, after Perseus · 6th c. BC	0622-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0245-002	grc	17	Demodocus	Epigrammata	GLAUx, after Perseus · 6th c. BC	0245-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0249-001	grc	3	Echembrotus	Fragmentum	GLAUx, after Perseus · 6th c. BC	0249-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1433-001	grc	1	Hipparchus	Fragmenta	GLAUx, after Perseus · 6th c. BC	1433-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-002	grc	651	Hymni Homerici	In Cererem	GLAUx, after Perseus · 6th c. BC · syntax by hand: Perseus Ancient Greek Dependency Treebank	0013-002		GLAUx, Alek Keersmaekers, KU Leuven; Perseus Ancient Greek Dependency Treebank; text: Perseus, CC BY-SA 4.0
glaux.0013-003	grc	741	Hymni Homerici	In Apollinem	GLAUx, after Perseus · 6th c. BC	0013-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-004	grc	789	Hymni Homerici	In Mercurium	GLAUx, after Perseus · 6th c. BC	0013-004		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-015	grc	12	Hymni Homerici	In Herculem	GLAUx, after Perseus · 6th c. BC	0013-015		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-018	grc	16	Hymni Homerici	In Mercurium	GLAUx, after Perseus · 6th c. BC	0013-018		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0366-001	grc	2	Lasus	Fragmentum	GLAUx, after Perseus · 6th c. BC	0366-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1241-002	grc	11	Carmen Naupactium	Carmen Naupactium	GLAUx, after zenodo.org · 6th c. BC	1241-002		GLAUx, Alek Keersmaekers, KU Leuven; text: zenodo.org, CC BY 4.0
glaux.0630-002	grc	4	Pherecydes	Fragmenta	GLAUx, after Perseus · 6th c. BC	0630-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1604-001	grc	43	Phocylides	Sententiae	GLAUx, after Perseus · 6th c. BC	1604-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1604-002	grc	6	Phocylides	Epigramma	GLAUx, after Perseus · 6th c. BC	1604-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0629-001	grc	20	Periander	Epistulae	GLAUx, after Perseus · 6th c. BC	0629-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0002-001	grc	1895	Theognis	Elegiae	GLAUx, after Perseus · 6th c. BC	0002-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0301-001	grc	12	Thespis	Fragmenta	GLAUx, after Perseus · 6th c. BC	0301-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0085-001	grc	983	Aeschylus	Supplices	GLAUx, after Perseus · 6th c. BC to 5th c. BC · syntax by hand: Perseus Ancient Greek Dependency Treebank	0085-001		GLAUx, Alek Keersmaekers, KU Leuven; Perseus Ancient Greek Dependency Treebank; text: Perseus, CC BY-SA 4.0
glaux.0085-002	grc	1032	Aeschylus	Persae	GLAUx, after Perseus · 6th c. BC to 5th c. BC · syntax by hand: Perseus Ancient Greek Dependency Treebank	0085-002		GLAUx, Alek Keersmaekers, KU Leuven; Perseus Ancient Greek Dependency Treebank; text: Perseus, CC BY-SA 4.0
glaux.0085-003	grc	1169	Aeschylus	Prometheus vinctus	GLAUx, after Perseus · 6th c. BC to 5th c. BC · syntax by hand: Perseus Ancient Greek Dependency Treebank	0085-003		GLAUx, Alek Keersmaekers, KU Leuven; Perseus Ancient Greek Dependency Treebank; text: Perseus, CC BY-SA 4.0
glaux.0085-004	grc	1025	Aeschylus	Septem contra Thebas	GLAUx, after Perseus · 6th c. BC to 5th c. BC · syntax by hand: Perseus Ancient Greek Dependency Treebank	0085-004		GLAUx, Alek Keersmaekers, KU Leuven; Perseus Ancient Greek Dependency Treebank; text: Perseus, CC BY-SA 4.0
glaux.0085-005	grc	1610	Aeschylus	Agamemnon	GLAUx, after Perseus · 6th c. BC to 5th c. BC · syntax by hand: Perseus Ancient Greek Dependency Treebank	0085-005		GLAUx, Alek Keersmaekers, KU Leuven; Perseus Ancient Greek Dependency Treebank; text: Perseus, CC BY-SA 4.0
glaux.0085-006	grc	1087	Aeschylus	Choephoroe	GLAUx, after Perseus · 6th c. BC to 5th c. BC · syntax by hand: Perseus Ancient Greek Dependency Treebank	0085-006		GLAUx, Alek Keersmaekers, KU Leuven; Perseus Ancient Greek Dependency Treebank; text: Perseus, CC BY-SA 4.0
glaux.0085-007	grc	1054	Aeschylus	Eumenides	GLAUx, after Perseus · 6th c. BC to 5th c. BC · syntax by hand: Perseus Ancient Greek Dependency Treebank	0085-007		GLAUx, Alek Keersmaekers, KU Leuven; Perseus Ancient Greek Dependency Treebank; text: Perseus, CC BY-SA 4.0
glaux.0085-010	grc	8	Aeschylus	Epigrammata	GLAUx, after Perseus · 6th c. BC to 5th c. BC	0085-010		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0258-001	grc	2	Pigres	Fragmentum	GLAUx, after Perseus · 6th c. BC to 5th c. BC	0258-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0033-001	grc	1133	Pindarus	Olympia	GLAUx, after Perseus · 6th c. BC to 5th c. BC	0033-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0033-002	grc	1461	Pindarus	Pythia	GLAUx, after Perseus · 6th c. BC to 5th c. BC	0033-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0033-003	grc	946	Pindarus	Nemea	GLAUx, after Perseus · 6th c. BC to 5th c. BC	0033-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0033-004	grc	561	Pindarus	Isthmia	GLAUx, after Perseus · 6th c. BC to 5th c. BC	0033-004		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1833-001	grc	25	Pratinas	Fragmenta	GLAUx, after Perseus · 6th c. BC to 5th c. BC	1833-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0632-005	grc	1	Pythagoras	Epigramma	GLAUx, after Perseus · 6th c. BC to 5th c. BC	0632-005		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0261-003	grc	311	Simonides	Epigrammata	GLAUx, after Perseus · 6th c. BC to 5th c. BC	0261-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0367-001	grc	1	Tynnichus	Fragmentum	GLAUx, after Perseus · 6th c. BC to 5th c. BC	0367-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0267-002	grc	70	Xenophanes	Fragmenta	GLAUx, after zenodo.org · 6th c. BC to 5th c. BC	0267-002		GLAUx, Alek Keersmaekers, KU Leuven; text: zenodo.org, CC BY 4.0
glaux.0267-003	grc	6	Xenophanes	Epigramma	GLAUx, after Perseus · 6th c. BC to 5th c. BC	0267-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0028-001	grc	332	Antiphon	In novercam	GLAUx, after Perseus · 5th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0028-001	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0028-002	grc	475	Antiphon	Tetralogia 1	GLAUx, after Perseus · 5th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0028-002	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0028-003	grc	408	Antiphon	Tetralogia 2	GLAUx, after Perseus · 5th c. BC	0028-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0028-004	grc	364	Antiphon	Tetralogia 3	GLAUx, after Perseus · 5th c. BC	0028-004		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0028-005	grc	1206	Antiphon	De caede Herodis	GLAUx, after Perseus · 5th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0028-005	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0028-006	grc	646	Antiphon	De choreuta	GLAUx, after Perseus · 5th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0028-006	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0199-001	grc	671	Bacchylides	Epinicia	GLAUx, after Perseus · 5th c. BC	0199-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0199-002	grc	237	Bacchylides	Dithyrambi	GLAUx, after Perseus · 5th c. BC	0199-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0199-009	grc	8	Bacchylides	Epigrammata	GLAUx, after Perseus · 5th c. BC	0199-009		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.2138-001	grc	5	Canticum Euripidis	Ex Orestis stasimo i	GLAUx, after First1K · 5th c. BC	2138-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.1342-002	grc	11	Empedocles	Epigramma	GLAUx, after Perseus · 5th c. BC	1342-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0006-001	grc	845	Euripides	Cyclops	GLAUx, after Perseus · 5th c. BC	0006-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0006-002	grc	1337	Euripides	Alcestis	GLAUx, after Perseus · 5th c. BC	0006-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0006-003	grc	1605	Euripides	Medea	GLAUx, after Perseus · 5th c. BC · syntax by hand: Pedalion Trees	0006-003		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: Perseus, CC BY-SA 4.0
glaux.0006-004	grc	1246	Euripides	Heraclidae	GLAUx, after Perseus · 5th c. BC	0006-004		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0006-005	grc	1657	Euripides	Hippolytus	GLAUx, after Perseus · 5th c. BC	0006-005		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0006-006	grc	1466	Euripides	Andromacha	GLAUx, after Perseus · 5th c. BC	0006-006		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0006-007	grc	1471	Euripides	Hecuba	GLAUx, after Perseus · 5th c. BC	0006-007		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0006-008	grc	1414	Euripides	Supplices	GLAUx, after Perseus · 5th c. BC	0006-008		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0006-009	grc	1589	Euripides	Hercules	GLAUx, after Perseus · 5th c. BC	0006-009		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0006-010	grc	1876	Euripides	Ion	GLAUx, after Perseus · 5th c. BC	0006-010		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0006-011	grc	1447	Euripides	Troiades	GLAUx, after Perseus · 5th c. BC	0006-011		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0006-012	grc	1556	Euripides	Electra	GLAUx, after Perseus · 5th c. BC	0006-012		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0006-013	grc	1691	Euripides	Iphigenia Taurica	GLAUx, after Perseus · 5th c. BC	0006-013		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0006-014	grc	1980	Euripides	Helena	GLAUx, after Perseus · 5th c. BC	0006-014		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0006-015	grc	1985	Euripides	Phoenisae	GLAUx, after Perseus · 5th c. BC	0006-015		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0006-016	grc	2038	Euripides	Orestes	GLAUx, after Perseus · 5th c. BC	0006-016		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0006-017	grc	1525	Euripides	Bacchae	GLAUx, after Perseus · 5th c. BC	0006-017		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0006-018	grc	1911	Euripides	Iphigenia Aulidensis	GLAUx, after Perseus · 5th c. BC	0006-018		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0006-019	grc	1090	Euripides	Rhesus	GLAUx, after Perseus · 5th c. BC	0006-019		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0006-031	grc	5	Euripides	Epigrammata	GLAUx, after Perseus · 5th c. BC	0006-031		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0016-001	grc	34624	Herodotus	Historiae	GLAUx, after Perseus · 5th c. BC · syntax by hand: PROIEL	0016-001	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; PROIEL; text: Perseus, CC BY-SA 4.0
glaux.0013-019	grc	65	Hymni Homerici	In Pana	GLAUx, after Perseus · 5th c. BC	0013-019		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-020	grc	10	Hymni Homerici	In Volcanum	GLAUx, after Perseus · 5th c. BC	0013-020		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-031	grc	25	Hymni Homerici	In Solem	GLAUx, after Perseus · 5th c. BC	0013-031		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-032	grc	25	Hymni Homerici	In Lunam	GLAUx, after Perseus · 5th c. BC	0013-032		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0013-033	grc	23	Hymni Homerici	In Dioscuros	GLAUx, after Perseus · 5th c. BC	0013-033		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1260-002	grc	2	Chersias	Fragmentum epicum	GLAUx, after Perseus · 5th c. BC	1260-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0011-001	grc	1475	Sophocles	Trachiniae	GLAUx, after Perseus · 5th c. BC · syntax by hand: Perseus Ancient Greek Dependency Treebank	0011-001		GLAUx, Alek Keersmaekers, KU Leuven; Perseus Ancient Greek Dependency Treebank; text: Perseus, CC BY-SA 4.0
glaux.0011-002	grc	1463	Sophocles	Antigone	GLAUx, after Perseus · 5th c. BC · syntax by hand: Perseus Ancient Greek Dependency Treebank	0011-002		GLAUx, Alek Keersmaekers, KU Leuven; Perseus Ancient Greek Dependency Treebank; text: Perseus, CC BY-SA 4.0
glaux.0011-003	grc	1584	Sophocles	Ajax	GLAUx, after Perseus · 5th c. BC · syntax by hand: Perseus Ancient Greek Dependency Treebank	0011-003		GLAUx, Alek Keersmaekers, KU Leuven; Perseus Ancient Greek Dependency Treebank; text: Perseus, CC BY-SA 4.0
glaux.0011-004	grc	1877	Sophocles	Oedipus tyrannus	GLAUx, after Perseus · 5th c. BC · syntax by hand: Perseus Ancient Greek Dependency Treebank	0011-004		GLAUx, Alek Keersmaekers, KU Leuven; Perseus Ancient Greek Dependency Treebank; text: Perseus, CC BY-SA 4.0
glaux.0011-005	grc	1753	Sophocles	Electra	GLAUx, after Perseus · 5th c. BC · syntax by hand: Perseus Ancient Greek Dependency Treebank	0011-005		GLAUx, Alek Keersmaekers, KU Leuven; Perseus Ancient Greek Dependency Treebank; text: Perseus, CC BY-SA 4.0
glaux.0011-006	grc	1803	Sophocles	Philoctetes	GLAUx, after Perseus · 5th c. BC	0011-006		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0011-007	grc	2112	Sophocles	Oedipus Coloneus	GLAUx, after Perseus · 5th c. BC	0011-007		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0011-008	grc	381	Sophocles	Fragmenta	GLAUx, after Perseus · 5th c. BC	0011-008		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0003-001	grc	27787	Thucydides	Historiae	GLAUx, after Perseus · 5th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0003-001	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0003-002	grc	6	Thucydides	Epigramma	GLAUx, after Perseus · 5th c. BC	0003-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0265-003	grc	2	Timocreon	Epigramma	GLAUx, after Perseus · 5th c. BC	0265-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0027-001	grc	1947	Andocides	De mysteriis	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0027-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0027-002	grc	364	Andocides	De reditu suo	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0027-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0027-003	grc	508	Andocides	De pace	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0027-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0027-004	grc	519	Andocides	In Alcibiadem	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0027-004		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0239-003	grc	8	Antimachus	Epigramma	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0239-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0591-001	grc	95	Antisthenes	Declamationes	GLAUx, after First1K · 5th c. BC to 4th c. BC	0591-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0591-002	grc	178	Antisthenes	Fragmenta varia	GLAUx, after First1K · 5th c. BC to 4th c. BC	0591-002		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0019-001	grc	1451	Aristophanes	Acharnenses	GLAUx, after Perseus · 5th c. BC to 4th c. BC · syntax by hand: Pedalion Trees	0019-001		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: Perseus, CC BY-SA 4.0
glaux.0019-002	grc	1771	Aristophanes	Equites	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0019-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0019-003	grc	1933	Aristophanes	Nubes	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0019-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0019-004	grc	1961	Aristophanes	Vespae	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0019-004		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0019-005	grc	1603	Aristophanes	Pax	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0019-005		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0019-006	grc	2128	Aristophanes	Aves	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0019-006		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0019-007	grc	1631	Aristophanes	Lysistrata	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0019-007		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0019-008	grc	1461	Aristophanes	Thesmophoriazusae	GLAUx, after Perseus · 5th c. BC to 4th c. BC · syntax by hand: Pedalion Trees	0019-008		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: Perseus, CC BY-SA 4.0
glaux.0019-009	grc	1862	Aristophanes	Ranae	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0019-009		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0019-010	grc	1529	Aristophanes	Ecclesiazusae	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0019-010		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0019-011	grc	1596	Aristophanes	Plutus	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0019-011		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0593-001	grc	247	Gorgias	Testimonium	GLAUx, after First1K · 5th c. BC to 4th c. BC	0593-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0593-002	grc	478	Gorgias	Testimonia	GLAUx, after First1K · 5th c. BC to 4th c. BC	0593-002		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-001	grc	1072	Hippocrates et Corpus Hippocraticum	De prisca medicina	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-002	grc	1429	Hippocrates et Corpus Hippocraticum	De aëre aquis et locis	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-002		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-003	grc	1004	Hippocrates et Corpus Hippocraticum	Prognosticon	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-003		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-004	grc	1179	Hippocrates et Corpus Hippocraticum	De diaeta in morbis acutis	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-004		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-005	grc	1064	Hippocrates et Corpus Hippocraticum	De diaeta acutorum	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-005		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-006	grc	8886	Hippocrates et Corpus Hippocraticum	De morbis popularibus	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-006		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-007	grc	960	Hippocrates et Corpus Hippocraticum	De capitis vulneribus	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-007		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-008	grc	465	Hippocrates et Corpus Hippocraticum	De officina medici	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-008		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-009	grc	2182	Hippocrates et Corpus Hippocraticum	De fracturis	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-009		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-010	grc	4162	Hippocrates et Corpus Hippocraticum	De articulis	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-010		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-011	grc	1039	Hippocrates et Corpus Hippocraticum	Vectiarius	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-011		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-012	grc	1466	Hippocrates et Corpus Hippocraticum	Aphorismi	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-012		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-013	grc	49	Hippocrates et Corpus Hippocraticum	Jusjurandum	GLAUx, after First1K · 5th c. BC to 4th c. BC · syntax by hand: Pedalion Trees	0627-013		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: First1K, CC BY-SA 4.0
glaux.0627-014	grc	65	Hippocrates et Corpus Hippocraticum	Lex	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-014		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-015	grc	490	Hippocrates et Corpus Hippocraticum	De humoribus	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-015		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-016	grc	1990	Hippocrates et Corpus Hippocraticum	Prorrheticon	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-016		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-017	grc	2509	Hippocrates et Corpus Hippocraticum	Coa praesagia	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-017		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-018	grc	518	Hippocrates et Corpus Hippocraticum	De arte	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-018		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-019	grc	734	Hippocrates et Corpus Hippocraticum	De natura hominis	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-019		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-020	grc	271	Hippocrates et Corpus Hippocraticum	De diaeta salubri	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-020		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-021	grc	545	Hippocrates et Corpus Hippocraticum	De flatibus	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-021		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-022	grc	308	Hippocrates et Corpus Hippocraticum	De humidorum usu	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-022		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-023	grc	6852	Hippocrates et Corpus Hippocraticum	De morbis i-iii	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-023		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-024a	grc	369	Hippocrates et Corpus Hippocraticum	De semine, de natura pueri, de morbis iv	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-024a		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-024b	grc	1370	Hippocrates et Corpus Hippocraticum	De semine, de natura pueri, de morbis iv	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-024b		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-025	grc	1441	Hippocrates et Corpus Hippocraticum	De affectionibus	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-025		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-026	grc	1649	Hippocrates et Corpus Hippocraticum	De locis in homine	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-026		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-027	grc	896	Hippocrates et Corpus Hippocraticum	De morbo sacro	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-027		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-028	grc	673	Hippocrates et Corpus Hippocraticum	De ulceribus	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-028		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-029	grc	179	Hippocrates et Corpus Hippocraticum	De haemorrhoidibus	GLAUx, after First1K · 5th c. BC to 4th c. BC · syntax by hand: Pedalion Trees	0627-029		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: First1K, CC BY-SA 4.0
glaux.0627-030	grc	306	Hippocrates et Corpus Hippocraticum	De fistulis	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-030		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-031	grc	3840	Hippocrates et Corpus Hippocraticum	De diaeta i-iv	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-031		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-032	grc	3150	Hippocrates et Corpus Hippocraticum	De affectionibus interioribus	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-032		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-033	grc	2397	Hippocrates et Corpus Hippocraticum	De natura muliebri	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-033		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-034	grc	310	Hippocrates et Corpus Hippocraticum	De septimestri partu	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-034		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-035	grc	145	Hippocrates et Corpus Hippocraticum	De octimestri partu	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-035		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-036	grc	9656	Hippocrates et Corpus Hippocraticum	De mulierum affectibus i-iii	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-036		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-037	grc	86	Hippocrates et Corpus Hippocraticum	De virginum morbis	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-037		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-038	grc	668	Hippocrates et Corpus Hippocraticum	De superfetatione	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-038		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-039	grc	92	Hippocrates et Corpus Hippocraticum	De exsectione foetus	GLAUx, after First1K · 5th c. BC to 4th c. BC · syntax by hand: Pedalion Trees	0627-039		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: First1K, CC BY-SA 4.0
glaux.0627-040	grc	48	Hippocrates et Corpus Hippocraticum	De anatome	GLAUx, after First1K · 5th c. BC to 4th c. BC · syntax by hand: Pedalion Trees	0627-040		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: First1K, CC BY-SA 4.0
glaux.0627-041	grc	74	Hippocrates et Corpus Hippocraticum	De dentitione	GLAUx, after First1K · 5th c. BC to 4th c. BC · syntax by hand: Pedalion Trees	0627-041		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: First1K, CC BY-SA 4.0
glaux.0627-042	grc	342	Hippocrates et Corpus Hippocraticum	De glandulis	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-042		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-043	grc	641	Hippocrates et Corpus Hippocraticum	De carnibus	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-043		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-045	grc	199	Hippocrates et Corpus Hippocraticum	De corde	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-045		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-046	grc	270	Hippocrates et Corpus Hippocraticum	De alimento	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-046		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-047	grc	155	Hippocrates et Corpus Hippocraticum	De visu	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-047		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-048	grc	624	Hippocrates et Corpus Hippocraticum	De ossium natura	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-048		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-049	grc	287	Hippocrates et Corpus Hippocraticum	De medico	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-049		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-050	grc	293	Hippocrates et Corpus Hippocraticum	De decente habitu	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-050		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-051	grc	260	Hippocrates et Corpus Hippocraticum	Praeceptiones	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-051		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-052	grc	386	Hippocrates et Corpus Hippocraticum	De judicationibus	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-052		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-053	grc	251	Hippocrates et Corpus Hippocraticum	De diebus judicatoriis	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-053		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0627-055	grc	2313	Hippocrates et Corpus Hippocraticum	Epistulae	GLAUx, after First1K · 5th c. BC to 4th c. BC	0627-055		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0017-001	grc	514	Isaeus	De Cleonymo	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0017-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0017-002	grc	525	Isaeus	De Menecle	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0017-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0017-003	grc	827	Isaeus	De Pyrrho	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0017-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0017-004	grc	344	Isaeus	De Nicostrato	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0017-004		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0017-005	grc	586	Isaeus	De Dicaeogene	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0017-005		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0017-006	grc	691	Isaeus	De Philoctemone	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0017-006		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0017-007	grc	534	Isaeus	De Apollodoro	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0017-007		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0017-008	grc	608	Isaeus	De Cirone	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0017-008		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0017-009	grc	432	Isaeus	De Astyphilo	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0017-009		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0017-010	grc	389	Isaeus	De Aristarcho	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0017-010		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0017-011	grc	689	Isaeus	De Hagnia	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0017-011		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0017-012	grc	178	Isaeus	Pro Euphileto	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0017-012		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-001	grc	211	Isocrates	In Euthynum	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-002	grc	670	Isocrates	In Callimachum	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-003	grc	207	Isocrates	In Lochitem	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-004	grc	535	Isocrates	De bigis	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-004		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-005	grc	635	Isocrates	Trapeziticus	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-005		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-006	grc	542	Isocrates	Aegineticus	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-006		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-007	grc	551	Isocrates	Ad Demonicum	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-007		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-008	grc	244	Isocrates	In sophistas	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-008		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-009	grc	682	Isocrates	Helenae encomium	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-009		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-010	grc	506	Isocrates	Busiris	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-010		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-011	grc	1988	Isocrates	Panegyricus	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-011		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-012	grc	590	Isocrates	Plataicus	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-012		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-013	grc	560	Isocrates	Ad Nicoclem	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-013		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-014	grc	693	Isocrates	Nicocles	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-014		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-015	grc	849	Isocrates	Evagoras	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-015		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-016	grc	1138	Isocrates	Archidamus	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-016		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-017	grc	1467	Isocrates	De pace	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-017		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-018	grc	848	Isocrates	Areopagiticus	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-018		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-019	grc	3254	Isocrates	Antidosis	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-019		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-020	grc	1621	Isocrates	Philippus	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-020		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-021	grc	2923	Isocrates	Panathenaicus	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-021		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-022	grc	109	Isocrates	Ad Dionysium	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-022		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-023	grc	164	Isocrates	Ad filios Jasonis	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-023		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-024	grc	211	Isocrates	Ad Archidamum	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-024		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-025	grc	123	Isocrates	Ad reges Mytilenaeos	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-025		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-026	grc	143	Isocrates	Ad Timotheum	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-026		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-027	grc	236	Isocrates	Ad Philippum	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-027		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-028	grc	53	Isocrates	Ad Alexandrum	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-028		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-029	grc	151	Isocrates	Ad Antipatrum	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0010-029		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0010-030	grc	77	Isocrates	Ad Philippum	GLAUx, after Perseus · 5th c. BC to 4th c. BC · syntax by hand: Pedalion Trees	0010-030		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: Perseus, CC BY-SA 4.0
glaux.0540-001	grc	467	Lysias	De caede Eratosthenis	GLAUx, after Perseus · 5th c. BC to 4th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0540-001	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0540-002	grc	759	Lysias	Epitaphius	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0540-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0540-003	grc	418	Lysias	Contra Simonem	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0540-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0540-004	grc	181	Lysias	Περὶ τραύματος ἐκ προνοίας ὑπὲρ οὗ καὶ πρὸς ὃν <ἄδηλον>	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0540-004		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0540-005	grc	52	Lysias	Pro Callia	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0540-005		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0540-006	grc	499	Lysias	In Andocidem	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0540-006		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0540-007	grc	388	Lysias	Areopagiticus	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0540-007		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0540-008	grc	199	Lysias	Κατηγορία πρὸς τοὺς συνουσιαστὰς κακολογιῶν	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0540-008		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0540-009	grc	167	Lysias	Pro milite	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0540-009		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0540-010	grc	290	Lysias	In Theomnestum 1	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0540-010		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0540-011	grc	107	Lysias	In Theomnestum 2	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0540-011		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0540-012	grc	925	Lysias	In Eratosthenem	GLAUx, after Perseus · 5th c. BC to 4th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0540-012	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0540-013	grc	924	Lysias	In Agoratum	GLAUx, after Perseus · 5th c. BC to 4th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0540-013	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0540-014	grc	457	Lysias	In Alcibiadem 1	GLAUx, after Perseus · 5th c. BC to 4th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0540-014	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0540-015	grc	113	Lysias	In Alcibiadem 2	GLAUx, after Perseus · 5th c. BC to 4th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0540-015	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0540-016	grc	217	Lysias	Pro Mantitheo	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0540-016		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0540-017	grc	111	Lysias	Πρὸς τὸ δημόσιον περὶ τῶν Ἐράτωνος χρημάτων	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0540-017		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0540-018	grc	252	Lysias	Περὶ τῆς δημεύσεως <τῶν> τοῦ Νικίου ἀδελφοῦ ἐπίλογος	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0540-018		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0540-019	grc	591	Lysias	Ὑπὲρ τῶν Ἀριστοφάνους χρημάτων, πρὸς τὸ δημόσιον	GLAUx, after Perseus · 5th c. BC to 4th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0540-019	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0540-020	grc	369	Lysias	Pro Polystrato	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0540-020		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0540-021	grc	246	Lysias	Ἀπολογία δωροδοκίας ἀπαράσημος	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0540-021		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0540-022	grc	217	Lysias	Κατὰ τῶν σιτοπωλῶν	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0540-022		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0540-023	grc	147	Lysias	In Pancleonem	GLAUx, after Perseus · 5th c. BC to 4th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0540-023	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0540-024	grc	275	Lysias	Ὑπὲρ τοῦ ἀδυνάτου	GLAUx, after Perseus · 5th c. BC to 4th c. BC · syntax by hand: Pedalion Trees	0540-024		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: Perseus, CC BY-SA 4.0
glaux.0540-025	grc	385	Lysias	Δήμου καταλύσεως ἀπολογία	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0540-025		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0540-026	grc	262	Lysias	Περὶ τῆς Εὐάνδρου δοκιμασίας	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0540-026		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0540-027	grc	144	Lysias	In Epicratem	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0540-027		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0540-028	grc	172	Lysias	In Ergoclem	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0540-028		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0540-029	grc	125	Lysias	In Philocratem	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0540-029		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0540-030	grc	355	Lysias	In Nicomachum	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0540-030		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0540-031	grc	341	Lysias	In Philonem	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0540-031		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0540-032	grc	323	Lysias	In Diogitonem	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0540-032		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0540-033	grc	81	Lysias	Olympiacus	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0540-033		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0540-034	grc	109	Lysias	Περὶ τοῦ μὴ καταλῦσαι τὴν πάτριον πολιτείαν Ἀθήνησι	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0540-034		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1567-001	grc	13	Parrhasius	Epigrammata	GLAUx, after Perseus · 5th c. BC to 4th c. BC	1567-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-001	grc	1015	Plato	Euthyphro	GLAUx, after Perseus · 5th c. BC to 4th c. BC · syntax by hand: Perseus Ancient Greek Dependency Treebank	0059-001		GLAUx, Alek Keersmaekers, KU Leuven; Perseus Ancient Greek Dependency Treebank; text: Perseus, CC BY-SA 4.0
glaux.0059-002	grc	1702	Plato	Apologia Socratis	GLAUx, after Perseus · 5th c. BC to 4th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0059-002	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0059-003	grc	821	Plato	Crito	GLAUx, after Perseus · 5th c. BC to 4th c. BC · syntax by hand: Pedalion Trees	0059-003		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: Perseus, CC BY-SA 4.0
glaux.0059-004	grc	4340	Plato	Phaedo	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-004		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-005	grc	3671	Plato	Cratylus	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-005		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-006	grc	4422	Plato	Theaetetus	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-006		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-007	grc	3135	Plato	Sophista	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-007		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-008	grc	3234	Plato	Politicus	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-008		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-009	grc	3054	Plato	Parmenides	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-009		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-010	grc	3441	Plato	Philebus	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-010		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-011	grc	3386	Plato	Symposium	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-011		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-012	grc	3193	Plato	Phaedrus	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-012		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-013	grc	2047	Plato	Alcibiades i	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-013		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-014	grc	816	Plato	Alcibiades ii	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-014		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-015	grc	440	Plato	Hipparchus	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-015		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-016	grc	478	Plato	Amatores	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-016		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-017	grc	689	Plato	Theages	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-017		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-018	grc	1661	Plato	Charmides	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-018		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-019	grc	1491	Plato	Laches	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-019		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-020	grc	1463	Plato	Lysis	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-020		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-021	grc	2598	Plato	Euthydemus	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-021		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-022	grc	3526	Plato	Protagoras	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-022		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-023	grc	5158	Plato	Gorgias	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-023		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-024	grc	1933	Plato	Meno	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-024		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-025	grc	1712	Plato	Hippias major	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-025		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-026	grc	827	Plato	Hippias minor	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-026		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-027	grc	755	Plato	Ion	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-027		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-028	grc	905	Plato	Menexenus	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-028		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-029	grc	303	Plato	Clitophon	GLAUx, after Perseus · 5th c. BC to 4th c. BC · syntax by hand: Pedalion Trees	0059-029		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: Perseus, CC BY-SA 4.0
glaux.0059-030	grc	17465	Plato	Respublica	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-030		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-031	grc	4424	Plato	Timaeus	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-031		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-032	grc	918	Plato	Critias	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-032		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-033	grc	557	Plato	Minos	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-033		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-034	grc	19513	Plato	Leges	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-034		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-035	grc	1195	Plato	Epinomis	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-035		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-036	grc	3215	Plato	Epistulae	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0059-036		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0497-005	grc	16	Plato Comicus	Epigramma	GLAUx, after el.wikisource.org · 5th c. BC to 4th c. BC	0497-005		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0032-001	grc	12483	Xenophon	Hellenica	GLAUx, after Perseus · 5th c. BC to 4th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0032-001	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0032-002	grc	6969	Xenophon	Memorabilia	GLAUx, after Perseus · 5th c. BC to 4th c. BC · syntax by hand: Pedalion Trees	0032-002		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: Perseus, CC BY-SA 4.0
glaux.0032-003	grc	3455	Xenophon	Oeconomicus	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0032-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0032-004	grc	1850	Xenophon	Symposium	GLAUx, after Perseus · 5th c. BC to 4th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0032-004	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0032-005	grc	376	Xenophon	Apologia Socratis	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0032-005		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0032-006	grc	10758	Xenophon	Anabasis	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0032-006		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0032-007	grc	15128	Xenophon	Cyropaedia	GLAUx, after Perseus · 5th c. BC to 4th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0032-007	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0032-008	grc	1126	Xenophon	Hiero	GLAUx, after Perseus · 5th c. BC to 4th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0032-008	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0032-009	grc	1369	Xenophon	Agesilaus	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0032-009		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0032-010	grc	922	Xenophon	De republica Lacedaemoniorum	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0032-010		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0032-011	grc	713	Xenophon	De vectigalibus	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0032-011		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0032-012	grc	1065	Xenophon	Hipparchicus	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0032-012		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0032-013	grc	1298	Xenophon	De re equestri	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0032-013		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0032-014	grc	1763	Xenophon	Cynegeticus	GLAUx, after Perseus · 5th c. BC to 4th c. BC	0032-014		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0058-001	grc	2590	Aeneas	Poliorcetica	GLAUx, after Perseus · 4th c. BC · syntax by hand: Pedalion Trees	0058-001		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: Perseus, CC BY-SA 4.0
glaux.0026-001	grc	2626	Aeschines	In Timarchum	GLAUx, after Perseus · 4th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0026-001	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0026-002	grc	2366	Aeschines	De falsa legatione	GLAUx, after Perseus · 4th c. BC	0026-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0026-003	grc	3560	Aeschines	In Ctesiphontem	GLAUx, after Perseus · 4th c. BC	0026-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0026-004	grc	811	Aeschines	Epistulae	GLAUx, after el.wikisource.org · 4th c. BC	0026-004		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0679-001	grc	12	Aeschrion	Epigramma	GLAUx, after Perseus · 4th c. BC	0679-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0227-001	grc	42	Anonymi Curetum Hymnus	Hymnus Curetum	GLAUx, after Wikipedia · 4th c. BC	0227-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Wikipedia, CC BY-SA 4.0
glaux.0086-001	grc	11506	Aristoteles et Corpus Aristotelicum	Analytica priora et posteriora	GLAUx, after First1K · 4th c. BC	0086-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0086-002	grc	3995	Aristoteles et Corpus Aristotelicum	De anima	GLAUx, after First1K · 4th c. BC	0086-002		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0086-003	grc	3118	Aristoteles et Corpus Aristotelicum	Ἀθηναίων πολιτεία	GLAUx, after Perseus · 4th c. BC	0086-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0086-005	grc	5634	Aristoteles et Corpus Aristotelicum	De caelo	GLAUx, after el.wikisource.org · 4th c. BC	0086-005		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0086-006	grc	1951	Aristoteles et Corpus Aristotelicum	Categoriae	GLAUx, after First1K · 4th c. BC	0086-006		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0086-007	grc	929	Aristoteles et Corpus Aristotelicum	De coloribus	GLAUx, after el.wikisource.org · 4th c. BC	0086-007		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0086-008	grc	225	Aristoteles et Corpus Aristotelicum	De divinatione per somnum	GLAUx, after First1K · 4th c. BC	0086-008		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0086-009	grc	5060	Aristoteles et Corpus Aristotelicum	Ethica Eudemia	GLAUx, after Perseus · 4th c. BC	0086-009		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0086-010	grc	10833	Aristoteles et Corpus Aristotelicum	Ethica Nicomachea	GLAUx, after Perseus · 4th c. BC	0086-010		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0086-011	grc	147	Aristoteles et Corpus Aristotelicum	Epistulae	GLAUx, after el.wikisource.org · 4th c. BC	0086-011		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0086-012	grc	9282	Aristoteles et Corpus Aristotelicum	De generatione animalium	GLAUx, after el.wikisource.org · 4th c. BC	0086-012		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0086-013	grc	3174	Aristoteles et Corpus Aristotelicum	De generatione et corruptione	GLAUx, after First1K · 4th c. BC	0086-013		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0086-014	grc	17896	Aristoteles et Corpus Aristotelicum	Historia animalium	GLAUx, after First1K · 4th c. BC	0086-014		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0086-015	grc	777	Aristoteles et Corpus Aristotelicum	De incessu animalium	GLAUx, after First1K · 4th c. BC	0086-015		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0086-016	grc	458	Aristoteles et Corpus Aristotelicum	De insomniis	GLAUx, after First1K · 4th c. BC	0086-016		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0086-017	grc	1192	Aristoteles et Corpus Aristotelicum	De interpretatione	GLAUx, after First1K · 4th c. BC	0086-017		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0086-018	grc	344	Aristoteles et Corpus Aristotelicum	De juventute et senectute et De vita et morte	GLAUx, after First1K · 4th c. BC	0086-018		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0086-020	grc	340	Aristoteles et Corpus Aristotelicum	De longitudine et brevitate vitae	GLAUx, after First1K · 4th c. BC	0086-020		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0086-021	grc	1184	Aristoteles et Corpus Aristotelicum	De motu animalium	GLAUx, after First1K · 4th c. BC	0086-021		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0086-022	grc	4454	Aristoteles et Corpus Aristotelicum	Magna moralia	GLAUx, after el.wikisource.org · 4th c. BC	0086-022		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0086-023	grc	1594	Aristoteles et Corpus Aristotelicum	Mechanica	GLAUx, after el.wikisource.org · 4th c. BC	0086-023		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0086-024	grc	483	Aristoteles et Corpus Aristotelicum	De memoria et reminiscentia	GLAUx, after First1K · 4th c. BC	0086-024		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0086-025	grc	15026	Aristoteles et Corpus Aristotelicum	Metaphysica	GLAUx, after Perseus · 4th c. BC	0086-025		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0086-026	grc	6366	Aristoteles et Corpus Aristotelicum	Meteorologica	GLAUx, after First1K · 4th c. BC	0086-026		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0086-028	grc	1209	Aristoteles et Corpus Aristotelicum	De mundo	GLAUx, after el.wikisource.org · 4th c. BC	0086-028		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0086-029	grc	1179	Aristoteles et Corpus Aristotelicum	Oeconomica	GLAUx, after Perseus · 4th c. BC	0086-029		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0086-030	grc	7232	Aristoteles et Corpus Aristotelicum	De partibus animalium	GLAUx, after el.wikisource.org · 4th c. BC	0086-030		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0086-031	grc	10636	Aristoteles et Corpus Aristotelicum	Physica	GLAUx, after el.wikisource.org · 4th c. BC	0086-031		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0086-032	grc	1122	Aristoteles et Corpus Aristotelicum	Physiognomonica	GLAUx, after el.wikisource.org · 4th c. BC	0086-032		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0086-033	grc	1135	Aristoteles et Corpus Aristotelicum	Protrepticus	GLAUx, after el.wikisource.org · 4th c. BC	0086-033		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0086-034	grc	1942	Aristoteles et Corpus Aristotelicum	Poetica	GLAUx, after First1K · 4th c. BC	0086-034		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0086-035	grc	12317	Aristoteles et Corpus Aristotelicum	Politica	GLAUx, after Perseus · 4th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0086-035	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0086-036	grc	14037	Aristoteles et Corpus Aristotelicum	Problemata	GLAUx, after el.wikisource.org · 4th c. BC	0086-036		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0086-037	grc	1152	Aristoteles et Corpus Aristotelicum	De respiratione	GLAUx, after First1K · 4th c. BC	0086-037		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0086-038	grc	8394	Aristoteles et Corpus Aristotelicum	Rhetorica	GLAUx, after Perseus · 4th c. BC	0086-038		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0086-040	grc	2705	Aristoteles et Corpus Aristotelicum	Sophistici elenchi	GLAUx, after First1K · 4th c. BC	0086-040		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0086-041	grc	1488	Aristoteles et Corpus Aristotelicum	De sensu et sensibilibus	GLAUx, after First1K · 4th c. BC	0086-041		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0086-042	grc	567	Aristoteles et Corpus Aristotelicum	De somno et vigilia	GLAUx, after First1K · 4th c. BC	0086-042		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0086-043	grc	667	Aristoteles et Corpus Aristotelicum	De spiritu	GLAUx, after First1K · 4th c. BC	0086-043		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0086-044	grc	8356	Aristoteles et Corpus Aristotelicum	Topica	GLAUx, after First1K · 4th c. BC	0086-044		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0086-045	grc	287	Aristoteles et Corpus Aristotelicum	De virtutibus et vitiis	GLAUx, after Perseus · 4th c. BC	0086-045		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0086-047	grc	962	Aristoteles et Corpus Aristotelicum	De Xenophane, de Zenone, de Gorgia	GLAUx, after el.wikisource.org · 4th c. BC	0086-047		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0086-048	grc	346	Aristoteles et Corpus Aristotelicum	Divisiones Aristoteleae	GLAUx, after el.wikisource.org · 4th c. BC	0086-048		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0086-052	grc	460	Aristoteles et Corpus Aristotelicum	De anima	GLAUx, after el.wikisource.org · 4th c. BC	0086-052		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0086-054	grc	433	Aristoteles et Corpus Aristotelicum	Physicorum libri septimi textus alter	GLAUx, after First1K · 4th c. BC	0086-054		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.1210-001	grc	731	Autolycus	De sphaera quae movetur	GLAUx, after First1K · 4th c. BC	1210-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.1210-002	grc	1876	Autolycus	De ortibus et occasibus	GLAUx, after First1K · 4th c. BC	1210-002		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0535-001	grc	377	Demades	Fragmenta	GLAUx, after Perseus · 4th c. BC	0535-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-001	grc	356	Demosthenes	Olynthiaca 1	GLAUx, after Perseus · 4th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0014-001	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0014-002	grc	394	Demosthenes	Olynthiaca 2	GLAUx, after Perseus · 4th c. BC	0014-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-003	grc	458	Demosthenes	Olynthiaca 3	GLAUx, after Perseus · 4th c. BC	0014-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-004	grc	642	Demosthenes	Philippica 1	GLAUx, after Perseus · 4th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0014-004	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0014-005	grc	283	Demosthenes	De pace	GLAUx, after Perseus · 4th c. BC	0014-005		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-006	grc	392	Demosthenes	Philippica 2	GLAUx, after Perseus · 4th c. BC	0014-006		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-007	grc	473	Demosthenes	De Halonneso	GLAUx, after Perseus · 4th c. BC	0014-007		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-008	grc	829	Demosthenes	De Chersoneso	GLAUx, after Perseus · 4th c. BC	0014-008		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-009	grc	834	Demosthenes	Philippica 3	GLAUx, after Perseus · 4th c. BC	0014-009		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-010	grc	861	Demosthenes	Philippica 4	GLAUx, after Perseus · 4th c. BC	0014-010		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-011	grc	245	Demosthenes	In epistulam Philippi	GLAUx, after Perseus · 4th c. BC	0014-011		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-012	grc	265	Demosthenes	[Philippi] epistula	GLAUx, after Perseus · 4th c. BC	0014-012		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-013	grc	450	Demosthenes	Περὶ συντάξεως	GLAUx, after Perseus · 4th c. BC	0014-013		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-014	grc	496	Demosthenes	Περὶ τῶν συμμοριῶν	GLAUx, after Perseus · 4th c. BC	0014-014		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-015	grc	422	Demosthenes	De Rhodiorum libertate	GLAUx, after Perseus · 4th c. BC	0014-015		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-016	grc	358	Demosthenes	Pro Megalopolitanis	GLAUx, after Perseus · 4th c. BC	0014-016		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-017	grc	339	Demosthenes	Περὶ τῶν πρὸς Ἀλέξανδρον συνθηκῶν	GLAUx, after Perseus · 4th c. BC	0014-017		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-018	grc	4313	Demosthenes	De corona	GLAUx, after Perseus · 4th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0014-018	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0014-019	grc	4505	Demosthenes	De falsa legatione	GLAUx, after Perseus · 4th c. BC	0014-019		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-020	grc	2194	Demosthenes	Adversus Leptinem	GLAUx, after Perseus · 4th c. BC	0014-020		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-021	grc	3069	Demosthenes	In Midiam	GLAUx, after Perseus · 4th c. BC	0014-021		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-022	grc	1090	Demosthenes	Adversus Androtionem	GLAUx, after Perseus · 4th c. BC	0014-022		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-023	grc	2999	Demosthenes	In Aristocratem	GLAUx, after Perseus · 4th c. BC	0014-023		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-024	grc	2831	Demosthenes	In Timocratem	GLAUx, after Perseus · 4th c. BC	0014-024		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-025	grc	1303	Demosthenes	In Aristogitonem 1	GLAUx, after Perseus · 4th c. BC	0014-025		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-026	grc	316	Demosthenes	In Aristogitonem 2	GLAUx, after Perseus · 4th c. BC	0014-026		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-027	grc	873	Demosthenes	In Aphobum 1	GLAUx, after Perseus · 4th c. BC	0014-027		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-028	grc	293	Demosthenes	In Aphobum 2	GLAUx, after Perseus · 4th c. BC	0014-028		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-029	grc	747	Demosthenes	Contra Aphobum	GLAUx, after Perseus · 4th c. BC	0014-029		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-030	grc	448	Demosthenes	Contra Onetorem 1	GLAUx, after Perseus · 4th c. BC	0014-030		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-031	grc	184	Demosthenes	Contra Onetorem 2	GLAUx, after Perseus · 4th c. BC	0014-031		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-032	grc	375	Demosthenes	Contra Zenothemin	GLAUx, after Perseus · 4th c. BC	0014-032		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-033	grc	480	Demosthenes	Contra Apatourium	GLAUx, after Perseus · 4th c. BC	0014-033		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-034	grc	623	Demosthenes	Contra Phormionem	GLAUx, after Perseus · 4th c. BC	0014-034		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-035	grc	692	Demosthenes	Contra Lacritum	GLAUx, after Perseus · 4th c. BC	0014-035		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-036	grc	761	Demosthenes	Pro Phormione	GLAUx, after Perseus · 4th c. BC	0014-036		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-037	grc	739	Demosthenes	Contra Pantaenetum	GLAUx, after Perseus · 4th c. BC	0014-037		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-038	grc	356	Demosthenes	Contra Nausimachum et Xenopeithea	GLAUx, after Perseus · 4th c. BC	0014-038		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-039	grc	543	Demosthenes	Contra Boeotum 1	GLAUx, after Perseus · 4th c. BC	0014-039		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-040	grc	743	Demosthenes	Contra Boeotum 2	GLAUx, after Perseus · 4th c. BC	0014-040		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-041	grc	380	Demosthenes	Contra Spudiam	GLAUx, after Perseus · 4th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0014-041	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0014-042	grc	429	Demosthenes	Contra Phaenippum	GLAUx, after Perseus · 4th c. BC	0014-042		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-043	grc	1204	Demosthenes	Contra Macartatum	GLAUx, after Perseus · 4th c. BC	0014-043		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-044	grc	800	Demosthenes	Contra Leocharem	GLAUx, after Perseus · 4th c. BC	0014-044		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-045	grc	1117	Demosthenes	In Stephanum 1	GLAUx, after Perseus · 4th c. BC	0014-045		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-046	grc	355	Demosthenes	In Stephanum 2	GLAUx, after Perseus · 4th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0014-046	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0014-047	grc	1022	Demosthenes	In Evergum et Mnesibulum	GLAUx, after Perseus · 4th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0014-047	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0014-048	grc	671	Demosthenes	In Olympiodorum	GLAUx, after Perseus · 4th c. BC	0014-048		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-049	grc	820	Demosthenes	Contra Timotheum	GLAUx, after Perseus · 4th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0014-049	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0014-050	grc	876	Demosthenes	Contra Polyclem	GLAUx, after Perseus · 4th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0014-050	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0014-051	grc	258	Demosthenes	De corona trierarchiae	GLAUx, after Perseus · 4th c. BC	0014-051		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-052	grc	410	Demosthenes	Contra Callippum	GLAUx, after Perseus · 4th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0014-052	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0014-053	grc	386	Demosthenes	Contra Nicostratum	GLAUx, after Perseus · 4th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0014-053	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0014-054	grc	614	Demosthenes	In Cononem	GLAUx, after Perseus · 4th c. BC	0014-054		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-055	grc	410	Demosthenes	Contra Calliclem	GLAUx, after Perseus · 4th c. BC	0014-055		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-056	grc	635	Demosthenes	In Dionysodorum	GLAUx, after Perseus · 4th c. BC	0014-056		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-057	grc	891	Demosthenes	Contra Eubulidem	GLAUx, after Perseus · 4th c. BC	0014-057		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-058	grc	895	Demosthenes	In Theocrinem	GLAUx, after Perseus · 4th c. BC	0014-058		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-059	grc	1728	Demosthenes	In Neaeram	GLAUx, after Perseus · 4th c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0014-059	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0014-060	grc	476	Demosthenes	Epitaphius	GLAUx, after Perseus · 4th c. BC	0014-060		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-061	grc	682	Demosthenes	Eroticus	GLAUx, after Perseus · 4th c. BC	0014-061		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-062	grc	1840	Demosthenes	Exordia	GLAUx, after Perseus · 4th c. BC	0014-062		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0014-063	grc	1165	Demosthenes	Epistulae	GLAUx, after Perseus · 4th c. BC	0014-063		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1355-002	grc	28	Erinna	Epigrammata	GLAUx, after Perseus · 4th c. BC	1355-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0030-001	grc	264	Hyperides	In Demosthenem	GLAUx, after Perseus · 4th c. BC	0030-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0030-002	grc	173	Hyperides	Pro Lycophrone	GLAUx, after Perseus · 4th c. BC	0030-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0030-003	grc	447	Hyperides	Pro Euxenippo	GLAUx, after Perseus · 4th c. BC	0030-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0030-004	grc	503	Hyperides	In Philippidem	GLAUx, after Perseus · 4th c. BC	0030-004		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0030-005	grc	409	Hyperides	In Athenogenem	GLAUx, after Perseus · 4th c. BC	0030-005		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0030-006	grc	383	Hyperides	Epitaphius	GLAUx, after Perseus · 4th c. BC	0030-006		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0034-001	grc	2049	Lycurgus	Oratio in Leocratem	GLAUx, after Perseus · 4th c. BC	0034-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1553-001	grc	1422	Palaephatus	De incredibilibus	GLAUx, after el.wikisource.org · 4th c. BC	1553-001		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0064-001	grc	122	Periplus Hannonis	Periplus Hannonis	GLAUx, after First1K · 4th c. BC · syntax by hand: Pedalion Trees	0064-001		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: First1K, CC BY-SA 4.0
glaux.1692-004	grc	3	Speusippus	Epigramma	GLAUx, after Perseus · 4th c. BC	1692-004		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0336-003	grc	11	Crates	Epigrammata	GLAUx, after Perseus · 4th c. BC to 3rd c. BC	0336-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0216-002	grc	19	Alexander	Epigrammata	GLAUx, after Perseus · 4th c. BC to 3rd c. BC	0216-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0653-001	grc	1488	Aratus	Phaenomena	GLAUx, after Perseus · 4th c. BC to 3rd c. BC	0653-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0653-002	grc	10	Aratus	Fragmentum	GLAUx, after Perseus · 4th c. BC to 3rd c. BC	0653-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1181-001	grc	1304	Aristarchus	De magnitudinibus et distantiis solis et lunae	GLAUx, after First1K · 4th c. BC to 3rd c. BC	1181-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0533-003	grc	400	Callimachus	Epigrammata	GLAUx, after Perseus · 4th c. BC to 3rd c. BC	0533-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0533-004	grc	412	Callimachus	Epigrammata	GLAUx, after Perseus · 4th c. BC to 3rd c. BC	0533-004		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0533-006	grc	820	Callimachus	Aetia	GLAUx, after dcc.dickinson.edu · 4th c. BC to 3rd c. BC	0533-006		GLAUx, Alek Keersmaekers, KU Leuven; text: dcc.dickinson.edu, CC BY-SA 4.0
glaux.0533-015	grc	140	Callimachus	In Jovem	GLAUx, after Perseus · 4th c. BC to 3rd c. BC	0533-015		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0533-016	grc	156	Callimachus	In Apollinem	GLAUx, after Perseus · 4th c. BC to 3rd c. BC	0533-016		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0533-017	grc	362	Callimachus	In Dianam	GLAUx, after Perseus · 4th c. BC to 3rd c. BC	0533-017		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0533-018	grc	424	Callimachus	In Delum	GLAUx, after Perseus · 4th c. BC to 3rd c. BC	0533-018		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0533-019	grc	182	Callimachus	In lavacrum Palladis	GLAUx, after Perseus · 4th c. BC to 3rd c. BC	0533-019		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0533-020	grc	196	Callimachus	In Cererem	GLAUx, after Perseus · 4th c. BC to 3rd c. BC	0533-020		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0029-004	grc	1415	Dinarchus	In Demosthenem	GLAUx, after Perseus · 4th c. BC to 3rd c. BC	0029-004		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0029-005	grc	335	Dinarchus	In Aristogitonem	GLAUx, after Perseus · 4th c. BC to 3rd c. BC	0029-005		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0029-006	grc	258	Dinarchus	In Philoclem	GLAUx, after Perseus · 4th c. BC to 3rd c. BC	0029-006		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0341-002	grc	1429	Lycophron	Alexandra	GLAUx, after Perseus · 4th c. BC to 3rd c. BC	0341-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0541-042a	grc	314	Menander	Sententiae e codicibus Byzantinis	GLAUx, after First1K · 4th c. BC to 3rd c. BC	0541-042a		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0541-042b	grc	75	Menander	Sententiae e codicibus Byzantinis	GLAUx, after First1K · 4th c. BC to 3rd c. BC	0541-042b		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0541-042c	grc	30	Menander	Sententiae e codicibus Byzantinis	GLAUx, after First1K · 4th c. BC to 3rd c. BC	0541-042c		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0541-044	grc	4	Menander	Epigrammata	GLAUx, after Perseus · 4th c. BC to 3rd c. BC	0541-044		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0220-002	grc	10	Moero	Epigrammata	GLAUx, after Perseus · 4th c. BC to 3rd c. BC	0220-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0487-008	grc	3	Philemon	Epigramma	GLAUx, after Perseus · 4th c. BC to 3rd c. BC	0487-008		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-037	grc	337	Pseudo-Plato	Definitiones	GLAUx, after First1K · 4th c. BC to 3rd c. BC	0059-037		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0211-002	grc	79	Simias	Epigrammata	GLAUx, after Perseus · 4th c. BC to 3rd c. BC	0211-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0005-001	grc	3849	Theocritus	Idyllia	GLAUx, after Perseus · 4th c. BC to 3rd c. BC · syntax by hand: Pedalion Trees	0005-001		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: Perseus, CC BY-SA 4.0
glaux.0005-002	grc	339	Theocritus	Epigrammata	GLAUx, after Perseus · 4th c. BC to 3rd c. BC	0005-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0005-005	grc	140	Theocritus	Epigrammata	GLAUx, after Perseus · 4th c. BC to 3rd c. BC	0005-005		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0093-009	grc	1298	Theophrastus	Characteres	GLAUx, after Perseus · 4th c. BC to 3rd c. BC · syntax by hand: Pedalion Trees	0093-009		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: Perseus, CC BY-SA 4.0
glaux.0093-010a	grc	1015	Theophrastus	Fragmenta	GLAUx, after First1K · 4th c. BC to 3rd c. BC	0093-010a		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0093-010b	grc	712	Theophrastus	Fragmenta	GLAUx, after First1K · 4th c. BC to 3rd c. BC	0093-010b		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.1735-002	grc	3	Timon	Epigrammata	GLAUx, after Perseus · 4th c. BC to 3rd c. BC	1735-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0215-002	grc	11	Antagoras	Epigrammata	GLAUx, after Perseus · 3rd c. BC	0215-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0568-002	grc	8	Antigonus	Epigramma	GLAUx, after Perseus · 3rd c. BC	0568-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0044-001	grc	84	Antiochi Regis Epistulae	Epistulae	GLAUx, after el.wikisource.org · 3rd c. BC	0044-001		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0001-001	grc	7580	Apollonius Rhodius	Argonautica	GLAUx, after Perseus · 3rd c. BC	0001-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0570-002	grc	6	Archelaus	Epigramma	GLAUx, after Perseus · 3rd c. BC	0570-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0552-001	grc	4740	Archimedes	De sphaera et cylindro	GLAUx, after First1K · 3rd c. BC	0552-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0552-002	grc	201	Archimedes	Dimensio circuli	GLAUx, after First1K · 3rd c. BC · syntax by hand: Pedalion Trees	0552-002		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: First1K, CC BY-SA 4.0
glaux.0552-003	grc	4156	Archimedes	De conoidibus et sphaeroidibus	GLAUx, after First1K · 3rd c. BC	0552-003		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0552-004	grc	2619	Archimedes	De lineis spiralibus	GLAUx, after First1K · 3rd c. BC	0552-004		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0552-005	grc	1660	Archimedes	De planorum aequilibriis	GLAUx, after First1K · 3rd c. BC	0552-005		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0552-006	grc	910	Archimedes	Arenarius	GLAUx, after First1K · 3rd c. BC	0552-006		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0552-007	grc	1076	Archimedes	Quadratura parabolae	GLAUx, after First1K · 3rd c. BC	0552-007		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0552-009	grc	83	Archimedes	Stomachion	GLAUx, after First1K · 3rd c. BC	0552-009		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0552-010	grc	1805	Archimedes	Ad Eratosthenem methodus	GLAUx, after First1K · 3rd c. BC	0552-010		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0552-011	grc	693	Archimedes	Liber assumptorum	GLAUx, after First1K · 3rd c. BC	0552-011		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0552-012	grc	126	Archimedes	Problema bovinum	GLAUx, after First1K · 3rd c. BC · syntax by hand: Pedalion Trees	0552-012		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: First1K, CC BY-SA 4.0
glaux.0552-013	grc	220	Archimedes	Fragmenta	GLAUx, after First1K · 3rd c. BC	0552-013		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0131-001	grc	8	Archimelus	Epigramma	GLAUx, after Perseus · 3rd c. BC	0131-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1183-001	grc	2497	Aristeae Epistula	Aristeae epistula ad Philocratem	GLAUx, after el.wikisource.org · 3rd c. BC	1183-001		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0137-001	grc	250	Asclepiades	Epigrammata	GLAUx, after Perseus · 3rd c. BC	0137-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0174-001	grc	49	Diotimus	Epigrammata	GLAUx, after Perseus · 3rd c. BC	0174-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.2622-001	grc	10	Dorieus Poeta	Epigramma	GLAUx, after Perseus · 3rd c. BC	2622-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1799-001	grc	29118	Euclides	Elementa	GLAUx, after Perseus · 3rd c. BC	1799-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1799-008	grc	782	Euclides	Data	GLAUx, after First1K · 3rd c. BC	1799-008		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.1799-010	grc	1919	Euclides	Opticorum recensio Theonis	GLAUx, after First1K · 3rd c. BC	1799-010		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.1799-011	grc	1010	Euclides	Catoptrica	GLAUx, after First1K · 3rd c. BC	1799-011		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.1799-012	grc	1518	Euclides	Phaenomena	GLAUx, after First1K · 3rd c. BC	1799-012		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.1799-013	grc	126	Euclides	Phaenomena	GLAUx, after First1K · 3rd c. BC	1799-013		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.1799-014	grc	450	Euclides	Phaenomena	GLAUx, after First1K · 3rd c. BC	1799-014		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.1799-015	grc	471	Euclides	Sectio canonis	GLAUx, after First1K · 3rd c. BC	1799-015		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.1799-017	grc	9	Euclides	Epigramma	GLAUx, after First1K · 3rd c. BC	1799-017		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0221-004	grc	12	Euphorion	Epigrammata	GLAUx, after Perseus · 3rd c. BC	0221-004		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0198-001	grc	31	Hedylus	Epigrammata	GLAUx, after Perseus · 3rd c. BC	0198-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1391-001	grc	5	Hegemon	Epigramma	GLAUx, after Perseus · 3rd c. BC	1391-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1405-001	grc	515	Heraclides Criticus	Descriptio Graeciae	GLAUx, after First1K · 3rd c. BC	1405-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0218-002	grc	24	Nicaenetus	Epigrammata	GLAUx, after Perseus · 3rd c. BC	0218-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1533-001	grc	34	Nicias	Epigrammata	GLAUx, after Perseus · 3rd c. BC	1533-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1577-001	grc	29	Phaedimus	Epigrammata	GLAUx, after Perseus · 3rd c. BC	1577-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1632-001	grc	148	Posidippus	Epigrammata	GLAUx, after Perseus · 3rd c. BC	1632-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0059-039	grc	109	Plato	Epigrammata	GLAUx, after Perseus · 3rd c. BC	0059-039		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0219-002	grc	67	Rhianus	Epigrammata	GLAUx, after Perseus · 3rd c. BC	0219-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0527-001	grc	6190	Septuaginta	Genesis	GLAUx, after el.wikisource.org · 3rd c. BC · syntax by hand: Pedalion Trees	0527-001		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-002	grc	4641	Septuaginta	Exodus	GLAUx, after el.wikisource.org · 3rd c. BC	0527-002		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-003	grc	3595	Septuaginta	Leviticus	GLAUx, after el.wikisource.org · 3rd c. BC	0527-003		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-004	grc	4701	Septuaginta	Numeri	GLAUx, after el.wikisource.org · 3rd c. BC	0527-004		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-005	grc	4281	Septuaginta	Deuteronomium	GLAUx, after el.wikisource.org · 3rd c. BC	0527-005		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.1715-001	grc	99	Theodoridas	Epigrammata	GLAUx, after Perseus · 3rd c. BC	1715-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0208-001	grc	14	Dosiadas	Βωμός	GLAUx, after Perseus · 3rd c. BC to 2nd c. BC	0208-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0022-006	grc	14	Nicander	Epigrammata	GLAUx, after Perseus · 3rd c. BC to 2nd c. BC	0022-006		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1556-002	grc	15	Pancrates	Epigrammata	GLAUx, after Perseus · 3rd c. BC to 2nd c. BC	1556-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0543-001	grc	57141	Polybius	Historiae	GLAUx, after Perseus · 3rd c. BC to 2nd c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0543-001	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0067-001	grc	4437	Agatharchides	De mari Erythraeo	GLAUx, after First1K · 2nd c. BC	0067-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0036-001	grc	146	Bion	Epitaphius Adonis	GLAUx, after Perseus · 2nd c. BC	0036-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0036-002	grc	46	Bion	Epithalamium Achillis et Deidameiae	GLAUx, after Perseus · 2nd c. BC	0036-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0036-003	grc	171	Bion	Fragmenta	GLAUx, after Perseus · 2nd c. BC	0036-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0063-001	grc	659	Dionysius Thrax	Ars grammatica	GLAUx, after el.wikisource.org · 2nd c. BC · syntax by hand: Pedalion Trees	0063-001		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: el.wikisource.org, CC BY-SA 3.0
glaux.1431-003	grc	5234	Hipparchus	In Arati et Eudoxi phaenomena commentariorum libri iii	GLAUx, after First1K · 2nd c. BC	1431-003		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0035-001	grc	50	Moschus	Eros drapeta	GLAUx, after Perseus · 2nd c. BC	0035-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0035-002	grc	219	Moschus	Europa	GLAUx, after Perseus · 2nd c. BC	0035-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0035-003	grc	177	Moschus	Epitaphius Bionis	GLAUx, after Perseus · 2nd c. BC	0035-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0035-004	grc	170	Moschus	Megara	GLAUx, after Perseus · 2nd c. BC	0035-004		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0035-005	grc	52	Moschus	Fragmenta	GLAUx, after Perseus · 2nd c. BC	0035-005		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0035-006	grc	58	Moschus	Epigrammata	GLAUx, after Perseus · 2nd c. BC	0035-006		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0209-001	grc	3	Seleucus	Ἱλαρὰ ᾄσματα	GLAUx, after Perseus · 2nd c. BC	0209-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0527-006	grc	2748	Septuaginta	Josue	GLAUx, after el.wikisource.org · 2nd c. BC	0527-006		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-009	grc	2897	Septuaginta	Judices	GLAUx, after el.wikisource.org · 2nd c. BC	0527-009		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-010	grc	400	Septuaginta	Ruth	GLAUx, after el.wikisource.org · 2nd c. BC	0527-010		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-011	grc	3955	Septuaginta	Regnorum i	GLAUx, after el.wikisource.org · 2nd c. BC	0527-011		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-012	grc	3339	Septuaginta	Regnorum ii	GLAUx, after el.wikisource.org · 2nd c. BC	0527-012		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-013	grc	4024	Septuaginta	Regnorum iii	GLAUx, after el.wikisource.org · 2nd c. BC	0527-013		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-014	grc	3471	Septuaginta	Regnorum iv	GLAUx, after el.wikisource.org · 2nd c. BC	0527-014		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-015	grc	3111	Septuaginta	Paralipomenon i sive Chronicon i	GLAUx, after el.wikisource.org · 2nd c. BC	0527-015		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-016	grc	3896	Septuaginta	Paralipomenon ii sive Chronicon ii	GLAUx, after el.wikisource.org · 2nd c. BC	0527-016		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-019	grc	1084	Septuaginta	Esther	GLAUx, after el.wikisource.org · 2nd c. BC	0527-019		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-020	grc	1679	Septuaginta	Judith	GLAUx, after el.wikisource.org · 2nd c. BC	0527-020		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-021	grc	1051	Septuaginta	Tobias	GLAUx, after el.wikisource.org · 2nd c. BC	0527-021		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-022	grc	1346	Septuaginta	Tobias	GLAUx, after el.wikisource.org · 2nd c. BC	0527-022		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-023	grc	3361	Septuaginta	Machabaeorum i	GLAUx, after el.wikisource.org · 2nd c. BC	0527-023		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-024	grc	2199	Septuaginta	Machabaeorum ii	GLAUx, after el.wikisource.org · 2nd c. BC	0527-024		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-027	grc	6825	Septuaginta	Psalmi	GLAUx, after el.wikisource.org · 2nd c. BC	0527-027		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-028	grc	819	Septuaginta	Odae	GLAUx, after el.wikisource.org · 2nd c. BC	0527-028		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-029	grc	2190	Septuaginta	Proverbia	GLAUx, after el.wikisource.org · 2nd c. BC	0527-029		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-030	grc	861	Septuaginta	Ecclesiastes	GLAUx, after el.wikisource.org · 2nd c. BC	0527-030		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-031	grc	402	Septuaginta	Canticum	GLAUx, after el.wikisource.org · 2nd c. BC	0527-031		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-032	grc	2642	Septuaginta	Job	GLAUx, after el.wikisource.org · 2nd c. BC	0527-032		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-034	grc	3644	Septuaginta	Ecclesiasticus sive Siracides	GLAUx, after el.wikisource.org · 2nd c. BC	0527-034		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-035	grc	929	Septuaginta	Psalmi Salomonis	GLAUx, after el.wikisource.org · 2nd c. BC	0527-035		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-036	grc	754	Septuaginta	Osee	GLAUx, after el.wikisource.org · 2nd c. BC	0527-036		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-037	grc	612	Septuaginta	Amos	GLAUx, after el.wikisource.org · 2nd c. BC	0527-037		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-038	grc	444	Septuaginta	Michaeas	GLAUx, after el.wikisource.org · 2nd c. BC	0527-038		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-039	grc	300	Septuaginta	Joel	GLAUx, after el.wikisource.org · 2nd c. BC	0527-039		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-040	grc	88	Septuaginta	Abdias	GLAUx, after el.wikisource.org · 2nd c. BC	0527-040		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-041	grc	205	Septuaginta	Jonas	GLAUx, after el.wikisource.org · 2nd c. BC	0527-041		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-042	grc	179	Septuaginta	Nahum	GLAUx, after el.wikisource.org · 2nd c. BC	0527-042		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-043	grc	212	Septuaginta	Habacuc	GLAUx, after el.wikisource.org · 2nd c. BC	0527-043		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-044	grc	232	Septuaginta	Sophonias	GLAUx, after el.wikisource.org · 2nd c. BC	0527-044		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-045	grc	178	Septuaginta	Aggaeus	GLAUx, after el.wikisource.org · 2nd c. BC	0527-045		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-046	grc	931	Septuaginta	Zacharias	GLAUx, after el.wikisource.org · 2nd c. BC	0527-046		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-047	grc	269	Septuaginta	Malachias	GLAUx, after el.wikisource.org · 2nd c. BC	0527-047		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-048	grc	5223	Septuaginta	Isaias	GLAUx, after el.wikisource.org · 2nd c. BC	0527-048		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-049	grc	5478	Septuaginta	Jeremias	GLAUx, after el.wikisource.org · 2nd c. BC	0527-049		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-050	grc	492	Septuaginta	Baruch	GLAUx, after el.wikisource.org · 2nd c. BC	0527-050		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-051	grc	483	Septuaginta	Threni seu Lamentationes	GLAUx, after el.wikisource.org · 2nd c. BC	0527-051		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-052	grc	247	Septuaginta	Epistula Jeremiae	GLAUx, after el.wikisource.org · 2nd c. BC	0527-052		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-053	grc	5529	Septuaginta	Ezechiel	GLAUx, after el.wikisource.org · 2nd c. BC	0527-053		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-054	grc	148	Septuaginta	Susanna	GLAUx, after el.wikisource.org · 2nd c. BC	0527-054		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-055	grc	214	Septuaginta	Susanna	GLAUx, after el.wikisource.org · 2nd c. BC · syntax by hand: Harrington Trees	0527-055		GLAUx, Alek Keersmaekers, KU Leuven; Harrington Trees; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-056	grc	1994	Septuaginta	Daniel	GLAUx, after el.wikisource.org · 2nd c. BC	0527-056		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-057	grc	1965	Septuaginta	Daniel	GLAUx, after el.wikisource.org · 2nd c. BC	0527-057		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-058	grc	166	Septuaginta	Bel et Draco	GLAUx, after el.wikisource.org · 2nd c. BC	0527-058		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-059	grc	169	Septuaginta	Bel et Draco	GLAUx, after el.wikisource.org · 2nd c. BC	0527-059		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0127-001	grc	5	Aulus Licinius Archias	Epigramma	GLAUx, after el.wikisource.org · 2nd c. BC to 1st c. BC	0127-001		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.1220-001	grc	364	Batrachomyomachia	Batrachomyomachia	GLAUx, after First1K · 2nd c. BC to 1st c. BC · syntax by hand: Pedalion Trees	1220-001		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: First1K, CC BY-SA 4.0
glaux.1464-001	grc	523	Liber Jubilaeorum	Fragmenta	GLAUx, after el.wikisource.org · 2nd c. BC to 1st c. BC	1464-001		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0556-001	grc	1223	Asclepiodotus	Tactica	GLAUx, after Perseus · 1st c. BC	0556-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0357-001	grc	257	Didymus Scriptor De Mensuris	Mensurae marmorum ac lignorum	GLAUx, after First1K · 1st c. BC	0357-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0165-001	grc	39	Diodorus	Epigrammata	GLAUx, after Perseus · 1st c. BC	0165-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0060-001	grc	69148	Diodorus Siculus	Bibliotheca historica	GLAUx, after Perseus · 1st c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0060-001	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0081-001	grc	52327	Dionysius Halicarnassensis	Antiquitates Romanae	GLAUx, after Perseus · 1st c. BC · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0081-001	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0081-002	grc	160	Dionysius Halicarnassensis	De antiquis oratoribus	GLAUx, after Perseus · 1st c. BC	0081-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0081-003	grc	1452	Dionysius Halicarnassensis	De Lysia	GLAUx, after Perseus · 1st c. BC	0081-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0081-004	grc	1185	Dionysius Halicarnassensis	De Isocrate	GLAUx, after Perseus · 1st c. BC	0081-004		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0081-005	grc	1012	Dionysius Halicarnassensis	De Isaeo	GLAUx, after Perseus · 1st c. BC	0081-005		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0081-006	grc	4164	Dionysius Halicarnassensis	De Demosthenis dictione	GLAUx, after Perseus · 1st c. BC	0081-006		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0081-008	grc	641	Dionysius Halicarnassensis	Ad Ammaeum	GLAUx, after Perseus · 1st c. BC	0081-008		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0081-009	grc	848	Dionysius Halicarnassensis	De Dinarcho	GLAUx, after Perseus · 1st c. BC	0081-009		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0081-010	grc	3183	Dionysius Halicarnassensis	De Thucydide	GLAUx, after Perseus · 1st c. BC	0081-010		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0081-011	grc	496	Dionysius Halicarnassensis	De Thucydidis idiomatibus	GLAUx, after Perseus · 1st c. BC	0081-011		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0081-012	grc	3861	Dionysius Halicarnassensis	De compositione verborum	GLAUx, after Perseus · 1st c. BC	0081-012		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0081-015	grc	810	Dionysius Halicarnassensis	Epistula ad Pompeium Geminum	GLAUx, after Perseus · 1st c. BC	0081-015		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0655-001	grc	1211	Parthenius	Narrationes amatoriae	GLAUx, after Perseus · 1st c. BC	0655-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0068-001	grc	1056	Pseudo-Scymnus	Ad Nicomedem regem, vv. 1-980	GLAUx, after libridergi.org · 1st c. BC	0068-001	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; text: libridergi.org, CC BY-NC-SA 4.0
glaux.0068-002	grc	318	Pseudo-Scymnus	Ad Nicomedem regem, vv. 722-1026	GLAUx, after libridergi.org · 1st c. BC	0068-002	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; text: libridergi.org, CC BY-NC-SA 4.0
glaux.0527-017	grc	1659	Septuaginta	Esdras i	GLAUx, after el.wikisource.org · 1st c. BC	0527-017		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-025	grc	941	Septuaginta	Machabaeorum iii	GLAUx, after el.wikisource.org · 1st c. BC	0527-025		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0527-033	grc	1310	Septuaginta	Sapientia Salomonis	GLAUx, after el.wikisource.org · 1st c. BC	0527-033		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0146-001	grc	8	Boethus	Epigramma	GLAUx, after Perseus · 1st c. BC to 1st c. AD	0146-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1337-003	grc	136	Dorotheus	Fragmenta alia antiqua	GLAUx, after First1K · 1st c. BC to 1st c. AD	1337-003		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0018-001	grc	2482	Philo Judaeus	De opificio mundi	GLAUx, after el.wikisource.org · 1st c. BC to 1st c. AD	0018-001		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0018-003	grc	1438	Philo Judaeus	De cherubim	GLAUx, after el.wikisource.org · 1st c. BC to 1st c. AD	0018-003		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0018-004	grc	1801	Philo Judaeus	De sacrificiis Abelis et Caini	GLAUx, after el.wikisource.org · 1st c. BC to 1st c. AD	0018-004		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0018-005	grc	2138	Philo Judaeus	Quod deterius potiori insidiari soleat	GLAUx, after el.wikisource.org · 1st c. BC to 1st c. AD	0018-005		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0018-006	grc	2084	Philo Judaeus	De posteritate Caini	GLAUx, after el.wikisource.org · 1st c. BC to 1st c. AD	0018-006		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0018-007	grc	615	Philo Judaeus	De gigantibus	GLAUx, after el.wikisource.org · 1st c. BC to 1st c. AD	0018-007		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0018-008	grc	1692	Philo Judaeus	Quod deus sit immutabilis	GLAUx, after el.wikisource.org · 1st c. BC to 1st c. AD	0018-008		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0018-009	grc	1693	Philo Judaeus	De agricultura	GLAUx, after el.wikisource.org · 1st c. BC to 1st c. AD	0018-009		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0018-011	grc	2184	Philo Judaeus	De ebrietate	GLAUx, after el.wikisource.org · 1st c. BC to 1st c. AD	0018-011		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0018-012	grc	683	Philo Judaeus	De sobrietate	GLAUx, after el.wikisource.org · 1st c. BC to 1st c. AD	0018-012		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0018-013	grc	1966	Philo Judaeus	De confusione linguarum	GLAUx, after el.wikisource.org · 1st c. BC to 1st c. AD	0018-013		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0018-015	grc	3042	Philo Judaeus	Quis rerum divinarum heres sit	GLAUx, after el.wikisource.org · 1st c. BC to 1st c. AD	0018-015		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0018-016	grc	1713	Philo Judaeus	De congressu eruditionis gratia	GLAUx, after el.wikisource.org · 1st c. BC to 1st c. AD	0018-016		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0018-017	grc	2126	Philo Judaeus	De fuga et inventione	GLAUx, after el.wikisource.org · 1st c. BC to 1st c. AD	0018-017		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0018-018	grc	2534	Philo Judaeus	De mutatione nominum	GLAUx, after el.wikisource.org · 1st c. BC to 1st c. AD	0018-018		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0018-019	grc	4903	Philo Judaeus	De somniis	GLAUx, after el.wikisource.org · 1st c. BC to 1st c. AD	0018-019		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0018-020	grc	2491	Philo Judaeus	De Abrahamo	GLAUx, after el.wikisource.org · 1st c. BC to 1st c. AD	0018-020		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0018-021	grc	2427	Philo Judaeus	De Josepho	GLAUx, after el.wikisource.org · 1st c. BC to 1st c. AD	0018-021		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0018-022	grc	5879	Philo Judaeus	De vita Mosis	GLAUx, after el.wikisource.org · 1st c. BC to 1st c. AD	0018-022		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0018-023	grc	1592	Philo Judaeus	De decalogo	GLAUx, after el.wikisource.org · 1st c. BC to 1st c. AD	0018-023		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0018-025	grc	2282	Philo Judaeus	De virtutibus	GLAUx, after el.wikisource.org · 1st c. BC to 1st c. AD	0018-025		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0018-026	grc	1703	Philo Judaeus	De praemiis et poenis et De exsecrationibus	GLAUx, after el.wikisource.org · 1st c. BC to 1st c. AD	0018-026		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0018-027	grc	1466	Philo Judaeus	Quod omnis probus liber sit	GLAUx, after el.wikisource.org · 1st c. BC to 1st c. AD	0018-027		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0018-028	grc	866	Philo Judaeus	De vita contemplativa	GLAUx, after el.wikisource.org · 1st c. BC to 1st c. AD	0018-028		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0018-030	grc	1683	Philo Judaeus	In Flaccum	GLAUx, after el.wikisource.org · 1st c. BC to 1st c. AD	0018-030		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0018-031	grc	3315	Philo Judaeus	Legatio ad Gaium	GLAUx, after el.wikisource.org · 1st c. BC to 1st c. AD	0018-031		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0099-001	grc	52957	Strabo	Geographica	GLAUx, after Perseus · 1st c. BC to 1st c. AD · syntax by hand: Pedalion Trees	0099-001		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: Perseus, CC BY-SA 4.0
glaux.1126-003	grc	14	Anubion	Fragmenta	GLAUx, after First1K · 1st c. AD	1126-003		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.1271-001	grc	1880	Clemens Romanus et Clementina	Epistula i ad Corinthios	GLAUx, after First1K · 1st c. AD	1271-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.2632-001	grc	441	Comarius	De lapide philosophorum	GLAUx, after First1K · 1st c. AD · syntax by hand: Pedalion Trees	2632-001		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: First1K, CC BY-SA 4.0
glaux.0656-001	grc	18108	Dioscorides Pedanius	De materia medica	GLAUx, after uses.plantnet-project.org · 1st c. AD	0656-001		GLAUx, Alek Keersmaekers, KU Leuven; text: uses.plantnet-project.org, CC BY-SA 2.0
glaux.2139-001	grc	12	Epitaphium Sicili	Sicili epitaphium	GLAUx, after First1K · 1st c. AD	2139-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0526-001	grc	55547	Flavius Josephus	Antiquitates Judaicae	GLAUx, after Perseus · 1st c. AD	0526-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0526-002	grc	2910	Flavius Josephus	Josephi vita	GLAUx, after Perseus · 1st c. AD	0526-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0526-003	grc	3769	Flavius Josephus	Contra Apionem	GLAUx, after Perseus · 1st c. AD	0526-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0526-004	grc	23011	Flavius Josephus	De bello Judaico libri vii	GLAUx, after Perseus · 1st c. AD · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0526-004	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0559-001	grc	4124	Heron	Pneumatica	GLAUx, after First1K · 1st c. AD	0559-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0559-002	grc	1695	Heron	De automatis	GLAUx, after First1K · 1st c. AD · syntax by hand: Pedalion Trees	0559-002		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: First1K, CC BY-SA 4.0
glaux.0559-004	grc	805	Heron	Mechanicorum fragmenta	GLAUx, after First1K · 1st c. AD	0559-004		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0559-005	grc	94	Heron	Catoptrica	GLAUx, after First1K · 1st c. AD	0559-005		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0559-006	grc	3740	Heron	Metrica	GLAUx, after First1K · 1st c. AD	0559-006		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0559-007	grc	2435	Heron	Dioptra	GLAUx, after First1K · 1st c. AD	0559-007		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0559-010	grc	3501	Heron	Stereometrica	GLAUx, after First1K · 1st c. AD	0559-010		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0559-011	grc	1014	Heron	De mensuris	GLAUx, after First1K · 1st c. AD	0559-011		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0559-012	grc	994	Heron	Belopoeica	GLAUx, after First1K · 1st c. AD	0559-012		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0559-014	grc	588	Heron	Fragmenta Heroniana	GLAUx, after First1K · 1st c. AD	0559-014		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0560-001	grc	2451	Longinus	De sublimitate	GLAUx, after Perseus · 1st c. AD	0560-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0031-001	grc	3467	Novum Testamentum	Evangelium secundum Matthaeum	GLAUx, after github.com · 1st c. AD · syntax by hand: PROIEL	0031-001	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; PROIEL; text: github.com, CC BY-SA 3.0
glaux.0031-002	grc	2145	Novum Testamentum	Evangelium secundum Marcum	GLAUx, after github.com · 1st c. AD · syntax by hand: PROIEL	0031-002	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; PROIEL; text: github.com, CC BY-SA 3.0
glaux.0031-003	grc	3698	Novum Testamentum	Evangelium secundum Lucam	GLAUx, after github.com · 1st c. AD · syntax by hand: PROIEL	0031-003	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; PROIEL; text: github.com, CC BY-SA 3.0
glaux.0031-004	grc	2994	Novum Testamentum	Evangelium secundum Joannem	GLAUx, after github.com · 1st c. AD · syntax by hand: PROIEL	0031-004	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; PROIEL; text: github.com, CC BY-SA 3.0
glaux.0031-005	grc	3412	Novum Testamentum	Acta apostolorum	GLAUx, after github.com · 1st c. AD · syntax by hand: PROIEL	0031-005	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; PROIEL; text: github.com, CC BY-SA 3.0
glaux.0031-006	grc	1352	Novum Testamentum	Epistula Pauli ad Romanos	GLAUx, after github.com · 1st c. AD · syntax by hand: PROIEL	0031-006	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; PROIEL; text: github.com, CC BY-SA 3.0
glaux.0031-007	grc	1333	Novum Testamentum	Epistula Pauli ad Corinthios i	GLAUx, after github.com · 1st c. AD · syntax by hand: PROIEL	0031-007	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; PROIEL; text: github.com, CC BY-SA 3.0
glaux.0031-008	grc	852	Novum Testamentum	Epistula Pauli ad Corinthios ii	GLAUx, after github.com · 1st c. AD · syntax by hand: PROIEL	0031-008	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; PROIEL; text: github.com, CC BY-SA 3.0
glaux.0031-009	grc	431	Novum Testamentum	Epistula Pauli ad Galatas	GLAUx, after github.com · 1st c. AD · syntax by hand: PROIEL	0031-009	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; PROIEL; text: github.com, CC BY-SA 3.0
glaux.0031-010	grc	446	Novum Testamentum	Epistula Pauli ad Ephesios	GLAUx, after github.com · 1st c. AD · syntax by hand: PROIEL	0031-010	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; PROIEL; text: github.com, CC BY-SA 3.0
glaux.0031-011	grc	309	Novum Testamentum	Epistula Pauli ad Philippenses	GLAUx, after github.com · 1st c. AD · syntax by hand: PROIEL	0031-011	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; PROIEL; text: github.com, CC BY-SA 3.0
glaux.0031-012	grc	297	Novum Testamentum	Epistula Pauli ad Colossenses	GLAUx, after github.com · 1st c. AD · syntax by hand: PROIEL	0031-012	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; PROIEL; text: github.com, CC BY-SA 3.0
glaux.0031-013	grc	277	Novum Testamentum	Epistula Pauli ad Thessalonicenses i	GLAUx, after github.com · 1st c. AD · syntax by hand: PROIEL	0031-013	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; PROIEL; text: github.com, CC BY-SA 3.0
glaux.0031-014	grc	153	Novum Testamentum	Epistula Pauli ad Thessalonicenses ii	GLAUx, after github.com · 1st c. AD · syntax by hand: PROIEL	0031-014	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; PROIEL; text: github.com, CC BY-SA 3.0
glaux.0031-015	grc	313	Novum Testamentum	Epistula Pauli ad Timotheum i	GLAUx, after github.com · 1st c. AD · syntax by hand: PROIEL	0031-015	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; PROIEL; text: github.com, CC BY-SA 3.0
glaux.0031-016	grc	242	Novum Testamentum	Epistula Pauli ad Timotheum ii	GLAUx, after github.com · 1st c. AD · syntax by hand: PROIEL	0031-016	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; PROIEL; text: github.com, CC BY-SA 3.0
glaux.0031-017	grc	128	Novum Testamentum	Epistula Pauli ad Titum	GLAUx, after github.com · 1st c. AD · syntax by hand: PROIEL	0031-017	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; PROIEL; text: github.com, CC BY-SA 3.0
glaux.0031-018	grc	64	Novum Testamentum	Epistula Pauli ad Philemonem	GLAUx, after github.com · 1st c. AD · syntax by hand: PROIEL	0031-018	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; PROIEL; text: github.com, CC BY-SA 3.0
glaux.0031-019	grc	937	Novum Testamentum	Epistula Pauli ad Hebraeos	GLAUx, after github.com · 1st c. AD · syntax by hand: PROIEL	0031-019	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; PROIEL; text: github.com, CC BY-SA 3.0
glaux.0031-020	grc	337	Novum Testamentum	Epistula Jacobi	GLAUx, after github.com · 1st c. AD · syntax by hand: PROIEL	0031-020	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; PROIEL; text: github.com, CC BY-SA 3.0
glaux.0031-021	grc	318	Novum Testamentum	Epistula Petri i	GLAUx, after github.com · 1st c. AD · syntax by hand: PROIEL	0031-021	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; PROIEL; text: github.com, CC BY-SA 3.0
glaux.0031-022	grc	205	Novum Testamentum	Epistula Petri ii	GLAUx, after github.com · 1st c. AD	0031-022		GLAUx, Alek Keersmaekers, KU Leuven; text: github.com, CC BY-SA 3.0
glaux.0031-023	grc	403	Novum Testamentum	Epistula Joannis i	GLAUx, after github.com · 1st c. AD	0031-023		GLAUx, Alek Keersmaekers, KU Leuven; text: github.com, CC BY-SA 3.0
glaux.0031-024	grc	46	Novum Testamentum	Epistula Joannis ii	GLAUx, after github.com · 1st c. AD	0031-024		GLAUx, Alek Keersmaekers, KU Leuven; text: github.com, CC BY-SA 3.0
glaux.0031-025	grc	42	Novum Testamentum	Epistula Joannis iii	GLAUx, after github.com · 1st c. AD · syntax by hand: PROIEL	0031-025	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; PROIEL; text: github.com, CC BY-SA 3.0
glaux.0031-026	grc	87	Novum Testamentum	Epistula Juda	GLAUx, after github.com · 1st c. AD · syntax by hand: PROIEL	0031-026	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; PROIEL; text: github.com, CC BY-SA 3.0
glaux.0031-027	grc	1834	Novum Testamentum	Apocalypsis Joannis	GLAUx, after github.com · 1st c. AD · syntax by hand: PROIEL	0031-027	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; PROIEL; text: github.com, CC BY-SA 3.0
glaux.0648-001	grc	2171	Onasander	Strategicus	GLAUx, after Perseus · 1st c. AD	0648-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0527-026	grc	1498	Septuaginta	Machabaeorum iv	GLAUx, after el.wikisource.org · 1st c. AD	0527-026		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.1701-001	grc	1312	Testamentum Abrahae	Testamentum Abrahae	GLAUx, after el.wikisource.org · 1st c. AD	1701-001		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.1701-002	grc	621	Testamentum Abrahae	Testamentum Abrahae	GLAUx, after el.wikisource.org · 1st c. AD	1701-002		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.1703-001	grc	1045	Teucer	De duodecim signis	GLAUx, after el.wikisource.org · 1st c. AD · syntax by hand: Pedalion Trees	1703-001		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: el.wikisource.org, CC BY-SA 3.0
glaux.1747-001	grc	846	Vitae Adam Et Evae	Vita Adam et Evae	GLAUx, after el.wikisource.org · 1st c. AD	1747-001		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.1765-003	grc	2332	Vitae Aesopi	Vita Pl vel Accursiana	GLAUx, after First1K · 1st c. AD	1765-003		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.1765-004	grc	50	Vitae Aesopi	Vita	GLAUx, after First1K · 1st c. AD	1765-004		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.1765-005	grc	28	Vitae Aesopi	Βιβλίον μυθικὸν τοῦ Αἰσώπου, εἰκονίζον ἀπὸ τῶν ἀλόγων ζῴων πρὸς τὰς τῆς ἀνθρωπίνης φύσεως πράξεις	GLAUx, after First1K · 1st c. AD	1765-005		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0708-001	grc	3303	Ammonius	De adfinium vocabulorum differentia	GLAUx, after First1K · 1st c. AD to 2nd c. AD	0708-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.1157-001	grc	510	Apocalypsis Esdrae	Apocalypsis Esdrae	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	1157-001		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0551-002	grc	156	Appianus	Basilica	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0551-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0551-003	grc	210	Appianus	Italica	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0551-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0551-004	grc	659	Appianus	Samnitica	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0551-004		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0551-005	grc	397	Appianus	Celtica	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0551-005		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0551-006	grc	177	Appianus	Sicelica	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0551-006		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0551-007	grc	3035	Appianus	Iberica	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0551-007		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0551-008	grc	1832	Appianus	Annibaica	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0551-008		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0551-009	grc	4772	Appianus	Libyca	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0551-009		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0551-010	grc	69	Appianus	Numidica	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0551-010		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0551-011	grc	688	Appianus	Macedonica	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0551-011		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0551-012	grc	912	Appianus	Illyrica	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0551-012		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0551-013	grc	2598	Appianus	Syriaca	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0551-013		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0551-014	grc	4547	Appianus	Mithridatica	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0551-014		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0551-017	grc	21896	Appianus	Bellum civile	GLAUx, after Perseus · 1st c. AD to 2nd c. AD · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0551-017	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0074-001	grc	14355	Flavius Arrianus	Alexandri anabasis	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0074-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0074-002	grc	2583	Flavius Arrianus	Historia Indica	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0074-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0074-003	grc	1149	Flavius Arrianus	Cynegeticus	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0074-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0074-004	grc	821	Flavius Arrianus	Periplus ponti Euxini	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0074-004		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0074-005	grc	1680	Flavius Arrianus	Tactica	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0074-005		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0074-006	grc	235	Flavius Arrianus	Acies contra Alanos	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0074-006		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1216-001	grc	1316	Barnabae Epistula	Barnabae epistula	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	1216-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0557-001	grc	15251	Epictetus	Dissertationes ab Arriano digestae	GLAUx, after Perseus · 1st c. AD to 2nd c. AD · syntax by hand: Pedalion Trees	0557-001		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: Perseus, CC BY-SA 4.0
glaux.0557-002	grc	999	Epictetus	Enchiridion	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0557-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0557-003	grc	787	Epictetus	Dissertationum Epictetearum sive ab Arriano sive ab aliis digestarum fragmenta	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0557-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0557-004	grc	55	Epictetus	Gnomologium Epicteteum	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0557-004		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0557-005	grc	356	Epictetus	Gnomologium Epicteteum	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0557-005		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.1389-001	grc	7193	Harpocration	Lexicon in decem oratores Atticos	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	1389-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1413-001	grc	338	Heraclitus	De incredibilibus	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	1413-001		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0071-001	grc	1161	Periplus Maris Erythraei	Anonymi (Arriani, ut fertur) periplus maris Erythraei	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0071-001		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-001	grc	1388	Plutarchus	Theseus	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-002	grc	1739	Plutarchus	Romulus	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-003	grc	215	Plutarchus	Comparatio Thesei et Romuli	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-004	grc	1781	Plutarchus	Lycurgus	GLAUx, after Perseus · 1st c. AD to 2nd c. AD · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0007-004	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0007-005	grc	1397	Plutarchus	Numa	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-005		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-006	grc	297	Plutarchus	Comparatio Lycurgi et Numae	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-006		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-007	grc	1613	Plutarchus	Solon	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-007		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-008	grc	1088	Plutarchus	Publicola	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-008		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-009	grc	176	Plutarchus	Comparatio Solonis et Publicolae	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-009		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-010	grc	1488	Plutarchus	Themistocles	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-010		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-011	grc	2020	Plutarchus	Camillus	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-011		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-012	grc	1859	Plutarchus	Pericles	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-012		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-013	grc	1433	Plutarchus	Fabius Maximus	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-013		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-014	grc	130	Plutarchus	Comparatio Periclis et Fabii Maximi	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-014		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-015	grc	1890	Plutarchus	Alcibiades	GLAUx, after Perseus · 1st c. AD to 2nd c. AD · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0007-015	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0007-016	grc	1750	Plutarchus	Marcius Coriolanus	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-016		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-017	grc	198	Plutarchus	Comparatio Alcibiadis et Marcii Coriolani	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-017		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-018	grc	1667	Plutarchus	Timoleon	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-018		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-019	grc	1821	Plutarchus	Aemilius Paullus	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-019		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-020	grc	89	Plutarchus	Comparatio Aemilii Paulli et Timoleontis	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-020		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-021	grc	1756	Plutarchus	Pelopidas	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-021		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-022	grc	1562	Plutarchus	Marcellus	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-022		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-023	grc	149	Plutarchus	Comparatio Pelopidae et Marcelli	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-023		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-024	grc	1519	Plutarchus	Aristides	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-024		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-025	grc	1501	Plutarchus	Cato Maior	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-025		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-026	grc	271	Plutarchus	Comparatio Aristidis et Catonis	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-026		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-027	grc	1049	Plutarchus	Philopoemen	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-027		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-028	grc	1082	Plutarchus	Titus Flamininus	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-028		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-029	grc	102	Plutarchus	Comparatio Philopoemenis et Titi Flaminini	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-029		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-030	grc	2035	Plutarchus	Pyrrhus	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-030		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-031	grc	2366	Plutarchus	Marius	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-031		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-032	grc	1521	Plutarchus	Lysander	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-032		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-033	grc	2130	Plutarchus	Sulla	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-033		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-034	grc	232	Plutarchus	Comparatio Lysandri et Sullae	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-034		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-035	grc	1088	Plutarchus	Cimon	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-035		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-036	grc	2487	Plutarchus	Lucullus	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-036		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-037	grc	182	Plutarchus	Comparatio Cimonis et Luculli	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-037		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-038	grc	1674	Plutarchus	Nicias	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-038		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-039	grc	1902	Plutarchus	Crassus	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-039		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-040	grc	227	Plutarchus	Comparatio Niciae et Crassi	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-040		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-041	grc	1023	Plutarchus	Eumenes	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-041		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-042	grc	1229	Plutarchus	Sertorius	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-042		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-043	grc	73	Plutarchus	Comparatio Eumenis et Sertorii	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-043		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-044	grc	2015	Plutarchus	Agesilaus	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-044		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-045	grc	3759	Plutarchus	Pompeius	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-045		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-046	grc	201	Plutarchus	Comparatio Agesilai et Pompeii	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-046		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-047	grc	3749	Plutarchus	Alexander	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-047		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-048	grc	2966	Plutarchus	Caesar	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-048		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-049	grc	1576	Plutarchus	Phocion	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-049		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-050	grc	3124	Plutarchus	Cato Minor	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-050		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-051a	grc	836	Plutarchus	Agis et Cleomenes	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-051a		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-051b	grc	1663	Plutarchus	Agis et Cleomenes	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-051b		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-052a	grc	929	Plutarchus	Tiberius et Gaius Gracchus	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-052a		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-052b	grc	769	Plutarchus	Tiberius et Gaius Gracchus	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-052b		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-053	grc	181	Plutarchus	Comparatio Agidis et Cleomenis cum Tiberio et Gaio Graccho	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-053		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-054	grc	1285	Plutarchus	Demosthenes	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-054		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-055	grc	2235	Plutarchus	Cicero	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-055		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-056	grc	181	Plutarchus	Comparatio Demosthenis et Ciceronis	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-056		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-057	grc	2321	Plutarchus	Demetrius	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-057		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-058	grc	3475	Plutarchus	Antonius	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-058		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-059	grc	165	Plutarchus	Comparatio Demetrii et Antonii	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-059		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-060	grc	2175	Plutarchus	Dion	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-060		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-061	grc	2247	Plutarchus	Brutus	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-061		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-062	grc	174	Plutarchus	Comparatio Dionis et Bruti	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-062		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-063	grc	2172	Plutarchus	Aratus	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-063		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-064	grc	1380	Plutarchus	Artaxerxes	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-064		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-065	grc	1147	Plutarchus	Galba	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-065		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-066	grc	776	Plutarchus	Otho	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-066		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-067	grc	1175	Plutarchus	De liberis educandis	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-067		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-068	grc	1907	Plutarchus	Quomodo adolescens poetas audire debeat	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-068		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-069	grc	951	Plutarchus	De recta ratione audiendi	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-069		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-070	grc	2235	Plutarchus	Quomodo adulator ab amico internoscatur	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-070		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-071	grc	937	Plutarchus	Quomodo quis suos in virtute sentiat profectus	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-071		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-072	grc	568	Plutarchus	De capienda ex inimicis utilitate	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-072		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-073	grc	343	Plutarchus	De amicorum multitudine	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-073		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-074	grc	241	Plutarchus	De fortuna	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-074		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-075	grc	126	Plutarchus	De virtute et vitio	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-075		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-076	grc	1779	Plutarchus	Consolatio ad Apollonium	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-076		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-077	grc	1284	Plutarchus	De tuenda sanitate praecepta	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-077		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-078	grc	698	Plutarchus	Conjugalia praecepta	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-078		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-079	grc	1751	Plutarchus	Septem sapientium convivium	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-079		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-080	grc	633	Plutarchus	De superstitione	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-080		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-081	grc	3131	Plutarchus	Regum et imperatorum apophthegmata	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-081		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-082	grc	2735	Plutarchus	Apophthegmata Laconica	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-082		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-082a	grc	304	Plutarchus	Apophthegmata Laconica	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-082a		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-082b	grc	227	Plutarchus	Apophthegmata Laconica	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-082b		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-083	grc	1766	Plutarchus	Mulierum virtutes	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-083		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-084a	grc	2526	Plutarchus	Aetia Romana et Graeca	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-084a		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-084b	grc	1123	Plutarchus	Aetia Romana et Graeca	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-084b		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-085	grc	886	Plutarchus	Parallela minora	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-085		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-086	grc	857	Plutarchus	De fortuna Romanorum	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0007-086	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-087	grc	1593	Plutarchus	De Alexandri magni fortuna aut virtute	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-087		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-088	grc	503	Plutarchus	De gloria Atheniensium	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0007-088		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0007-089	grc	2945	Plutarchus	De Iside et Osiride	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-089		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-090	grc	927	Plutarchus	De E apud Delphos	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-090		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-091	grc	1362	Plutarchus	De Pythiae oraculis	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-091		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-092	grc	2543	Plutarchus	De defectu oraculorum	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-092		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-093	grc	128	Plutarchus	An virtus doceri possit	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-093		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-094	grc	1066	Plutarchus	De virtute morali	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-094		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-095	grc	1038	Plutarchus	De cohibenda ira	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-095		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-096	grc	1153	Plutarchus	De tranquillitate animi	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-096		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-097	grc	1247	Plutarchus	De fraterno amore	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-097		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-098	grc	408	Plutarchus	De amore prolis	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-098		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-099	grc	164	Plutarchus	An vitiositas ad infelicitatem sufficiat	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-099		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-100	grc	159	Plutarchus	Animine an corporis affectiones sint peiores	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-100		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-101	grc	1140	Plutarchus	De garrulitate	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-101		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-102	grc	704	Plutarchus	De curiositate	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-102		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-103	grc	428	Plutarchus	De cupiditate divitiarum	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-103		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-104	grc	689	Plutarchus	De vitioso pudore	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-104		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-105	grc	192	Plutarchus	De invidia et odio	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-105		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-106	grc	752	Plutarchus	De laude ipsius	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-106		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-107	grc	1753	Plutarchus	De sera numinis vindicta	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-107		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-108	grc	648	Plutarchus	De fato	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-108		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-109	grc	2198	Plutarchus	De genio Socratis	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-109		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-110	grc	769	Plutarchus	De exilio	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-110		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-111	grc	362	Plutarchus	Consolatio ad uxorem	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-111		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-112	grc	11833	Plutarchus	Quaestiones convivales	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-112		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-113	grc	2082	Plutarchus	Amatorius	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-113		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-114	grc	340	Plutarchus	Amatoriae narrationes	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-114		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-115	grc	288	Plutarchus	Maxime cum principibus philosopho esse disserendum	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-115		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-116	grc	300	Plutarchus	Ad principem ineruditum	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-116		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-117	grc	1269	Plutarchus	An seni respublica gerenda sit	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-117		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-118	grc	2355	Plutarchus	Praecepta gerendae reipublicae	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-118		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-119	grc	104	Plutarchus	De unius in republica dominatione, populari statu, et paucorum imperio	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-119		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-120	grc	400	Plutarchus	De vitando aere alieno	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-120		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-121	grc	1731	Plutarchus	Vitae decem oratorum	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-121		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-122	grc	139	Plutarchus	Comparationis Aristophanis et Menandri compendium	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-122		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-123	grc	1716	Plutarchus	De Herodoti malignitate	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-123		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-125	grc	762	Plutarchus	Aetia physica	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD · syntax by hand: Pedalion Trees	0007-125		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-126	grc	2402	Plutarchus	De facie in orbe lunae	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-126		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-127	grc	940	Plutarchus	De primo frigido	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-127		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-128	grc	307	Plutarchus	Aquane an ignis sit utilior	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-128		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-129	grc	2335	Plutarchus	De sollertia animalium	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-129		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-130	grc	641	Plutarchus	Bruta animalia ratione uti	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-130		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-131	grc	299	Plutarchus	De esu carnium i	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-131		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-132	grc	237	Plutarchus	De esu carnium ii	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-132		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-133	grc	1179	Plutarchus	Platonicae quaestiones	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-133		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-134	grc	1756	Plutarchus	De animae procreatione in Timaeo	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-134		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-135	grc	225	Plutarchus	Epitome libri de animae procreatione in Timaeo	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-135		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-136	grc	2287	Plutarchus	De Stoicorum repugnantiis	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-136		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-137	grc	96	Plutarchus	Stoicos absurdiora poetis dicere	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-137		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-138	grc	2619	Plutarchus	De communibus notitiis adversus Stoicos	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-138		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-139	grc	1834	Plutarchus	Non posse suaviter vivi secundum Epicurum	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-139		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-140	grc	1892	Plutarchus	Adversus Colotem	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-140		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0007-141	grc	245	Plutarchus	De latenter vivendo	GLAUx, after el.wikisource.org · 1st c. AD to 2nd c. AD	0007-141		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.1622-001	grc	218	Polycarpus	Epistula ad Philippenses	GLAUx, after First1K · 1st c. AD to 2nd c. AD	1622-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0548-001	grc	5174	Pseudo-Apollodorus	Bibliotheca	GLAUx, after Perseus · 1st c. AD to 2nd c. AD · syntax by hand: Perseus Ancient Greek Dependency Treebank	0548-001		GLAUx, Alek Keersmaekers, KU Leuven; Perseus Ancient Greek Dependency Treebank; text: Perseus, CC BY-SA 4.0
glaux.0548-002	grc	1491	Pseudo-Apollodorus	Bibliotheca	GLAUx, after Perseus · 1st c. AD to 2nd c. AD	0548-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0532-001	grc	8164	Achilles Tatius	Leucippe et Clitophon	GLAUx, after Perseus · 2nd c. AD	0532-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0388-002	grc	234	Acta Pauli	Martyrium Pauli	GLAUx, after el.wikisource.org · 2nd c. AD	0388-002		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0388-004	grc	704	Acta Pauli	Acta Pauli et Theclae	GLAUx, after el.wikisource.org · 2nd c. AD	0388-004		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0388-005	grc	139	Acta Pauli	Acta Pauli et Theclae	GLAUx, after el.wikisource.org · 2nd c. AD	0388-005		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0284-001	grc	382	Aelius Aristides	Εἰς Δία	GLAUx, after Perseus · 2nd c. AD	0284-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-002	grc	418	Aelius Aristides	Ἀθηνᾶ	GLAUx, after Perseus · 2nd c. AD	0284-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-003	grc	635	Aelius Aristides	Ἰσθμικὸς εἰς Ποσειδῶνα	GLAUx, after Perseus · 2nd c. AD	0284-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-004	grc	140	Aelius Aristides	Διόνυσος	GLAUx, after Perseus · 2nd c. AD	0284-004		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-005	grc	273	Aelius Aristides	Ἡρακλῆς	GLAUx, after Perseus · 2nd c. AD	0284-005		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-006	grc	225	Aelius Aristides	Λαλιὰ εἰς Ἀσκληπιόν	GLAUx, after Perseus · 2nd c. AD	0284-006		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-007	grc	284	Aelius Aristides	Ἀσκληπιάδαι	GLAUx, after Perseus · 2nd c. AD	0284-007		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-008	grc	490	Aelius Aristides	Εἰς τὸν Σάραπιν	GLAUx, after Perseus · 2nd c. AD	0284-008		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-009	grc	534	Aelius Aristides	Εἰς βασιλέα	GLAUx, after Perseus · 2nd c. AD	0284-009		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-010	grc	388	Aelius Aristides	Ἀπελλᾶ γενεθλιακός	GLAUx, after Perseus · 2nd c. AD	0284-010		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-011	grc	242	Aelius Aristides	Εἰς Ἐτεωνέα ἐπικήδειος	GLAUx, after Perseus · 2nd c. AD	0284-011		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-012	grc	505	Aelius Aristides	Ἐπὶ Ἀλεξάνδρῳ ἐπιτάφιος	GLAUx, after Perseus · 2nd c. AD	0284-012		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-013	grc	5335	Aelius Aristides	Παναθηναϊκός	GLAUx, after Perseus · 2nd c. AD	0284-013		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-014	grc	1575	Aelius Aristides	Ῥώμης ἐγκώμιον	GLAUx, after Perseus · 2nd c. AD	0284-014		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-015	grc	347	Aelius Aristides	Σμυρναϊκὸς πολιτικός	GLAUx, after Perseus · 2nd c. AD	0284-015		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-016	grc	597	Aelius Aristides	Πανηγυρικὸς ἐν Κυζίκῳ περὶ τοῦ ναοῦ	GLAUx, after Perseus · 2nd c. AD	0284-016		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-017	grc	214	Aelius Aristides	Εἰς τὸ Αἰγαῖον πέλαγος	GLAUx, after Perseus · 2nd c. AD	0284-017		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-018	grc	235	Aelius Aristides	Εἰς τὸ φρέαρ τοῦ Ἀσκληπιοῦ	GLAUx, after Perseus · 2nd c. AD	0284-018		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-019	grc	189	Aelius Aristides	Ἐλευσίνιος	GLAUx, after Perseus · 2nd c. AD	0284-019		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-020	grc	142	Aelius Aristides	Μονῳδία ἐπὶ Σμύρνῃ	GLAUx, after Perseus · 2nd c. AD	0284-020		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-021	grc	312	Aelius Aristides	Παλινῳδία ἐπὶ Σμύρνῃ καὶ τῷ ταύτης ἀνοικισμῷ	GLAUx, after Perseus · 2nd c. AD	0284-021		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-022	grc	207	Aelius Aristides	Προσφωνητικός Σμυρναϊκός	GLAUx, after Perseus · 2nd c. AD	0284-022		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-023	grc	976	Aelius Aristides	Ἱεροὶ λόγοι αʹ	GLAUx, after Perseus · 2nd c. AD	0284-023		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-024	grc	1078	Aelius Aristides	Ἱεροὶ λόγοι βʹ	GLAUx, after Perseus · 2nd c. AD	0284-024		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-025	grc	658	Aelius Aristides	Ἱεροὶ λόγοι γʹ	GLAUx, after Perseus · 2nd c. AD	0284-025		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-026	grc	1492	Aelius Aristides	Ἱεροὶ λόγοι δʹ	GLAUx, after Perseus · 2nd c. AD	0284-026		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-027	grc	834	Aelius Aristides	Ἱεροὶ λόγοι εʹ	GLAUx, after Perseus · 2nd c. AD	0284-027		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-028	grc	25	Aelius Aristides	Ἱεροὶ λόγοι ςʹ	GLAUx, after Perseus · 2nd c. AD	0284-028		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-029	grc	722	Aelius Aristides	Περὶ τοῦ πέμπειν βοήθειαν τοῖς ἐν Σικελίᾳ	GLAUx, after Perseus · 2nd c. AD	0284-029		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-030	grc	836	Aelius Aristides	Εἰς τὸ ἐναντίον	GLAUx, after Perseus · 2nd c. AD	0284-030		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-031	grc	441	Aelius Aristides	Ὑπὲρ τῆς πρὸς Λακεδαιμονίους εἰρήνης	GLAUx, after Perseus · 2nd c. AD	0284-031		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-032	grc	380	Aelius Aristides	Ὑπὲρ τῆς πρὸς Ἀθηναίους εἰρήνης	GLAUx, after Perseus · 2nd c. AD	0284-032		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-033	grc	1082	Aelius Aristides	Λευκτρικὸς αʹ	GLAUx, after Perseus · 2nd c. AD	0284-033		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-034	grc	1145	Aelius Aristides	Λευκτρικὸς βʹ	GLAUx, after Perseus · 2nd c. AD	0284-034		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-035	grc	497	Aelius Aristides	Λευκτρικὸς γʹ	GLAUx, after Perseus · 2nd c. AD	0284-035		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-036	grc	463	Aelius Aristides	Λευκτρικὸς δʹ	GLAUx, after Perseus · 2nd c. AD	0284-036		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-037	grc	609	Aelius Aristides	Λευκτρικὸς εʹ	GLAUx, after Perseus · 2nd c. AD	0284-037		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-038	grc	757	Aelius Aristides	Συμμαχικὸς αʹ	GLAUx, after Perseus · 2nd c. AD	0284-038		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-039	grc	789	Aelius Aristides	Συμμαχικὸς βʹ	GLAUx, after Perseus · 2nd c. AD	0284-039		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-040	grc	399	Aelius Aristides	Συμβουλευτικὸς περὶ τοῦ μὴ δεῖν κωμῳδεῖν	GLAUx, after Perseus · 2nd c. AD	0284-040		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-041	grc	224	Aelius Aristides	Ἐπιστολὴ περὶ Σμύρνης	GLAUx, after Perseus · 2nd c. AD	0284-041		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-042	grc	1197	Aelius Aristides	Περὶ ὁμονοίας ταῖς πόλεσιν	GLAUx, after Perseus · 2nd c. AD	0284-042		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-043	grc	985	Aelius Aristides	Ῥοδιακός	GLAUx, after Perseus · 2nd c. AD	0284-043		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-044	grc	811	Aelius Aristides	Ῥοδίοις περὶ ὁμονοίας	GLAUx, after Perseus · 2nd c. AD	0284-044		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-045	grc	5723	Aelius Aristides	Πρὸς Πλάτωνα περὶ ῥητορικῆς	GLAUx, after Perseus · 2nd c. AD	0284-045		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-046	grc	9707	Aelius Aristides	Πρὸς Πλάτωνα ὑπὲρ τῶν τεττάρων	GLAUx, after Perseus · 2nd c. AD	0284-046		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-047	grc	823	Aelius Aristides	Πρὸς Καπίτωνα	GLAUx, after Perseus · 2nd c. AD	0284-047		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-048	grc	2014	Aelius Aristides	Αἰγύπτιος	GLAUx, after Perseus · 2nd c. AD	0284-048		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-049	grc	2153	Aelius Aristides	Περὶ τοῦ παραφθέγματος	GLAUx, after Perseus · 2nd c. AD	0284-049		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-050	grc	777	Aelius Aristides	Κατὰ τῶν ἐξορχουμένων	GLAUx, after Perseus · 2nd c. AD	0284-050		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-051	grc	424	Aelius Aristides	Πρὸς τοὺς αἰτιωμένους ὅτι μὴ μελετῴη	GLAUx, after Perseus · 2nd c. AD	0284-051		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-052	grc	651	Aelius Aristides	Πρεσβευτικὸς πρὸς Ἀχιλλέα	GLAUx, after Perseus · 2nd c. AD	0284-052		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-053	grc	1700	Aelius Aristides	Πρὸς Δημοσθένη περὶ ἀτελείας	GLAUx, after Perseus · 2nd c. AD	0284-053		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-054	grc	2049	Aelius Aristides	Πρὸς Λεπτίνην ὑπὲρ ἀτελείας	GLAUx, after Perseus · 2nd c. AD	0284-054		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-055	grc	66	Aelius Aristides	Πανηγυρικὸς ἐπὶ τῷ ὕδατι ἐν Περγάμῳ	GLAUx, after Perseus · 2nd c. AD	0284-055		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0284-056	grc	4476	Aelius Aristides	Ars rhetorica	GLAUx, after Perseus · 2nd c. AD	0284-056		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0719-001	grc	1898	Aretaeus	De causis et signis acutorum morborum libri duo	GLAUx, after Perseus · 2nd c. AD	0719-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0719-002	grc	3470	Aretaeus	De causis et signis diuturnorum morborum libri duo	GLAUx, after Perseus · 2nd c. AD	0719-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0719-003	grc	3211	Aretaeus	De curatione acutorum morborum libri duo	GLAUx, after Perseus · 2nd c. AD	0719-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0719-004	grc	1615	Aretaeus	De curatione diuturnorum morborum libri duo	GLAUx, after Perseus · 2nd c. AD	0719-004		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1205-001	grc	2169	Athenagoras	Legatio sive Supplicatio pro Christianis	GLAUx, after First1K · 2nd c. AD	1205-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.1205-002	grc	1657	Athenagoras	De resurrectione	GLAUx, after First1K · 2nd c. AD	1205-002		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0614-001	grc	2298	Valerius Babrius	Mythiambi Aesopici	GLAUx, after First1K · 2nd c. AD	0614-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.1252-002	grc	450	Certamen Homeri Et Hesiodi	Certamen Homeri et Hesiodi	GLAUx, after First1K · 2nd c. AD	1252-002		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0554-001	grc	6916	Chariton	De Chaerea et Callirhoe	GLAUx, after Perseus · 2nd c. AD · syntax by hand: Pedalion Trees	0554-001		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: Perseus, CC BY-SA 4.0
glaux.0361-001	grc	689	Cleonides	Introductio harmonica	GLAUx, after First1K · 2nd c. AD	0361-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.1311-001	grc	434	Didache Xii Apostolorum	Διδαχαὶ τῶν ἀποστολῶν	GLAUx, after First1K · 2nd c. AD	1311-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.1350-001	grc	509	Epistula Ad Diognetum	Epistula ad Diognetum	GLAUx, after github.com · 2nd c. AD	1350-001		GLAUx, Alek Keersmaekers, KU Leuven; text: github.com, CC BY-SA 4.0
glaux.0186-005	grc	11	Marcus Cornelius Fronto	Epigrammata	GLAUx, after Perseus · 2nd c. AD	0186-005		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0057-001	grc	957	Galenus	Adhortatio ad artes addiscendas	GLAUx, after First1K · 2nd c. AD	0057-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-002	grc	360	Galenus	De optima doctrina	GLAUx, after First1K · 2nd c. AD	0057-002		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-003	grc	273	Galenus	Quod optimus medicus sit quoque philosophus	GLAUx, after First1K · 2nd c. AD	0057-003		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-004	grc	1225	Galenus	De sectis ad eos qui introducuntur	GLAUx, after First1K · 2nd c. AD	0057-004		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-006	grc	2320	Galenus	De constitutione artis medicae ad Patrophilum	GLAUx, after First1K · 2nd c. AD	0057-006		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-007	grc	3134	Galenus	Ars medica	GLAUx, after First1K · 2nd c. AD	0057-007		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-008	grc	2649	Galenus	De elementis ex Hippocrate libri ii	GLAUx, after First1K · 2nd c. AD	0057-008		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-009	grc	5411	Galenus	De temperamentis libri iii	GLAUx, after First1K · 2nd c. AD	0057-009		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-010	grc	6129	Galenus	De naturalibus facultatibus	GLAUx, after First1K · 2nd c. AD	0057-010		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-011	grc	14777	Galenus	De anatomicis administrationibus libri ix	GLAUx, after First1K · 2nd c. AD	0057-011		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-012	grc	1311	Galenus	De ossibus ad tirones	GLAUx, after First1K · 2nd c. AD	0057-012		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-013	grc	1398	Galenus	De venarum arteriarumque dissectione	GLAUx, after First1K · 2nd c. AD	0057-013		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-014	grc	667	Galenus	De nervorum dissectione	GLAUx, after First1K · 2nd c. AD	0057-014		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-015	grc	798	Galenus	De instrumento odoratus	GLAUx, after First1K · 2nd c. AD	0057-015		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-016	grc	622	Galenus	De uteri dissectione	GLAUx, after First1K · 2nd c. AD	0057-016		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-017	grc	36755	Galenus	De usu partium	GLAUx, after First1K · 2nd c. AD	0057-017		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-018	grc	2833	Galenus	De motu musculorum libri ii	GLAUx, after First1K · 2nd c. AD	0057-018		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-019	grc	1182	Galenus	De victu attenuante	GLAUx, after First1K · 2nd c. AD	0057-019		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-020	grc	1165	Galenus	De utilitate respirationis liber	GLAUx, after First1K · 2nd c. AD	0057-020		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-021	grc	3952	Galenus	De semine libri ii	GLAUx, after First1K · 2nd c. AD	0057-021		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-022	grc	1461	Galenus	De foetuum formatione libellus	GLAUx, after First1K · 2nd c. AD	0057-022		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-023	grc	906	Galenus	An in arteriis natura sanguis contineatur	GLAUx, after First1K · 2nd c. AD	0057-023		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-024	grc	337	Galenus	De optima corporis nostri constitutione	GLAUx, after First1K · 2nd c. AD	0057-024		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-025	grc	158	Galenus	De bono habitu liber	GLAUx, after First1K · 2nd c. AD · syntax by hand: Pedalion Trees	0057-025		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: First1K, CC BY-SA 4.0
glaux.0057-027	grc	1608	Galenus	Quod animi mores corporis temperamenta sequantur	GLAUx, after First1K · 2nd c. AD	0057-027		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-028	grc	1601	Galenus	De propriorum animi cuiuslibet affectuum dignotione et curatione	GLAUx, after First1K · 2nd c. AD	0057-028		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-029	grc	1215	Galenus	De animi cuiuslibet peccatorum dignotione et curatione	GLAUx, after First1K · 2nd c. AD	0057-029		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-030	grc	1193	Galenus	De atra bile	GLAUx, after First1K · 2nd c. AD	0057-030		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-031	grc	847	Galenus	De usu pulsuum	GLAUx, after First1K · 2nd c. AD	0057-031		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-032	grc	18098	Galenus	De placitis Hippocratis et Platonis	GLAUx, after First1K · 2nd c. AD	0057-032		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-034	grc	332	Galenus	De parvae pilae exercitio	GLAUx, after First1K · 2nd c. AD · syntax by hand: Pedalion Trees	0057-034		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: First1K, CC BY-SA 4.0
glaux.0057-035	grc	108	Galenus	De venereis	GLAUx, after First1K · 2nd c. AD	0057-035		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-036	grc	12824	Galenus	De sanitate tuenda libri vi	GLAUx, after First1K · 2nd c. AD	0057-036		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-038	grc	1944	Galenus	De rebus boni malique suci	GLAUx, after First1K · 2nd c. AD	0057-038		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-039	grc	429	Galenus	De ptisana	GLAUx, after First1K · 2nd c. AD	0057-039		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-040	grc	93	Galenus	De dignotione ex insomniis	GLAUx, after First1K · 2nd c. AD	0057-040		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-041	grc	1270	Galenus	De morborum differentiis	GLAUx, after First1K · 2nd c. AD	0057-041		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-042	grc	1143	Galenus	De causis morborum liber	GLAUx, after First1K · 2nd c. AD	0057-042		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-043	grc	1257	Galenus	De symptomatum differentiis liber	GLAUx, after First1K · 2nd c. AD	0057-043		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-044	grc	5542	Galenus	De symptomatum causis libri iii	GLAUx, after First1K · 2nd c. AD	0057-044		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-045	grc	3949	Galenus	De differentiis febrium libri ii	GLAUx, after First1K · 2nd c. AD	0057-045		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-046	grc	1004	Galenus	De morborum temporibus liber	GLAUx, after First1K · 2nd c. AD	0057-046		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-047	grc	678	Galenus	De totius morbi temporibus liber	GLAUx, after First1K · 2nd c. AD	0057-047		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-048	grc	300	Galenus	De typis liber	GLAUx, after First1K · 2nd c. AD	0057-048		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-049	grc	1039	Galenus	Adversus eos qui de typis scripserunt vel de circuitibus	GLAUx, after First1K · 2nd c. AD	0057-049		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-050	grc	2137	Galenus	De plenitudine liber	GLAUx, after First1K · 2nd c. AD	0057-050		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-051	grc	1740	Galenus	De tremore, palpitatione, convulsione et rigore liber	GLAUx, after First1K · 2nd c. AD	0057-051		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-052	grc	651	Galenus	De comate secundum Hippocratem liber	GLAUx, after First1K · 2nd c. AD	0057-052		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-053	grc	1099	Galenus	De marcore liber	GLAUx, after First1K · 2nd c. AD	0057-053		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-054	grc	802	Galenus	De tumoribus praeter naturam	GLAUx, after First1K · 2nd c. AD	0057-054		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-055	grc	597	Galenus	De inaequali intemperie liber	GLAUx, after First1K · 2nd c. AD	0057-055		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-056	grc	6103	Galenus	De difficultate respirationis libri iii	GLAUx, after First1K · 2nd c. AD	0057-056		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-057	grc	13210	Galenus	De locis affectis libri vi	GLAUx, after First1K · 2nd c. AD	0057-057		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-058	grc	1133	Galenus	De pulsibus libellus ad tirones	GLAUx, after First1K · 2nd c. AD	0057-058		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-059	grc	8125	Galenus	De differentia pulsuum libri iv	GLAUx, after First1K · 2nd c. AD	0057-059		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-060	grc	5930	Galenus	De dignoscendis pulsibus libri iv	GLAUx, after First1K · 2nd c. AD	0057-060		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-061	grc	6012	Galenus	De causis pulsuum libri iv	GLAUx, after First1K · 2nd c. AD	0057-061		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-062	grc	6770	Galenus	De praesagitione ex pulsibus libri iv	GLAUx, after First1K · 2nd c. AD	0057-062		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-063	grc	2909	Galenus	Synopsis librorum suorum de pulsibus	GLAUx, after First1K · 2nd c. AD	0057-063		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-064	grc	6436	Galenus	De crisibus libri iii	GLAUx, after First1K · 2nd c. AD	0057-064		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-065	grc	5122	Galenus	De diebus decretoriis libri iii	GLAUx, after First1K · 2nd c. AD	0057-065		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-066	grc	29562	Galenus	De methodo medendi libri xiv	GLAUx, after First1K · 2nd c. AD	0057-066		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-067	grc	4250	Galenus	Ad Glauconem de medendi methodo libri ii	GLAUx, after First1K · 2nd c. AD	0057-067		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-068	grc	1129	Galenus	De venae sectione adversus Erasistratum	GLAUx, after First1K · 2nd c. AD	0057-068		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-069	grc	1692	Galenus	De venae sectione adversus Erasistrateos Romae degentes	GLAUx, after First1K · 2nd c. AD	0057-069		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-070	grc	1874	Galenus	De curandi ratione per venae sectionem	GLAUx, after First1K · 2nd c. AD	0057-070		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-071	grc	132	Galenus	De hirudinibus, revulsione, cucurbitula, incisione et scarificatione	GLAUx, after First1K · 2nd c. AD	0057-071		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-072	grc	557	Galenus	De purgantium medicamentorum facultate	GLAUx, after First1K · 2nd c. AD	0057-072		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-073	grc	371	Galenus	Quos quibus catharticis medicamentis et quando purgare oporteat	GLAUx, after First1K · 2nd c. AD	0057-073		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-074	grc	601	Galenus	Pro puero epileptico consilium	GLAUx, after First1K · 2nd c. AD	0057-074		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-075	grc	24674	Galenus	De simplicium medicamentorum temperamentis ac facultatibus libri xi	GLAUx, after First1K · 2nd c. AD	0057-075		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-076	grc	27921	Galenus	De compositione medicamentorum secundum locos libri x	GLAUx, after First1K · 2nd c. AD	0057-076		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-077	grc	20242	Galenus	De compositione medicamentorum per genera libri vii	GLAUx, after First1K · 2nd c. AD	0057-077		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-078	grc	5634	Galenus	De antidotis libri ii	GLAUx, after First1K · 2nd c. AD	0057-078		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-079	grc	2431	Galenus	De theriaca ad Pisonem	GLAUx, after First1K · 2nd c. AD	0057-079		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-081	grc	1593	Galenus	Institutio logica	GLAUx, after First1K · 2nd c. AD	0057-081		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-082	grc	489	Galenus	De sophismatis seu captionibus penes dictionem	GLAUx, after First1K · 2nd c. AD	0057-082		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-083	grc	2076	Galenus	De praenotione ad Posthumum	GLAUx, after First1K · 2nd c. AD	0057-083		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-084	grc	266	Galenus	De substantia facultatum naturalium fragmentum	GLAUx, after First1K · 2nd c. AD	0057-084		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-085	grc	4593	Galenus	In Hippocratis de natura hominis librum commentarii iii	GLAUx, after First1K · 2nd c. AD	0057-085		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-086	grc	1239	Galenus	In Hippocratis vel Polybi opus de salubri victus ratione privatorum commentarius	GLAUx, after First1K · 2nd c. AD	0057-086		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-087	grc	12611	Galenus	In Hippocratis de victu acutorum commentaria iv	GLAUx, after First1K · 2nd c. AD	0057-087		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-089	grc	29616	Galenus	In Hippocratis librum primum epidemiarum commentarii iii	GLAUx, after First1K · 2nd c. AD	0057-089		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-092	grc	18019	Galenus	In Hippocratis aphorismos commentarii vii	GLAUx, after First1K · 2nd c. AD	0057-092		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-093	grc	1396	Galenus	Adversus Lycum libellus	GLAUx, after First1K · 2nd c. AD	0057-093		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-094	grc	1431	Galenus	Adversus ea quae a Juliano in Hippocratis aphorismos enuntiata sunt libellus	GLAUx, after First1K · 2nd c. AD	0057-094		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-095	grc	9628	Galenus	In Hippocratis librum de articulis et Galeni in eum commentarii iv	GLAUx, after First1K · 2nd c. AD	0057-095		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-096	grc	1839	Galenus	De humero iis modis prolapso quos Hippocrates non vidit	GLAUx, after First1K · 2nd c. AD	0057-096		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-099	grc	7968	Galenus	In Hippocratis prognosticum commentaria iii	GLAUx, after First1K · 2nd c. AD	0057-099		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-100	grc	7763	Galenus	In Hippocratis librum de fracturis commentarii iii	GLAUx, after First1K · 2nd c. AD	0057-100		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-101	grc	7707	Galenus	In Hippocratis librum de officina medici commentarii iii	GLAUx, after First1K · 2nd c. AD	0057-101		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-102	grc	2662	Galenus	De musculorum dissectione ad tirones	GLAUx, after First1K · 2nd c. AD	0057-102		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-103	grc	740	Galenus	De consuetudinibus	GLAUx, after First1K · 2nd c. AD	0057-103		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-107	grc	194	Galenus	De experientia medica	GLAUx, after First1K · 2nd c. AD	0057-107		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-111	grc	620	Galenus	Quod qualitates incorporeae sint	GLAUx, after First1K · 2nd c. AD	0057-111		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0057-114	grc	128	Galenus	De causis respirationis	GLAUx, after First1K · 2nd c. AD	0057-114		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.1419-001	grc	5282	Hermas	Pastor	GLAUx, after github.com · 2nd c. AD	1419-001		GLAUx, Alek Keersmaekers, KU Leuven; text: github.com, CC BY-SA 4.0
glaux.0087-004	grc	805	Aelius Herodianus et Pseudo-Herodianus	Περὶ διχρόνων	GLAUx, after First1K · 2nd c. AD	0087-004		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0561-001	grc	3768	Longus	Daphnis et Chloe	GLAUx, after Perseus · 2nd c. AD · syntax by hand: Pedalion Trees	0561-001		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: Perseus, CC BY-SA 4.0
glaux.0062-001	grc	544	Lucianus	Phalaris	GLAUx, after Perseus · 2nd c. AD	0062-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-002	grc	180	Lucianus	Hippias	GLAUx, after Perseus · 2nd c. AD	0062-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-003	grc	196	Lucianus	Bacchus	GLAUx, after Perseus · 2nd c. AD	0062-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-004	grc	144	Lucianus	Hercules	GLAUx, after Perseus · 2nd c. AD	0062-004		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-005	grc	116	Lucianus	Electrum	GLAUx, after Perseus · 2nd c. AD	0062-005		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-006	grc	222	Lucianus	Muscae encomium	GLAUx, after Perseus · 2nd c. AD	0062-006		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-007	grc	759	Lucianus	Nigrinus	GLAUx, after Perseus · 2nd c. AD	0062-007		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-008	grc	632	Lucianus	Demonax	GLAUx, after Perseus · 2nd c. AD	0062-008		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-009	grc	576	Lucianus	De domo	GLAUx, after Perseus · 2nd c. AD	0062-009		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-010	grc	178	Lucianus	Patriae encomium	GLAUx, after Perseus · 2nd c. AD	0062-010		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-011	grc	388	Lucianus	Macrobii	GLAUx, after Perseus · 2nd c. AD	0062-011		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-012	grc	2109	Lucianus	Verae historiae	GLAUx, after Perseus · 2nd c. AD · syntax by hand: Harrington Trees	0062-012		GLAUx, Alek Keersmaekers, KU Leuven; Harrington Trees; text: Perseus, CC BY-SA 4.0
glaux.0062-013	grc	584	Lucianus	Calumniae non temere credendum	GLAUx, after Perseus · 2nd c. AD	0062-013		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-014	grc	217	Lucianus	Lis consonantium	GLAUx, after Perseus · 2nd c. AD · syntax by hand: Pedalion Trees	0062-014		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: Perseus, CC BY-SA 4.0
glaux.0062-015	grc	914	Lucianus	Symposium	GLAUx, after Perseus · 2nd c. AD · syntax by hand: Pedalion Trees	0062-015		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: Perseus, CC BY-SA 4.0
glaux.0062-016	grc	759	Lucianus	Cataplus	GLAUx, after Perseus · 2nd c. AD	0062-016		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-017	grc	435	Lucianus	Juppiter confutatus	GLAUx, after Perseus · 2nd c. AD	0062-017		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-018	grc	1258	Lucianus	Juppiter tragoedus	GLAUx, after Perseus · 2nd c. AD	0062-018		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-019	grc	1072	Lucianus	Gallus	GLAUx, after Perseus · 2nd c. AD	0062-019		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-020	grc	453	Lucianus	Prometheus	GLAUx, after Perseus · 2nd c. AD · syntax by hand: Pedalion Trees	0062-020		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: Perseus, CC BY-SA 4.0
glaux.0062-021	grc	1000	Lucianus	Icaromenippus	GLAUx, after Perseus · 2nd c. AD	0062-021		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-022	grc	1128	Lucianus	Timon	GLAUx, after Perseus · 2nd c. AD	0062-022		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-023	grc	792	Lucianus	Charon sive contemplantes	GLAUx, after Perseus · 2nd c. AD	0062-023		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-024	grc	675	Lucianus	Vitarum auctio	GLAUx, after Perseus · 2nd c. AD	0062-024		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-025	grc	1212	Lucianus	Revivescentes sive piscator	GLAUx, after Perseus · 2nd c. AD	0062-025		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-026	grc	1072	Lucianus	Bis accusatus sive tribunalia	GLAUx, after Perseus · 2nd c. AD	0062-026		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-027	grc	329	Lucianus	De sacrificiis	GLAUx, after Perseus · 2nd c. AD	0062-027		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-028	grc	715	Lucianus	Adversus indoctum et libros multos ementem	GLAUx, after Perseus · 2nd c. AD	0062-028		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-029	grc	347	Lucianus	Somnium sive vita Luciani	GLAUx, after Perseus · 2nd c. AD	0062-029		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-030	grc	1229	Lucianus	De parasito sive artem esse parasiticam	GLAUx, after Perseus · 2nd c. AD	0062-030		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-031	grc	1246	Lucianus	Philopseudes sive incredulus	GLAUx, after Perseus · 2nd c. AD · syntax by hand: Pedalion Trees	0062-031		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: Perseus, CC BY-SA 4.0
glaux.0062-032	grc	391	Lucianus	Dearum judicium	GLAUx, after Perseus · 2nd c. AD	0062-032		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-033	grc	1335	Lucianus	De mercede conductis potentium familiaribus	GLAUx, after Perseus · 2nd c. AD	0062-033		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-034	grc	1186	Lucianus	Anacharsis	GLAUx, after Perseus · 2nd c. AD	0062-034		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-035	grc	617	Lucianus	Menippus sive necyomantia	GLAUx, after Perseus · 2nd c. AD	0062-035		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-036	grc	329	Lucianus	De luctu	GLAUx, after Perseus · 2nd c. AD	0062-036		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-037	grc	665	Lucianus	Rhetorum praeceptor	GLAUx, after Perseus · 2nd c. AD	0062-037		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-038	grc	1308	Lucianus	Alexander	GLAUx, after Perseus · 2nd c. AD	0062-038		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-039	grc	610	Lucianus	Imagines	GLAUx, after Perseus · 2nd c. AD	0062-039		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-040	grc	675	Lucianus	Pro imaginibus	GLAUx, after Perseus · 2nd c. AD	0062-040		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-041	grc	1179	Lucianus	De Syria dea	GLAUx, after Perseus · 2nd c. AD	0062-041		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-042	grc	797	Lucianus	De morte Peregrini	GLAUx, after Perseus · 2nd c. AD	0062-042		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-043	grc	609	Lucianus	Fugitivi	GLAUx, after Perseus · 2nd c. AD	0062-043		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-044	grc	1845	Lucianus	Toxaris vel amicitia	GLAUx, after Perseus · 2nd c. AD	0062-044		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-045	grc	1313	Lucianus	De saltatione	GLAUx, after Perseus · 2nd c. AD	0062-045		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-046	grc	557	Lucianus	Lexiphanes	GLAUx, after Perseus · 2nd c. AD	0062-046		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-047	grc	248	Lucianus	Eunuchus	GLAUx, after Perseus · 2nd c. AD	0062-047		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-048	grc	367	Lucianus	De astrologia	GLAUx, after Perseus · 2nd c. AD	0062-048		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-049	grc	749	Lucianus	Pseudologista	GLAUx, after Perseus · 2nd c. AD	0062-049		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-050	grc	354	Lucianus	Deorum concilium	GLAUx, after Perseus · 2nd c. AD	0062-050		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-051	grc	560	Lucianus	Tyrannicida	GLAUx, after Perseus · 2nd c. AD	0062-051		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-052	grc	916	Lucianus	Abdicatus	GLAUx, after Perseus · 2nd c. AD	0062-052		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-053	grc	1437	Lucianus	Quomodo historia conscribenda sit	GLAUx, after Perseus · 2nd c. AD	0062-053		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-054	grc	176	Lucianus	Dipsades	GLAUx, after Perseus · 2nd c. AD	0062-054		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-055	grc	987	Lucianus	Saturnalia	GLAUx, after Perseus · 2nd c. AD	0062-055		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-056	grc	174	Lucianus	Herodotus	GLAUx, after Perseus · 2nd c. AD	0062-056		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-057	grc	298	Lucianus	Zeuxis	GLAUx, after Perseus · 2nd c. AD	0062-057		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-058	grc	309	Lucianus	Pro lapsu inter salutandum	GLAUx, after Perseus · 2nd c. AD	0062-058		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-059	grc	387	Lucianus	Apologia	GLAUx, after Perseus · 2nd c. AD	0062-059		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-060	grc	186	Lucianus	Harmonides	GLAUx, after Perseus · 2nd c. AD	0062-060		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-061	grc	175	Lucianus	Hesiodus	GLAUx, after Perseus · 2nd c. AD	0062-061		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-062	grc	357	Lucianus	Scytha	GLAUx, after Perseus · 2nd c. AD	0062-062		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-063	grc	2700	Lucianus	Hermotimus	GLAUx, after Perseus · 2nd c. AD	0062-063		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-064	grc	191	Lucianus	Prometheus es in verbis	GLAUx, after Perseus · 2nd c. AD	0062-064		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-065	grc	1014	Lucianus	Navigium	GLAUx, after Perseus · 2nd c. AD	0062-065		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-066	grc	2181	Lucianus	Dialogi mortuorum	GLAUx, after Perseus · 2nd c. AD	0062-066		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-067	grc	776	Lucianus	Dialogi marini	GLAUx, after Perseus · 2nd c. AD	0062-067		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-068	grc	1478	Lucianus	Dialogi deorum	GLAUx, after Perseus · 2nd c. AD	0062-068		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-069	grc	1581	Lucianus	Dialogi meretricii	GLAUx, after Perseus · 2nd c. AD	0062-069		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-070	grc	386	Lucianus	Soloecista	GLAUx, after Perseus · 2nd c. AD	0062-070		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0062-071	grc	356	Lucianus	Podagra	GLAUx, after Perseus · 2nd c. AD	0062-071		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0562-001	grc	5647	Marcus Aurelius Antoninus Imperator	Τὰ εἰς ἑαυτόν	GLAUx, after Perseus · 2nd c. AD	0562-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1487-001	grc	758	Maximus Astrologus	Περὶ καταρχῶν	GLAUx, after First1K · 2nd c. AD	1487-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.1487-002	grc	403	Maximus Astrologus	Περὶ καταρχῶν	GLAUx, after First1K · 2nd c. AD	1487-002		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0268-002	grc	21	Mesomedes	Epigrammata	GLAUx, after Perseus · 2nd c. AD	0268-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0358-001	grc	4531	Nicomachus	Introductio arithmetica	GLAUx, after First1K · 2nd c. AD	0358-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0358-002	grc	909	Nicomachus	Harmonicum enchiridion	GLAUx, after First1K · 2nd c. AD	0358-002		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0358-004	grc	439	Nicomachus	Excerpta	GLAUx, after First1K · 2nd c. AD	0358-004		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0358-005	grc	226	Nicomachus	Problemata arithmetica	GLAUx, after First1K · 2nd c. AD	0358-005		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0023-001	grc	4362	Oppianus	Halieutica	GLAUx, after Perseus · 2nd c. AD	0023-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0525-001	grc	40001	Pausanias	Graeciae descriptio	GLAUx, after Perseus · 2nd c. AD	0525-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0671-001	grc	1717	Philumenus	De venenatis animalibus eorumque remediis	GLAUx, after First1K · 2nd c. AD	0671-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.1271-002	grc	582	Pseudo-Clemens	Epistula ii ad Corinthios	GLAUx, after First1K · 2nd c. AD	1271-002		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0613-001	grc	3083	Pseudo-Demetrius	De elocutione	GLAUx, after Perseus · 2nd c. AD	0613-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0061-010	grc	209	Pseudo-Lucianus	Epigrammata	GLAUx, after Perseus · 2nd c. AD	0061-010		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0606-001	grc	275	Rufus	Ars rhetorica	GLAUx, after First1K · 2nd c. AD	0606-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0527-018	grc	2503	Septuaginta	Esdras ii	GLAUx, after el.wikisource.org · 2nd c. AD	0527-018		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.1766-001	grc	1952	Tatianus	Oratio ad Graecos	GLAUx, after Perseus · 2nd c. AD	1766-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1725-001	grc	4112	Theophilus	Ad Autolycum	GLAUx, after el.wikisource.org · 2nd c. AD	1725-001		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0098-001	grc	4012	Zenobius Sophista	Epitome collectionum Lucilli Tarrhaei et Didymi	GLAUx, after el.wikisource.org · 2nd c. AD	0098-001		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0384-002	grc	158	Acta Justini Et Septem Sodalium	Acta Justini et septem sodalium	GLAUx, after heiligenlexikon.de · 2nd c. AD to 3rd c. AD	0384-002	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; text: heiligenlexikon.de, CC BY-NC-SA 4.0
glaux.0391-001	grc	125	Acta Scillitanorum Martyrum	Acta Scillitanorum martyrum sive passio Sperati et sociorum	GLAUx, after hal-hprints.archives-ouvertes.fr · 2nd c. AD to 3rd c. AD	0391-001		GLAUx, Alek Keersmaekers, KU Leuven; text: hal-hprints.archives-ouvertes.fr, CC BY 4.0
glaux.0545-001	grc	19387	Claudius Aelianus	De natura animalium	GLAUx, after Perseus · 2nd c. AD to 3rd c. AD · syntax by hand: Pedalion Trees	0545-001		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: Perseus, CC BY-SA 4.0
glaux.0545-002	grc	7286	Claudius Aelianus	Varia historia	GLAUx, after Perseus · 2nd c. AD to 3rd c. AD	0545-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0545-003	grc	401	Claudius Aelianus	Epistulae rusticae	GLAUx, after Perseus · 2nd c. AD to 3rd c. AD	0545-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0732-001	grc	1863	Alexander	De mixtione	GLAUx, after First1K · 2nd c. AD to 3rd c. AD	0732-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0732-011	grc	6724	Alexander	De anima libri mantissa	GLAUx, after First1K · 2nd c. AD to 3rd c. AD	0732-011		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0732-012	grc	7631	Alexander	Ἀπορίαι καὶ λύσεις	GLAUx, after First1K · 2nd c. AD to 3rd c. AD	0732-012		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0008-001	grc	51852	Athenaeus	Deipnosophistae	GLAUx, after Perseus · 2nd c. AD to 3rd c. AD · syntax by hand: Vanessa Gorman's Ancient Greek Prose Dependency Treebanks	0008-001	CC-BY-NC-SA-4.0	GLAUx, Alek Keersmaekers, KU Leuven; Vanessa Gorman's Ancient Greek Prose Dependency Treebanks; text: Perseus, CC BY-SA 4.0
glaux.0141-002	grc	7	Athenaeus	Epigramma	GLAUx, after Perseus · 2nd c. AD to 3rd c. AD	0141-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0385-001	grc	35478	Cassius Dio	Historiae Romanae	GLAUx, after Perseus · 2nd c. AD to 3rd c. AD	0385-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0555-001	grc	4589	Clemens Alexandrinus	Protrepticus	GLAUx, after Perseus · 2nd c. AD to 3rd c. AD	0555-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0555-002	grc	11090	Clemens Alexandrinus	Paedagogus	GLAUx, after First1K · 2nd c. AD to 3rd c. AD	0555-002		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0555-003	grc	29	Clemens Alexandrinus	Hymnus Christi servatoris	GLAUx, after First1K · 2nd c. AD to 3rd c. AD	0555-003		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0555-005	grc	994	Clemens Alexandrinus	Eclogae propheticae	GLAUx, after First1K · 2nd c. AD to 3rd c. AD	0555-005		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0555-006	grc	1781	Clemens Alexandrinus	Quis dives salvetur	GLAUx, after Perseus · 2nd c. AD to 3rd c. AD	0555-006		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0555-007	grc	1486	Clemens Alexandrinus	Excerpta ex Theodoto	GLAUx, after First1K · 2nd c. AD to 3rd c. AD	0555-007		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0555-008	grc	128	Clemens Alexandrinus	Fragmenta	GLAUx, after Perseus · 2nd c. AD to 3rd c. AD	0555-008		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0592-001	grc	780	Hermogenes	Progymnasmata	GLAUx, after First1K · 2nd c. AD to 3rd c. AD	0592-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0592-002	grc	2032	Hermogenes	Περὶ στάσεων	GLAUx, after First1K · 2nd c. AD to 3rd c. AD	0592-002		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0592-003	grc	3954	Hermogenes	Περὶ εὑρέσεως	GLAUx, after First1K · 2nd c. AD to 3rd c. AD	0592-003		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0592-004	grc	7708	Hermogenes	Περὶ ἰδεῶν λόγου	GLAUx, after First1K · 2nd c. AD to 3rd c. AD	0592-004		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0592-005	grc	1254	Hermogenes	Περὶ μεθόδου δεινότητος	GLAUx, after First1K · 2nd c. AD to 3rd c. AD	0592-005		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0015-001	grc	8768	Herodianus	Ab excessu divi Marci	GLAUx, after First1K · 2nd c. AD to 3rd c. AD	0015-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0024-001	grc	2623	Oppianus	Cynegetica	GLAUx, after Perseus · 2nd c. AD to 3rd c. AD	0024-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.2042-001	grc	31155	Origenes	Contra Celsum	GLAUx, after Perseus · 2nd c. AD to 3rd c. AD	2042-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.2042-007	grc	2426	Origenes	Exhortatio ad martyrium	GLAUx, after Perseus · 2nd c. AD to 3rd c. AD	2042-007		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.2042-008	grc	5596	Origenes	De oratione	GLAUx, after Perseus · 2nd c. AD to 3rd c. AD	2042-008		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.2042-012	grc	31	Origenes	Fragmentum in Lamentationes	GLAUx, after First1K · 2nd c. AD to 3rd c. AD	2042-012		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0638-001	grc	16652	Flavius Philostratus	Vita Apollonii	GLAUx, after Perseus · 2nd c. AD to 3rd c. AD	0638-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0638-003	grc	5520	Flavius Philostratus	Vitae sophistarum	GLAUx, after Perseus · 2nd c. AD to 3rd c. AD	0638-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0638-004	grc	4168	Flavius Philostratus	Heroicus	GLAUx, after Perseus · 2nd c. AD to 3rd c. AD	0638-004		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0638-005	grc	189	Flavius Philostratus	Nero	GLAUx, after Perseus · 2nd c. AD to 3rd c. AD	0638-005		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0638-006	grc	1471	Flavius Philostratus	Epistulae et dialexeis	GLAUx, after Perseus · 2nd c. AD to 3rd c. AD	0638-006		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0638-007	grc	1448	Flavius Philostratus	De gymnastica	GLAUx, after Perseus · 2nd c. AD to 3rd c. AD	0638-007		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0638-009	grc	9	Flavius Philostratus	Epigramma	GLAUx, after Perseus · 2nd c. AD to 3rd c. AD	0638-009		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1600-001	grc	4343	Philostratus Major	Imagines	GLAUx, after Perseus · 2nd c. AD to 3rd c. AD	1600-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0094-002	grc	1474	Pseudo-Plutarchus	De musica	GLAUx, after Perseus · 2nd c. AD to 3rd c. AD	0094-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.1665-001	grc	62	Seniores Apud Irenaeum	Reliquiae plurium anonymorum	GLAUx, after First1K · 2nd c. AD to 3rd c. AD	1665-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.1702-001	grc	1270	Testamentum Jobi	Testamentum Jobi	GLAUx, after el.wikisource.org · 2nd c. AD to 3rd c. AD	1702-001		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0641-001	grc	3176	Xenophon	Ephesiaca	GLAUx, after Perseus · 2nd c. AD to 3rd c. AD	0641-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0090-001	grc	383	Agathemerus	Geographiae informatio	GLAUx, after Perseus · 3rd c. AD · syntax by hand: Pedalion Trees	0090-001		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: Perseus, CC BY-SA 4.0
glaux.1286-001	grc	442	Corpus Hermeticum	Poimandres	GLAUx, after el.wikisource.org · 3rd c. AD	1286-001		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.1286-002	grc	260	Corpus Hermeticum	Dialogus	GLAUx, after el.wikisource.org · 3rd c. AD	1286-002		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.1286-003	grc	58	Corpus Hermeticum	Hieros logos	GLAUx, after el.wikisource.org · 3rd c. AD	1286-003		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.1286-004	grc	171	Corpus Hermeticum	Πρὸς Τὰτ ὁ κρατὴρ ἢ μονάς	GLAUx, after el.wikisource.org · 3rd c. AD	1286-004		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.1286-005	grc	210	Corpus Hermeticum	Πρὸς Τὰτ υἱὸν ὅτι ἀφανὴς θεὸς φανερώτατός ἐστιν	GLAUx, after el.wikisource.org · 3rd c. AD	1286-005		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.1286-006	grc	148	Corpus Hermeticum	Ὅτι ἐν μόνῳ τῷ θεῷ τὸ ἀγαθόν ἐστιν, ἀλλαχόθι δὲ οὐδαμοῦ	GLAUx, after el.wikisource.org · 3rd c. AD	1286-006		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.1286-007	grc	47	Corpus Hermeticum	Ὅτι μέγιστον κακὸν ἐν ἀνθρώποις ἡ περὶ τοῦ θεοῦ ἀγνωσία	GLAUx, after el.wikisource.org · 3rd c. AD	1286-007		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.1286-010	grc	459	Corpus Hermeticum	Κλείς	GLAUx, after el.wikisource.org · 3rd c. AD	1286-010		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.0004-001	grc	21559	Diogenes Laertius	Vitae philosophorum	GLAUx, after Perseus · 3rd c. AD	0004-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0004-002	grc	205	Diogenes Laertius	Epigrammata	GLAUx, after Perseus · 3rd c. AD	0004-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.2063-005	grc	199	Gregorius Thaumaturgus	Epistula canonica	GLAUx, after el.orthodoxwiki.org · 3rd c. AD	2063-005		GLAUx, Alek Keersmaekers, KU Leuven; text: el.orthodoxwiki.org, CC BY-SA 2.5
glaux.0658-001	grc	14710	Heliodorus	Aethiopica	GLAUx, after First1K · 3rd c. AD	0658-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0658-002	grc	17	Heliodorus	Epigrammata	GLAUx, after Perseus · 3rd c. AD	0658-002		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.2115-060	grc	13450	Hippolytus	Refutatio omnium haeresium	GLAUx, after First1K · 3rd c. AD	2115-060		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.2178-001	grc	1041	Cassius Longinus	Ars rhetorica	GLAUx, after First1K · 3rd c. AD	2178-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.2178-002	grc	123	Cassius Longinus	Excerpta	GLAUx, after First1K · 3rd c. AD	2178-002		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.2583-001	grc	3794	Manetho	Apotelesmatica	GLAUx, after First1K · 3rd c. AD	2583-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0077-001	grc	1104	Periplus Maris Magni	Stadiasmus sive periplus Maris Magni	GLAUx, after First1K · 3rd c. AD	0077-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0652-001	grc	1329	Philostratus Junior	Imagines	GLAUx, after Perseus · 3rd c. AD	0652-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.2000-001	grc	40706	Plotinus	Enneades	GLAUx, after First1K · 3rd c. AD	2000-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.2034-002	grc	1081	Porphyrius	Vita Pythagorae	GLAUx, after First1K · 3rd c. AD	2034-002		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.2034-005	grc	856	Porphyrius	Ad Marcellam	GLAUx, after First1K · 3rd c. AD	2034-005		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.2034-008	grc	1429	Porphyrius	Sententiae ad intelligibilia ducentes	GLAUx, after el.wikisource.org · 3rd c. AD	2034-008		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.2046-001	grc	11391	Quintus	Posthomerica	GLAUx, after Perseus · 3rd c. AD	2046-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.2679-001	grc	1534	Testamentum Salomonis	Testamentum Salomonis	GLAUx, after el.wikisource.org · 3rd c. AD	2679-001		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.2679-002	grc	14	Testamentum Salomonis	Testamentum Salomonis	GLAUx, after el.wikisource.org · 3rd c. AD	2679-002		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.2027-001	grc	3618	Valerius Apsines	Ars rhetorica	GLAUx, after First1K · 3rd c. AD	2027-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.2027-002	grc	351	Valerius Apsines	Περὶ τῶν ἐσχηματισμένων προβλημάτων	GLAUx, after First1K · 3rd c. AD	2027-002		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.2135-001	grc	825	Alypius	Isagoge musica	GLAUx, after First1K · 3rd c. AD to 4th c. AD	2135-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.2243-001	grc	452	Apocalypsis Sedrach	Apocalypsis Sedrach	GLAUx, after el.wikisource.org · 3rd c. AD to 4th c. AD	2243-001		GLAUx, Alek Keersmaekers, KU Leuven; text: el.wikisource.org, CC BY-SA 3.0
glaux.2136-001	grc	678	Bacchius Geron	Isagoge artis musicae	GLAUx, after First1K · 3rd c. AD to 4th c. AD	2136-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.2137-001	grc	899	Gaudentius	Harmonica introductio	GLAUx, after First1K · 3rd c. AD to 4th c. AD	2137-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.2023-002	grc	4834	Iamblichus	Protrepticus	GLAUx, after First1K · 3rd c. AD to 4th c. AD	2023-002		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.2959-002	grc	1361	Methodius Episcopus	De Libero Arbitrio	GLAUx, after First1K · 3rd c. AD to 4th c. AD	2959-002		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.2959-005	grc	363	Methodius Episcopus	De Creatis (Fragmenta Ap. Photium, Bibl. Cod. 235)	GLAUx, after First1K · 3rd c. AD to 4th c. AD	2959-005		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0094-001	grc	1227	Pseudo-Plutarchus	De fluviis	GLAUx, after First1K · 3rd c. AD to 4th c. AD	0094-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.0094-003	grc	2893	Pseudo-Plutarchus	Placita philosophorum	GLAUx, after Perseus · 3rd c. AD to 4th c. AD	0094-003		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0647-001	grc	799	Triphiodorus	Ἅλωσις Ἰλίου	GLAUx, after Perseus · 3rd c. AD to 4th c. AD	0647-001		GLAUx, Alek Keersmaekers, KU Leuven; text: Perseus, CC BY-SA 4.0
glaux.0096-002b	grc	7996	Aesopus et Aesopica	Fabulae	GLAUx, after First1K · 8th c. BC to 8th c. AD · syntax by hand: Pedalion Trees	0096-002b		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: First1K, CC BY-SA 4.0
glaux.2003-001	grc	2154	Flavius Claudius Julianus Imperator	Ἐγκώμιον εἰς τὸν αὐτοκράτορα Κωνστάντιον	GLAUx, after Perseus · 4th c. AD · syntax by hand: Pedalion Trees	2003-001		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: Perseus, CC BY-SA 4.0
glaux.2236-001	grc	4339	Paeanius	Breviarium ab urbe condita	GLAUx, after First1K · 4th c. AD · syntax by hand: Pedalion Trees	2236-001		GLAUx, Alek Keersmaekers, KU Leuven; Pedalion Trees; text: First1K, CC BY-SA 4.0
glaux.1443-001	grc	1506	Ignatius	Epistulae vii genuinae	GLAUx, after First1K · 1st c. AD to 2nd c. AD	1443-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
glaux.1484-001	grc	505	Vitae Sancti Polycarpi	Epistula ecclesiae Smyrnensis de martyrio sancti Polycarpi	GLAUx, after First1K · 2nd c. AD	1484-001		GLAUx, Alek Keersmaekers, KU Leuven; text: First1K, CC BY-SA 4.0
''';
