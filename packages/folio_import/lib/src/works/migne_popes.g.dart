// Made by tool/generate_works.py. Do not change by hand.

const rows = r'''
migne-popes.vitalianus-epistolae	la	27	Vitalianus papa	Epistolae	Migne, Patrologia Latina 87	EPISTOLA,¶;256343
migne-popes.martinus-i-epistolae	la	241	Martinus I papa	Epistolae	Migne, Patrologia Latina 87	EPISTOLA,¶;256305
migne-popes.agatho-epistolae	la	271	Agatho papa	Epistolae	Migne, Patrologia Latina 87	=,¶;227580
migne-popes.leo-ii-epistolae	la	92	Leo II papa	Epistolae	Migne, Patrologia Latina 96	EPISTOLA,¶;256299
migne-popes.constantinus-i-epistolae	la	34	Constantinus I papa	Epistolae	Migne, Patrologia Latina 89	EPISTOLA,¶;256265
migne-popes.gregorius-iii-epistolae	la	35	Gregorius III papa	Epistolae	Migne, Patrologia Latina 89	=,¶,!heads DOMINO|REVERENTISSIMO|DILECTISSIMIS|GREGORIUS;227742
migne-popes.gregorius-iii-de-diversis-criminibus	la	27	Gregorius III papa	De diversis criminibus et remediis eorum	Migne, Patrologia Latina 89	%,¶;227743
migne-popes.zacharias-epistolae	la	111	Zacharias papa	Epistolae et decreta	Migne, Patrologia Latina 89	EPISTOLA,¶;263790
migne-popes.stephanus-ii-epistolae	la	95	Stephanus II papa	Epistolae et decreta	Migne, Patrologia Latina 89	EPISTOLA,¶;227806
migne-popes.paulus-i-epistolae	la	124	Paulus I papa	Epistolae	Migne, Patrologia Latina 89	=,¶,!heads DOMINO|DOMINIS|PAULUS;256312
migne-popes.adrianus-i-de-imaginibus	la	160	Adrianus I papa	Epistola ad Carolum regem de imaginibus	Migne, Patrologia Latina 98	¶;256350
migne-popes.adrianus-i-capitula	la	30	Adrianus I papa	Capitula	Migne, Patrologia Latina 96	%,¶;196137
migne-popes.leo-iii-epistolae-ad-carolum	la	51	Leo III papa	Epistolae ad Carolum imperatorem	Migne, Patrologia Latina 98	EPISTOLA,¶;256339
migne-popes.leo-iii-epistolae	la	117	Leo III papa	Epistolae	Migne, Patrologia Latina 102	EPISTOLA,¶;256335
migne-popes.leo-iii-privilegia	la	10	Leo III papa	Privilegia	Migne, Patrologia Latina 102	¶;228197
migne-popes.paschalis-i-epistolae	la	17	Paschalis I papa	Epistolae	Migne, Patrologia Latina 102	EPISTOLA,¶;228200
migne-popes.leo-iv-epistolae	la	47	Leo IV papa	Epistolae et decreta	Migne, Patrologia Latina 115	^%,¶;263845
migne-popes.leo-iv-homilia	la	22	Leo IV papa	Homilia	Migne, Patrologia Latina 115	^%,¶,!from LUCENSIS CODEX;210323
migne-popes.benedictus-iii-epistolae	la	35	Benedictus III papa	Epistolae	Migne, Patrologia Latina 115	EPISTOLA,¶;256252
migne-popes.nicolaus-i-epistolae	la	1172	Nicolaus I papa	Epistolae et decreta	Migne, Patrologia Latina 119	%,¶;168245|168246|168247|168248|168249|168250|168251|168252|168256|168257|168258|168259|168260|168261|168262
migne-popes.nicolaus-i-appendix	la	47	Nicolaus I papa	Appendix	Migne, Patrologia Latina 119	¶;164150
migne-popes.adrianus-ii-epistolae	la	179	Adrianus II papa	Epistolae et decreta	Migne, Patrologia Latina 122	^%,¶,+I:Quod Theutbergam solutionem matrimonii Romae;228290
migne-popes.ioannes-viii-epistolae	la	912	Ioannes VIII papa	Epistolae et decreta	Migne, Patrologia Latina 126	%,¶;228405
migne-popes.stephanus-v-epistolae	la	100	Stephanus V papa	Epistolae, diplomata et privilegia	Migne, Patrologia Latina 129	%,¶,+I:EPISTOLA AD BASILIUM IMPERATOREM;228465
migne-popes.formosus-epistolae	la	46	Formosus papa	Epistolae et privilegia	Migne, Patrologia Latina 129	%,¶;256363
migne-popes.ioannes-ix-epistolae	la	29	Ioannes IX papa	Epistolae	Migne, Patrologia Latina 131	EPISTOLA,¶;256294
migne-popes.benedictus-iv-epistolae	la	10	Benedictus IV papa	Epistolae	Migne, Patrologia Latina 131	EPISTOLA,¶;228623
migne-popes.sergius-iii-epistolae	la	31	Sergius III papa	Epistolae et privilegia	Migne, Patrologia Latina 131	%,¶;228629
migne-popes.ioannes-x-epistolae	la	37	Ioannes X papa	Epistolae et privilegia	Migne, Patrologia Latina 132	%,¶;256361
migne-popes.leo-vii-epistolae	la	63	Leo VII papa	Epistolae et privilegia	Migne, Patrologia Latina 132	%,¶;256357
migne-popes.marinus-ii-epistolae	la	43	Marinus II papa	Epistolae et privilegia	Migne, Patrologia Latina 133	%,¶;256356
migne-popes.ioannes-xii-epistolae	la	83	Ioannes XII papa	Epistolae et privilegia	Migne, Patrologia Latina 133	%,¶;256359
migne-popes.ioannes-xiii-epistolae	la	128	Ioannes XIII papa	Epistolae et decreta	Migne, Patrologia Latina 135	%,¶;263866
migne-popes.benedictus-vi-epistolae	la	28	Benedictus VI papa	Epistolae et privilegia	Migne, Patrologia Latina 135	%,¶;228775
migne-popes.benedictus-vii-epistolae	la	113	Benedictus VII papa	Epistolae et privilegia	Migne, Patrologia Latina 137	%,¶;228893
migne-popes.ioannes-xv-epistolae	la	68	Ioannes XV papa	Epistolae et privilegia	Migne, Patrologia Latina 137	%,¶;256358
migne-popes.gregorius-v-epistolae	la	99	Gregorius V papa	Epistolae et privilegia	Migne, Patrologia Latina 137	%,¶;256362
migne-popes.ioannes-xviii-epistolae	la	42	Ioannes XVIII papa	Epistolae et diplomata	Migne, Patrologia Latina 139	%,¶;256369
migne-popes.sergius-iv-epistolae	la	82	Sergius IV papa	Epistolae et diplomata	Migne, Patrologia Latina 139	%,¶,+I:Sergius IV Andreae episcopo Parentino possessionem paroeciae Ruviniensis castellorumque duorum;256368
migne-popes.benedictus-viii-epistolae	la	161	Benedictus VIII papa	Epistolae et decreta	Migne, Patrologia Latina 139	%,¶;229258
migne-popes.ioannes-xix-epistolae	la	112	Ioannes XIX papa	Epistolae et diplomata	Migne, Patrologia Latina 141	%,¶;256370
migne-popes.benedictus-ix-epistolae	la	68	Benedictus IX papa	Epistolae et diplomata	Migne, Patrologia Latina 141	%,¶;162866
migne-popes.clemens-ii-epistolae	la	34	Clemens II papa	Epistolae et privilegia	Migne, Patrologia Latina 142	%,¶;163934
migne-popes.victor-ii-epistolae	la	93	Victor II papa	Epistolae et diplomata	Migne, Patrologia Latina 143	%,¶,+I:Privilegium Victoris papae II ad;256366
migne-popes.stephanus-x-epistolae	la	40	Stephanus X papa	Epistolae et privilegia	Migne, Patrologia Latina 143	%,¶;187524
migne-popes.gelasius-ii-epistolae	la	64	Gelasius II papa	Epistolae et privilegia	Migne, Patrologia Latina 163	%,¶;163528
migne-popes.calixtus-ii-epistolae	la	666	Calixtus II papa	Epistolae et privilegia	Migne, Patrologia Latina 163	%,¶;256365
migne-popes.coelestinus-ii-epistolae	la	140	Coelestinus II papa	Epistolae et privilegia	Migne, Patrologia Latina 179	%,¶;263792
migne-popes.anacletus-ii-epistolae	la	106	Anacletus II antipapa	Epistolae et privilegia	Migne, Patrologia Latina 179	%,¶;163532
migne-popes.anastasius-iv-epistolae	la	254	Anastasius IV papa	Epistolae et privilegia	Migne, Patrologia Latina 188	%,¶;163529
migne-popes.adrianus-iv-epistolae	la	720	Adrianus IV papa	Epistolae et privilegia	Migne, Patrologia Latina 188	%,¶;164440
migne-popes.urbanus-iii-epistolae	la	525	Urbanus III papa	Epistolae et privilegia	Migne, Patrologia Latina 202	%,¶;163527
migne-popes.clemens-iii-epistolae	la	533	Clemens III papa	Epistolae et privilegia	Migne, Patrologia Latina 204	%,¶;163936
migne-popes.leo-viii-privilegia	la	23	Leo VIII papa	Privilegia et constitutiones	Migne, Patrologia Latina 134	%,¶;228763
migne-popes.silvester-ii-epistolae	la	44	Gerbertus Aureliacensis (Silvester II)	Epistolae et decreta pontificia	Migne, Patrologia Latina 139	%,¶;263791
migne-popes.alexander-ii-epistolae	la	398	Alexander II papa	Epistolae et diplomata	Migne, Patrologia Latina 146	%,¶;163533
migne-popes.gregorius-vii-concilia	la	202	Gregorius VII papa	Concilia Romana	Migne, Patrologia Latina 148	CONCILIUM ROMANUM,¶;258265
migne-popes.victor-iii-concio	la	125	Victor III papa	Concio habita in synodo Beneventana	Migne, Patrologia Latina 149	¶;258267
migne-popes.victor-iii-epistolae	la	5	Victor III papa	Epistolae	Migne, Patrologia Latina 149	¶;256344
migne-popes.urbanus-ii-epistolae	la	718	Urbanus II papa	Epistolae et privilegia	Migne, Patrologia Latina 151	%,¶;168371|168372|168373|168374|168375|168377
migne-popes.urbanus-ii-sermones	la	56	Urbanus II papa	Sermones	Migne, Patrologia Latina 151	%,¶;187717
migne-popes.paschalis-ii-epistolae	la	1080	Paschalis II papa	Epistolae et privilegia	Migne, Patrologia Latina 163	%,¶;168300|168301|168302|168303|168304|168305|168306|168308|168309|168310|168313
migne-popes.calixtus-ii-sermones	la	123	Calixtus II papa	Sermones de S. Iacobo	Migne, Patrologia Latina 163	SERMO,¶;163870
migne-popes.innocentius-ii-epistolae	la	1586	Innocentius II papa	Epistolae et privilegia	Migne, Patrologia Latina 179	%,¶;168135|168136|168137|168138|168139|168140|168141|168142|168143|168146|168147|168148
migne-popes.eugenius-iii-epistolae	la	1330	Eugenius III papa	Epistolae et privilegia	Migne, Patrologia Latina 180	^%,¶,!skip DXXV. Bulla pro canonica Beatae Mariae Fanensi.== >D. Ad Hugonem;168738|168739|167509|167510|167511|167512|167519|167514|167526|167517
migne-popes.eugenius-iii-variorum-epistolae	la	44	Eugenius III papa	Variorum ad Eugenium papam epistolae	Migne, Patrologia Latina 180	%,¶;167518
migne-popes.clemens-iii-decreta	la	71	Clemens III papa	Decreta	Migne, Patrologia Latina 204	%,¶;163935
migne-popes.innocentius-iii-regesta-12	la	776	Innocentius III papa	Regesta sive epistolae, libri XII et XIII	Migne, Patrologia Latina 216	LIBER,%,¶;289520
migne-popes.innocentius-iii-de-negotio-imperii	la	494	Innocentius III papa	Registrum super negotio Romani imperii	Migne, Patrologia Latina 216	%,¶;164709
migne-popes.innocentius-iii-decretales	la	280	Innocentius III papa	Prima collectio decretalium	Migne, Patrologia Latina 216	TITULUS,¶;164711
migne-popes.innocentius-iii-de-contemptu-mundi	la	119	Innocentius III papa	De contemptu mundi sive de miseria conditionis humanae	Migne, Patrologia Latina 217	LIBER,CAPUT,¶;163741
migne-popes.innocentius-iii-mysteria	la	408	Innocentius III papa	Mysteria evangelicae legis et sacramenti eucharistiae	Migne, Patrologia Latina 217	LIBER,CAPUT,¶;163818
migne-popes.innocentius-iii-de-nuptiis	la	116	Innocentius III papa	De quadripartita specie nuptiarum	Migne, Patrologia Latina 217	¶;163810
migne-popes.innocentius-iii-in-psalmos	la	459	Innocentius III papa	Commentarium in VII psalmos poenitentiales	Migne, Patrologia Latina 217	PSALMUS,¶;263966
migne-popes.innocentius-iii-de-eleemosyna	la	42	Innocentius III papa	Libellus de eleemosyna	Migne, Patrologia Latina 217	CAPUT,¶;163817
migne-popes.innocentius-iii-regula-de-saxia	la	83	Innocentius III papa	Regula ordinis S. Spiritus de Saxia	Migne, Patrologia Latina 217	CAPUT|CAP,¶;264112
migne-popes.innocentius-iii-encomium-charitatis	la	7	Innocentius III papa	Encomium charitatis	Migne, Patrologia Latina 217	¶;163812
migne-popes.eckbertus-contra-catharos	la	197	Eckbertus Schonaugiensis	Sermones contra Catharos	Migne, Patrologia Latina 195	SERMO,%,¶;175597
migne-popes.bernardus-cluniacensis-in-parabolam	la	28	Bernardus Cluniacensis	In parabolam de villico iniquitatis	Migne, Patrologia Latina 184	¶;130422
''';
