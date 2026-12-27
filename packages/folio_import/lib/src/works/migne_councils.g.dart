// Made by tool/generate_works.py. Do not change by hand.

const rows = r'''
migne-councils.hispana-concilia	la	1403	Auctores varii	Collectio canonum Hispana: concilia	Migne, Patrologia Latina 84	%CONCILIUM|EPISTOLA VEL CONCILIUM,%,¶;229618|229617|229619|229611|229612|229613|229614|229615|229608|226761
migne-councils.hispana-epistolae-decretales	la	572	Auctores varii	Collectio canonum Hispana: epistolae decretales	Migne, Patrologia Latina 84	%[A-Z]+,%,¶;263865
migne-councils.hispana-excerpta-canonum	la	195	Auctores varii	Excerpta canonum	Migne, Patrologia Latina 84	LIBER,TITULUS,¶;226689
migne-councils.concilium-forojuliense	la	57	Auctores varii	Acta concilii Forojuliensis	Migne, Patrologia Latina 99	%,¶;230669
migne-councils.conventus-parisiensis	la	207	Auctores varii	Acta conventus Parisiensis de imaginibus	Migne, Patrologia Latina 98	CAPUT,¶,+CAPUT V:In libro XIX de Civitate,!skip PROLEGOMENA>CONVENTUS PARISIENSIS;229620
migne-councils.concilium-lemovicense-ii	la	137	Auctores varii	Acta concilii Lemovicensis II	Migne, Patrologia Latina 142	¶;230653
migne-councils.canones-hibernenses	la	40	Abedoc	Canones Hibernenses	Migne, Patrologia Latina 96	=,¶,!heads LIBRO|POST|INCIPIT|INCIPIUNT|ITEM|CANONES|FRAGMENTUM|HUC;196134
migne-councils.capitula-hibernensia	la	63	Abedoc	Capitula selecta ex collectione canonum Hibernensi	Migne, Patrologia Latina 96	LIBRO,CAPUT|CAP,¶;196136
migne-councils.canones-sub-edgardo	la	41	Auctor incertus	Canones editi sub Edgardo rege	Migne, Patrologia Latina 138	=,%,¶,!heads DE CONFESSIONE|MODUS|DE POENITENTIA|DE MAGNATIBUS|EADGARI;228920
migne-councils.formulae-veteres	la	73	Auctor incertus	Formulae veteres	Migne, Patrologia Latina 87	%,¶;227546
migne-councils.formulae-diversae	la	99	Auctores varii	Formulae diversae	Migne, Patrologia Latina 87	^%,¶;227547
migne-councils.liber-diurnus	la	169	Auctores varii	Liber diurnus Romanorum pontificum	Migne, Patrologia Latina 105	CAPUT,TITULUS,¶;210598
migne-councils.quesnelliana	la	638	Auctores varii	Codex canonum ecclesiasticorum (collectio Quesnelliana)	Migne, Patrologia Latina 56	CAPITULUM,%,¶;229982|225357
migne-councils.interpretatio-canonum-nicaenorum	la	87	Auctores varii	Vetus interpretatio Latina canonum Nicaenorum et Sardicensium	Migne, Patrologia Latina 56	=,%,¶,!skip ADMONITIO IN>INCIPIT CANON;225358
migne-councils.regula-tarnatensis	la	31	Auctor incertus	Regula Tarnatensis	Migne, Patrologia Latina 66	CAPUT|CAP,¶,+CAP. V:Qui signo dato;227191
migne-councils.regula-cujusdam-patris	la	20	Auctor incertus	Regula cujusdam patris ad monachos	Migne, Patrologia Latina 66	%,¶;227192
migne-councils.regula-ad-virgines	la	47	Auctor incertus	Regula cujusdam patris ad virgines	Migne, Patrologia Latina 88	CAPUT,¶;264098
migne-councils.regula-pauli-et-stephani	la	24	Paulus et Stephanus abbates	Regula ad monachos	Migne, Patrologia Latina 66	%,¶;172356
migne-councils.missale-mixtum	la	1590	Auctor incertus	Missale mixtum secundum regulam B. Isidori (Mozarabes)	Migne, Patrologia Latina 85	=,¶,!heads IN|FERIA|SABBATO|QUARTA FERIA|QUINTA FERIA|SEXTA FERIA|SECUNDA FERIA|TERTIA FERIA|TERTIO DIE|DOMINICO|DOMINICA|NATIVITAS|SANCTE RUFINE|OMNIUM OFFERENTIUM|INCIPIT SANCTORALE;226639|226640|226641|226645|226658|226659|226660|226661|226662|226663|226664|226665|226652
migne-councils.breviarium-gothicum	la	1829	Auctores varii	Breviarium Gothicum: officium de tempore	Migne, Patrologia Latina 86	=,¶,!heads IN|FERIA|SABBATO|QUARTA FERIA|QUINTA FERIA|SEXTA FERIA|SECUNDA FERIA|TERTIA FERIA|TERTIO DIE|DOMINICO|DOMINICA;211207
migne-councils.breviarium-gothicum-psalterium	la	231	Auctor incertus	Breviarium Gothicum: psalterium	Migne, Patrologia Latina 86	%,¶;195153
migne-councils.breviarium-gothicum-cantica	la	90	Auctor incertus	Breviarium Gothicum: cantica	Migne, Patrologia Latina 86	%,¶;195154
migne-councils.breviarium-gothicum-hymni	la	175	Auctor incertus	Breviarium Gothicum: hymni	Migne, Patrologia Latina 86	=,¶,!lines Ymnus|Item Ymni|Item|Ymni|Ymnum|Prologus,!from [XCI] Prologus;195155
migne-councils.breviarium-gothicum-horae	la	74	Auctor incertus	Breviarium Gothicum: horae canonicae	Migne, Patrologia Latina 86	=,¶,!heads INCIPIT|ORDO|HIC INCIPIUNT;195156
migne-councils.breviarium-gothicum-commune	la	144	Auctor incertus	Breviarium Gothicum: commune sanctorum	Migne, Patrologia Latina 86	=,¶,!heads INCIPIT|INCIPIUNT|IN AGENDA|ALIUD|OFFICIUM|SEQUUNTUR;195157
migne-councils.breviarium-gothicum-sanctorale	la	642	Auctor incertus	Breviarium Gothicum: sanctorale	Migne, Patrologia Latina 86	=,¶,!heads DIE|FESTA;195158
migne-councils.breviarium-gothicum-festa-addita	la	82	Auctor incertus	Breviarium Gothicum: festa addita	Migne, Patrologia Latina 86	=,¶,!heads DIE|FESTA|IN|FESTIVITAS,!from FINIS TOMI;195159
migne-councils.ordines-romani	la	199	Auctor incertus	Ordines Romani I-X	Migne, Patrologia Latina 78	ORDO,#,¶;196463=1|196465=2|196466=3|196467=4|196468=5|196469=6|196470=7|196471=8|196472=9|196473=10
migne-councils.ordo-romanus-xi	la	77	Benedictus canonicus	Ordo Romanus XI	Migne, Patrologia Latina 78	#,¶;173848
migne-councils.ordo-romanus-xii	la	107	Cencius de Sabellis	Ordo Romanus XII	Migne, Patrologia Latina 78	#,¶;173550
migne-councils.ordo-romanus-xiii	la	48	Gregorius X papa	Ordo Romanus XIII	Migne, Patrologia Latina 78	#,¶;196475
migne-councils.ordo-romanus-xiv	la	430	Jacobus Caietanus	Ordo Romanus XIV	Migne, Patrologia Latina 78	%[A-Z][a-z]+,¶;173548
migne-councils.ordo-romanus-xv	la	244	Petrus Amelius	Ordo Romanus XV	Migne, Patrologia Latina 78	%[A-Z][a-z]+,¶;173847
migne-councils.ordo-romanus-monasteriorum	la	19	Auctor incertus	Ordo Romanus antiquus (PL 66)	Migne, Patrologia Latina 66	¶;227198
migne-councils.missa-latina	la	81	Auctor incertus	Missa Latina (Flacii Illyrici)	Migne, Patrologia Latina 138	¶;229026
migne-councils.missae-gallicanae-xi	la	38	Auctor incertus	Missae Gallicanae XI	Migne, Patrologia Latina 138	¶,!skip Patrologia Latina (Corpus>( MISSA I.);229128
migne-councils.missa-aethiopum	la	53	Auctor incertus	Missa Aethiopum	Migne, Patrologia Latina 138	¶;229123
migne-councils.expositio-missae-romanae	la	56	Auctor incertus	Expositio missae Romanae	Migne, Patrologia Latina 96	¶;227877
migne-councils.expositio-super-missam	la	66	Auctor incertus	Expositio super missam	Migne, Patrologia Latina 138	¶;229037
migne-councils.grimaldus-benedictiones	la	61	Grimaldus Sangallensis	Benedictiones episcopales	Migne, Patrologia Latina 121	=,¶,!heads BENEDICT|DOMINICA|SABBATUM|ITEM|IN;206316
migne-councils.grimaldus-praefationes	la	104	Grimaldus Sangallensis	Praefationes antiquae	Migne, Patrologia Latina 121	=,¶,!heads IN|FERIA|SABBATO|DOMINICA|OCTAVA;206319
migne-councils.benedictiones-variae	la	57	Auctor incertus	Benedictiones, consecrationes et ordinationes variae	Migne, Patrologia Latina 138	¶;229047
migne-councils.ordo-de-dedicatione-ecclesiae	la	55	Auctor incertus	Ordo de dedicatione ecclesiae	Migne, Patrologia Latina 138	¶;229112
migne-councils.ordo-de-sacris-ordinibus	la	33	Auctor incertus	Ordo de sacris ordinibus	Migne, Patrologia Latina 138	¶;229113
migne-councils.ordo-baptismatis	la	22	Auctor incertus	Ordo baptismatis	Migne, Patrologia Latina 138	¶;229116
migne-councils.orationes-contra-daemoniacum	la	39	Auctor incertus	Orationes contra daemoniacum	Migne, Patrologia Latina 138	¶;229040
migne-councils.judicium-poenitentis	la	87	Auctor incertus	Judicium poenitentis	Migne, Patrologia Latina 138	¶;229115
''';
