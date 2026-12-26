// Made by tool/generate_works.py. Do not change by hand.

const rows = r'''
stoa0022.stoa001.opp-lat1	la	279	Ambrosius	De Excessu Fratris Sui Satyri Libri Duo
stoa0022.stoa002.opp-lat1	la	751	Ambrosius	De Fide Ad Gratianum Augustum Libri Quinque
stoa0022.stoa003.opp-lat1	la	95	Ambrosius	De Mysteriis Liber Unus
stoa0022.stoa004.opp-lat1	la	716	Ambrosius	De Officiis Ministrorum Libri Tres
stoa0022.stoa005.opp-lat1	la	147	Ambrosius	De Poenitentia Liber Unus
stoa0022.stoa006.opp-lat1	la	30	Ambrosius	De Spiritu Sancto Libellus Unus
stoa0022.stoa007.opp-lat1	la	129	Ambrosius	De Viduis Liber Unus
stoa0022.stoa008.opp-lat1	la	194	Ambrosius	De Virginibus Ad Marcellinam Sororem Sua Libri Tres
stoa0022.stoa009.opp-lat1	la	1487	Ambrosius	Epistolae Prima Classis
stoa0022.stoa009a.opp-lat1	la	294	Ambrosius	Epistolae Secunda Classis
stoa0022.stoa009b.opp-lat1	la	68	Ambrosius	Epistolae Ex Ambrosianarum Numero Segregatae
stoa0022.stoa010.opp-lat1	la	14	Ambrosius	Hymni
stoa0022.stoa010a.opp-lat1	la	372	Ambrosius	Hymni Sancti Abrosio Attributi [Incertus]
stoa0022.stoa011.opp-lat1	la	536	Ambrosius	Sermones Sancto Ambrosio Hactenus Ascripti
stoa0022.stoa012.opp-lat1	la	150	Ambrosius	Acta Sancti Sebastiani Martyris [Incertus]
stoa0022.stoa013.opp-lat1	la	44	Ambrosius	Ad Virginem Devotam
stoa0022.stoa014.opp-lat2	la	125	Ambrosius	Apologia Altera Prophetae David
stoa0022.stoa015.opp-lat2	la	140	Ambrosius	Apologia Prophetae David Ad Theodosium Augustum
stoa0022.stoa017.opp-lat1	la	451	Ambrosius	Commentarius In Cantica Canticorum
stoa0022.stoa022.opp-lat1	la	15	Ambrosius	De Concordia Matthaei Et Lucae In Genealogia Christi
stoa0022.stoa023.opp-lat1	la	17	Ambrosius	De Dignitatate Conditionis Humanae Libellus
stoa0022.stoa024.opp-lat1	la	60	Ambrosius	De Dignitate Sacerdotali
stoa0022.stoa026.opp-lat1	la	910	Ambrosius	De Excidio Urbis Hierosolymitanae Libri Quinque
stoa0022.stoa027.opp-lat1	la	125	Ambrosius	Exhortatio Virginitatis Liber Unus
stoa0022.stoa028.opp-lat1	la	76	Ambrosius	De Fide Orthodoxa Contra Arianos
stoa0022.stoa030.opp-lat1	la	128	Ambrosius	De Incarnationis Dominicae Sacramento Liber Unus
stoa0022.stoa031.opp-lat1	la	128	Ambrosius	De Institutione Virginis Et Sanctae Mariae Virginitate Perpetua
stoa0022.stoa032.opp-lat2	la	233	Ambrosius	De Interpellatione Job Et David Liber Quatuor
stoa0022.stoa036.opp-lat1	la	79	Ambrosius	De Lapsu Virginis Consecratae Liber Unus
stoa0022.stoa037.opp-lat1	la	61	Ambrosius	De Moribus Brachmanorum [Incertus]
stoa0022.stoa040.opp-lat1	la	91	Ambrosius	De Obitu Theodosii Oratio
stoa0022.stoa041.opp-lat1	la	116	Ambrosius	De Obitu Valentiniani Consolatio
stoa0022.stoa043.opp-lat1	la	198	Ambrosius	De Sacramentis Liber Sex
stoa0022.stoa045.opp-lat1	la	178	Ambrosius	De Trinitate. Alias In Symbolum Apostolorum Tractatus
stoa0022.stoa045a.opp-lat1	la	144	Ambrosius	De XLII Mansionibus Filiorum Israel Tractatus
stoa0022.stoa046.opp-lat1	la	160	Ambrosius	De Virginitate Liber Unus
stoa0022.stoa047.opp-lat1	la	229	Ambrosius	Libri Duo de Vocatione Gentium [Incertus]
stoa0022.stoa048a.opp-lat1	la	13	Ambrosius	Epistolae Duae De Monacho Energumeno [Incertus]
stoa0022.stoa048b.opp-lat1	la	14	Ambrosius	Epistola De Fide Ad Beatum Hieronymum [Incertus]
stoa0022.stoa049.opp-lat1	la	9	Ambrosius	Exorcismus
stoa0022.stoa053.opp-lat1	la	863	Ambrosius	Expositio Super Septem Visiones Libri Apocalypsis
stoa0022.stoa054a.opp-lat1	la	56	Ambrosius	Historia De Excidio Hierosolymitanae Urbis Anacephalaeosis
stoa0022.stoa055a.opp-lat1	la	584	Ambrosius	In Epistolam Beati Pauli Ad Romanos
stoa0022.stoa055b.opp-lat1	la	401	Ambrosius	In Epistolam Beati Pauli Ad Corinthios Primam
stoa0022.stoa055c.opp-lat1	la	275	Ambrosius	In Epistolam Beati Pauli Ad Corinthios Secundam
stoa0022.stoa055d.opp-lat1	la	153	Ambrosius	In Epistolam Beati Pauli Ad Galatas
stoa0022.stoa055e.opp-lat1	la	136	Ambrosius	In Epistolam Beati Pauli Ad Ephesios
stoa0022.stoa055f.opp-lat1	la	83	Ambrosius	In Epistolam Beati Pauli Ad Philippenses
stoa0022.stoa055g.opp-lat1	la	94	Ambrosius	In Epistolam Beati Pauli Ad Colossenses
stoa0022.stoa055h.opp-lat1	la	59	Ambrosius	In Epistolam Beati Pauli Ad Thessalonicenses Primam
stoa0022.stoa055i.opp-lat1	la	35	Ambrosius	In Epistolam Beati Pauli Ad Thessalonicenses Secundam
stoa0022.stoa055j.opp-lat1	la	104	Ambrosius	In Epistolam Beati Pauli Ad Timotheum Primam
stoa0022.stoa055k.opp-lat1	la	62	Ambrosius	In Epistolam Beati Pauli Ad Timotheum Secundam
stoa0022.stoa055l.opp-lat1	la	32	Ambrosius	In Epistolam Beati Pauli Ad Titum
stoa0022.stoa055m.opp-lat1	la	17	Ambrosius	In Epistolam Beati Pauli Ad Philemonem
stoa0022.stoa056.opp-lat1	la	72	Ambrosius	Liber De Vitiorum Virtutumque Conflictu [Incertus]
stoa0022.stoa057.opp-lat1	la	30	Ambrosius	Philosophorum Aliquot Epistolae [Incertus]
stoa0022.stoa058.opp-lat1	la	49	Ambrosius	Precationes Duae Hactenius Ambrosio Attributae
stoa0034a.stoa001.opp-lat1	la	43	Arnobius the Younger	Annotationes Ad Quaedam Evangeliorum Loca
stoa0034a.stoa002.opp-lat1	la	346	Arnobius the Younger	Conflictus De Deo Trino Et Uno
stoa0034a.stoa003.opp-lat1	la	923	Arnobius the Younger	Commentarii In Pslamos
stoa0040.stoa002.opp-lat1	la	157	Augustinus	De Catechizandis Rudibus
stoa0040.stoa004.opp-lat1	la	53	Augustinus	Principia Dialecticae
stoa0040.stoa004a.opp-lat1	la	80	Augustinus	De Diligendo Deo [Incertus]
stoa0040.stoa005.opp-lat1	la	434	Augustinus	De Doctrina Christiana Libri Quatuor
stoa0040.stoa007.opp-lat1	la	109	Augustinus	De Magistro
stoa0040.stoa008.opp-lat1	la	447	Augustinus	De Musica Libri Sex
stoa0040.stoa008a.opp-lat1	la	68	Augustinus	Sermo De Symbolo [Incertus]	IndexError, Sermo De Symbolo [Incertus]
stoa0040.stoa009.opp-lat1	la	1131	Augustinus	De Trinitate
stoa0040.stoa011a.opp-lat1	la	76	Augustinus	Epistolae Ad Romanos Inchoata Expositio
stoa0040.stoa013a.opp-lat1	la	621	Augustinus	Sermones Ad Fratres In Eremo Commorantes Et Quosdam Alios [Incertus]
stoa0040.stoa013b.opp-lat1	la	4084	Augustinus	Sermones Ad Populum. Classis I. De Scripturis
stoa0040.stoa013c.opp-lat1	la	1044	Augustinus	Sermones Ad Populum. Classis II. De Tempore
stoa0040.stoa013d.opp-lat1	la	980	Augustinus	Sermones Ad Populum. Classis III. De Sanctis
stoa0040.stoa013e.opp-lat1	la	610	Augustinus	Sermones Ad Populum. Classis IIII. De Diversis
stoa0040.stoa013f.opp-lat1	la	352	Augustinus	Sermones Ad Populum. Classis V. Sermones Dubii
stoa0040.stoa013g.opp-lat1	la	40	Augustinus	Sermones Dubii. De Cataclysmo Sermo Ad Catechumenos
stoa0040.stoa013h.opp-lat1	la	68	Augustinus	Sermones Ad Populum. Sermonum Quorundam Ex Fragmentis
stoa0040.stoa014b.opp-lat1	la	91	Augustinus	Adversus Quinque Haereses
stoa0040.stoa015.opp-lat1	la	109	Augustinus	Categoriae Decem Ex Aristotele Decerpatae
stoa0040.stoa015a.opp-lat1	la	144	Augustinus	Collatio Cum Maximino Arianorum Episcopum
stoa0040.stoa015b.opp-lat2	la	31	Augustinus	Cantici Magnificat Expositio [Incertus]
stoa0040.stoa015c.opp-lat1	la	124	Augustinus	Cognitio Vitae [Incertus]
stoa0040.stoa018.opp-lat1	la	273	Augustinus	Contra Adversarium Legis Et Prophetarum
stoa0040.stoa025a.opp-lat1	la	80	Augustinus	Contra Judaeos. Paganos Et Arianos Sermo De Symbolo
stoa0040.stoa028.opp-lat1	la	306	Augustinus	Contra Maximinum Haereticum Arianorum Episcopum
stoa0040.stoa030.opp-lat1	la	40	Augustinus	Contra Priscillianistas Et Origenistas Ad Orosium
stoa0040.stoa030a.opp-lat1	la	111	Augustinus	Contra Sermonem Arianorum
stoa0040.stoa032.opp-lat2	la	13	Augustinus	De Agone Christiano
stoa0040.stoa032a.opp-lat1	la	14	Augustinus	De Amicitia
stoa0040.stoa033b.opp-lat1	la	29	Augustinus	De Antichristo [Incertus. Adso Derviensis]
stoa0040.stoa033c.opp-lat1	la	36	Augustinus	De Assumptione Beatae Mariae Virginis [incertus]
stoa0040.stoa034a.opp-lat1	la	30	Augustinus	De Benedictionibus Jacob Patriarchae [Incertus]
stoa0040.stoa035b.opp-lat1	la	41	Augustinus	Sermones. De Cantico Novo Et De Redditu Ad Coelestem Patriam
stoa0040.stoa035c.opp-lat1	la	79	Augustinus	De Conflictu Vitiorum et Virtutum
stoa0040.stoa036a.opp-lat1	la	42	Augustinus	De Contritione Cordis
stoa0040.stoa036b.opp-lat1	la	58	Augustinus	De Consolatione Mortuorum [Incertus. Joannes Chrisostomus]
stoa0040.stoa037d.opp-lat1	la	42	Augustinus	Sermones. Sermo De Disciplina Christiana
stoa0040.stoa038.opp-lat1	la	195	Augustinus	De Diversis Quaestionibus Ad Simplicianum
stoa0040.stoa040a.opp-lat1	la	46	Augustinus	De Duodecim Abusionum Gradibus [Incertus]
stoa0040.stoa040b.opp-lat1	la	10	Augustinus	Tractatus De Duodecim Lapidibus [Incertus]
stoa0040.stoa041.opp-lat2	la	256	Augustinus	De Fide. Spe Et Charitate
stoa0040.stoa041a.opp-lat1	la	45	Augustinus	De Fide Rerum Quae Non Videntur
stoa0040.stoa041b.opp-lat1	la	145	Augustinus	De Fide Ad Petrum Sive De Regula Verae Fidei [Incertus]
stoa0040.stoa043.opp-lat1	la	196	Augustinus	De Genesi Contra Manichaeos Libri Duo
stoa0040.stoa044.opp-lat2	la	162	Augustinus	De Gestis Pelagi
stoa0040.stoa045.opp-lat1	la	116	Augustinus	De Grammatica
stoa0040.stoa046.opp-lat2	la	204	Augustinus	De Gratia Christi Et De Peccato Originali Contra Pelagium Et Coelestinum
stoa0040.stoa047.opp-lat1	la	124	Augustinus	De Haeresibus
stoa0040.stoa048.opp-lat1	la	55	Augustinus	De Immortalitate Animae
stoa0040.stoa049.opp-lat1	la	341	Augustinus	De Libero Arbitrio
stoa0040.stoa050a.opp-lat1	la	252	Augustinus	De Mirabilis Sacrae Scripturae Libri Tres
stoa0040.stoa052.opp-lat1	la	270	Augustinus	De Moribus Ecclesiae Catholicae et de Moribus Manichaeorum
stoa0040.stoa054a.opp-lat1	la	95	Augustinus	De Octo Dulcitii Quaestionibus
stoa0040.stoa056a.opp-lat2	la	256	Augustinus	De Nuptiis Et Concupiscentia
stoa0040.stoa057a.opp-lat2	la	113	Augustinus	De Perfectione Justitiae Hominis
stoa0040.stoa059.opp-lat1	la	181	Augustinus	De Quantitate Animae
stoa0040.stoa059a.opp-lat1	la	41	Augustinus	Sermones Dubii. De Cultura Agri Dominici
stoa0040.stoa059b.opp-lat1	la	149	Augustinus	De Salutaribus Documentis [Incertus]
stoa0040.stoa059c.opp-lat1	la	117	Augustinus	De Rectitudine Catholicae Conversationis Tractatus [Incertus]
stoa0040.stoa061.opp-lat1	la	327	Augustinus	De Sermone Domini In Monte Secundum Matthaeum
stoa0040.stoa061a.opp-lat1	la	259	Augustinus	De Spiritu Et Anima [Incertus]
stoa0040.stoa061b.opp-lat1	la	23	Augustinus	De Substantia Dilectionis [Incertus]
stoa0040.stoa061c.opp-lat1	la	43	Augustinus	De Sobrietate Et Castitate [Incertus]
stoa0040.stoa062a.opp-lat1	la	45	Augustinus	Sermones. De Symbolo Ad Catechumenos
stoa0040.stoa062b.opp-lat1	la	88	Augustinus	Sermones. De Symbolo Sermo Ad Catechumenos
stoa0040.stoa062c.opp-lat1	la	48	Augustinus	Sermones. De Symbolo Ad Catechumenos Sermo Alius
stoa0040.stoa062d.opp-lat1	la	48	Augustinus	Sermones. De Symbolo Ad Catechumenos Sermo Alius II
stoa0040.stoa062e.opp-lat1	la	46	Augustinus	Sermones Dubii. Sermo De Tempore Barbarico
stoa0040.stoa062f.opp-lat1	la	33	Augustinus	De Triplici Habitaculo [Incertus]
stoa0040.stoa064a.opp-lat1	la	42	Augustinus	Sermones. De Utilitate Jejuni Sermo
stoa0040.stoa064b.opp-lat1	la	36	Augustinus	Sermones. De Urbis Excidio
stoa0040.stoa064c.opp-lat1	la	97	Augustinus	De Vera Et Falsa Poenitentia Ad Christum Devotam
stoa0040.stoa065.opp-lat1	la	199	Augustinus	De Vera Religione Liber Unus
stoa0040.stoa065a.opp-lat1	la	121	Augustinus	De Vita Eremitica ad Sororem Liber [Incertus]
stoa0040.stoa065b.opp-lat1	la	99	Augustinus	Dialogus Quaestionum LXV [Incertus]
stoa0040.stoa065c.opp-lat1	la	54	Augustinus	De Altercatione Ecclesiae Et Synagogae Dialogus
stoa0040.stoa065d.opp-lat1	la	58	Augustinus	De Visitatione Infirmorum [Incertus]
stoa0040.stoa066a.opp-lat1	la	108	Augustinus	Expositio Quarumdam Propositionum Ex Epistola Ad Romanos
stoa0040.stoa066b.opp-lat1	la	180	Augustinus	Epistolae Ad Galatas Expositionis Liber Unus
stoa0040.stoa067a.opp-lat1	la	208	Augustinus	Expositio In Apocalypsim Beati Joanni
stoa0040.stoa068.opp-lat1	la	362	Augustinus	In Epistolam Joannis Ad Parthos Tractatus Decem
stoa0040.stoa069.opp-lat1	la	2479	Augustinus	In Evangelium Joannis Tractatus CXXIV
stoa0040.stoa070b.opp-lat1	la	44	Augustinus	Viginti Unius Sententiarum
stoa0040.stoa070c.opp-lat1	la	84	Augustinus	Manuale [Incertus]
stoa0040.stoa070d.opp-lat1	la	210	Augustinus	Meditationum [Incertus]
stoa0040.stoa070e.opp-lat1	la	15	Augustinus	In Psalmum XLI Ad Neophytos [Incertus]
stoa0040.stoa070f.opp-lat1	la	27	Augustinus	Miscellanea Sententiae [Incertus]
stoa0040.stoa071.opp-lat2	la	47	Augustinus	Principia Rhetorices
stoa0040.stoa072a.opp-lat1	la	20	Augustinus	Psalterium [Incertus]
stoa0040.stoa073.opp-lat1	la	175	Augustinus	Quaestionum Evangeliorum Libri Duo
stoa0040.stoa075.opp-lat1	la	45	Augustinus	Quaestionum Septemdecim In Evangelium Secundum Matthaeum
stoa0040.stoa076.opp-lat1	la	10	Augustinus	Regulae Clericis Traditae Fragmentum
stoa0040.stoa076a.opp-lat1	la	32	Augustinus	Regula ad Servos Dei
stoa0040.stoa076b.opp-lat1	la	7	Augustinus	Regula Secunda
stoa0040.stoa077b.opp-lat1	la	24	Augustinus	Sermo Arianorum	Auctor Incertus, Sermo Arianorum
stoa0040.stoa077e.opp-lat1	la	38	Augustinus	Scala Paradisi [Incertus]
stoa0040.stoa077f.opp-lat1	la	20	Augustinus	Sermo De Mysterio Baptisimatis [ncertus]
stoa0040.stoa077g.opp-lat1	la	28	Augustinus	Sermo De Contemptu Mundi [Incertus]
stoa0040.stoa077h.opp-lat1	la	26	Augustinus	Sermo De Bono Disciplinae [Incertus]
stoa0040.stoa077i.opp-lat1	la	17	Augustinus	Sermo De Obedientia Et Humilitate
stoa0040.stoa077j.opp-lat1	la	15	Augustinus	Sermo De Generalitate Eleemosynarum [Incertus]
stoa0040.stoa078.opp-lat1	la	20	Augustinus	Sermo De Eo Quod Neophytis Ex Oleo Sancto Aures Et Nares A Sacerdotibus Illiniantur [Incertus]
stoa0040.stoa078a.opp-lat1	la	11	Augustinus	Sermones Ad Populum. Sermo Sancti Presbyteri Eraclii Discipuli Sancti Augustini
stoa0040.stoa078b.opp-lat1	la	21	Augustinus	Sermo in Pervigilio Paschae de Esu Agni
stoa0040.stoa078c.opp-lat1	la	17	Augustinus	Sermo De Unctione Capitis Et De Pedibus Lavandis
stoa0040.stoa078d.opp-lat1	la	9	Augustinus	Sermo De Vanitate Saeculi [Incertus]
stoa0040.stoa079.opp-lat1	la	141	Augustinus	Soliloquiorum Libri Duo
stoa0040.stoa079a.opp-lat1	la	171	Augustinus	Soliloquiorum Animae Ad Deum [Incertus]
stoa0040.stoa080b.opp-lat1	la	83	Augustinus	Speculum [Incertus]
stoa0040.stoa080c.opp-lat1	la	39	Augustinus	Speculum Peccatoris [Incertus]
stoa0040.stoa080d.opp-lat1	la	61	Augustinus	Tractatus Adversus Judaeos
stoa0040.stoa080e.opp-lat1	la	8	Augustinus	Tractatus De Creatione Primi Hominis [Incertus]
stoa0040.stoa080f.opp-lat1	la	13	Augustinus	Tractatus De Charitate [Incertus]
stoa0040.stoa081.opp-lat1	la	17	Augustinus	Tractatus De Oratione Et Eleemosyna [Incertus]
stoa0040.stoa082.opp-lat1	la	24	Augustinus	Tractatus De Septem Vitiis Et Septem Donis Spiritus Sancti [Incertus]
stoa0040a.stoa001a.opp-lat1	la	1256	Augustinus (pseudo)	Sermones Suppositi. Classis I. De Veteri Et Novo Testamento
stoa0040a.stoa001b.opp-lat1	la	647	Augustinus (pseudo)	Sermones Suppositi. Classis II. De Tempore
stoa0040a.stoa001c.opp-lat1	la	409	Augustinus (pseudo)	Sermones Suppositi. Classis III. De Sanctis
stoa0040a.stoa001d.opp-lat1	la	921	Augustinus (pseudo)	Sermones Suppositi. Classis IIII. De Diversis
stoa0040a.stoa002.opp-lat2	la	131	Augustinus (pseudo)	Quaestiones Aliae Veteris Et Novi Testamenti [Incertus]	Augustinus, Quaestiones Aliae Veteris Et Novi Testamenti [Incertus]
stoa0040a.stoa037e.opp-lat1	la	374	Augustinus (pseudo)	De Diversis Quaestionibus LXXXIII Liber Unus	Augustinus, De Diversis Quaestionibus LXXXIII Liber Unus
stoa0058.stoa003.opp-lat3	la	16	Boethius. Severinus	Quomodo Substantiae In Eo Quod Sint Bonae Sint Cum Non Sint Substantialia Bona
stoa0058.stoa006.opp-lat3	la	26	Boethius. Severinus	Brevis Fidei Christianae Complexio
pl.stoa0058.stoa007.opp-lat3	la	339	Boethius. Severinus	Commentarii In Porphyrium A Se Translatum		OpenGreekAndLatin/patrologia_latina-dev/8c651f859f821f0868755596f1a513946ca25350/data/stoa0058/stoa007/stoa0058.stoa007.opp-lat3.xml
stoa0058.stoa009.opp-lat2	la	300	Boethius. Severinus	De Arithmetica Libri Duo
stoa0058.stoa022.opp-lat2	la	376	Boethius. Severinus	In Librum Aristotelis De Interpretatione Libri Duo
stoa0058.stoa023.opp-lat3	la	71	Boethius. Severinus	Liber De Persona Et Duabus Naturis Contra Eutychen Et Nestorium
stoa0058.stoa025.opp-lat3	la	31	Boethius. Severinus	Quomodo Trinitas Unus Deus Ac Non Tres Dii
stoa0058.stoa028.opp-lat2	la	13	Boethius. Severinus	Utrum Pater Et Filus Ac Spiritus Sanctus De Divinitate Substantialiter Praedicentur Liber
stoa0071d.stoa001.opp-lat1	la	12	SS Caius	De decreto unico quo Caio adscribitur
stoa0071d.stoa002.opp-lat1	la	30	SS Caius	Epistola ad Felicem Episcopum
stoa0089a.stoa003.opp-lat1	la	21	Mamertus Claudianus	Carmina [Incertus]
stoa0089a.stoa004.opp-lat1	la	8	Mamertus Claudianus	Hymnus De Passione Domini
stoa0096.stoa003.opp-lat1	la	261	Commodianus Gazaeus	Instructiones Adversus Gentium Deos Pro Christiana Disciplina
stoa0100a.stoa001.opp-lat1	la	38	SS Cornelius	Ad S. Cornelium appendices
stoa0100a.stoa002.opp-lat1	la	645	SS Cornelius	Epistolae
stoa0100a.stoa003.opp-lat1	la	37	SS Cornelius	Notitia (epistolarum non exstantium quae ad S. Cornelium attinent)
stoa0104a.stoa002a.opp-lat1	la	30	Cyprianus Carthaginensis	Carmen de resurrectione mortuorum
stoa0104a.stoa002b.opp-lat1	la	120	Cyprianus Carthaginensis	Concilium Iconiense contra Cataphrygas	Cyprianus, Concilium Iconiense contra Cataphrygas
stoa0104a.stoa012a.opp-lat1	la	83	Cyprianus Carthaginensis	Epistola ad Jovianum	Cyprianus, Epistola ad Jovianum
stoa0104a.stoa012b.opp-lat1	la	72	Cyprianus Carthaginensis	Epistola S. Cypriani ad Magnum	Cyprianus, Epistola S. Cypriani ad Magnum
stoa0104a.stoa012c.opp-lat1	la	44	Cyprianus Carthaginensis	Epistola S. Cypriani ad Pompeium contra epistolam Stephani	Cyprianus, Epistola S. Cypriani ad Pompeium contra epistolam Stephani
stoa0104a.stoa012d.opp-lat1	la	27	Cyprianus Carthaginensis	Epistola S. Cypriani ad Quintum	Cyprianus, Epistola S. Cypriani ad Quintum
stoa0104p.stoa001.opp-lat2	la	52	Pseudo-Cyprian active 3rd century	Tractatus ad Novantianum Haereticoum	Anonymus/Pseudo-Cyprian, Tractatus ad Novantianum Haereticoum
pl.stoa0104p.stoa002.opp-lat1	la	35	Pseudo-Cyprian active 3rd century	De Judaica Incredulitate	Celsus/Pseudo-Cyrpian, De Judaica Incredulitate	OpenGreekAndLatin/patrologia_latina-dev/8c651f859f821f0868755596f1a513946ca25350/data/stoa0104p/stoa002/stoa0104p.stoa002.opp-lat1.xml
stoa0104p.stoa004.opp-lat1	la	28	Pseudo-Cyprian active 3rd century	Coena [Falso Inscripta]
stoa0104p.stoa008.opp-lat2	la	43	Pseudo-Cyprian active 3rd century	De Montibus Sina et Sion Tractatus [Adscriptus]
stoa0104p.stoa010.opp-lat2	la	77	Pseudo-Cyprian active 3rd century	Liber de rebaptismate	Anonymus/Pseudo-Cyprian, Liber de rebaptismate
stoa0104p.stoa012.opp-lat1	la	28	Pseudo-Cyprian active 3rd century	De Revelatione Capitis Beati Joannis Baptistae Tractatus [Incertus]
stoa0104p.stoa014.opp-lat2	la	50	Pseudo-Cyprian active 3rd century	De Duodecim Abusionibus Saeculi Tractatus [Adscriptus]
stoa0104p.stoa015.opp-lat2	la	12	Pseudo-Cyprian active 3rd century	Oratio Antiocheni Quam Sub Die Passionis Suae Dixit [Incerta]
stoa0105.stoa002.opp-lat1	la	26	SS Damasus I	Addenda
stoa0105.stoa003.opp-lat1	la	11	SS Damasus I	Carmina Inedita
stoa0105.stoa004.opp-lat1	la	181	SS Damasus I	Carmina Vol 1
stoa0105.stoa006.opp-lat1	la	9	SS Damasus I	De Explanatione Fidei
stoa0105.stoa007.opp-lat1	la	230	SS Damasus I	Diatribae Duae
stoa0105.stoa008.opp-lat1	la	111	SS Damasus I	Epistolae
stoa0105.stoa009.opp-lat1	la	69	SS Damasus I	Opera Apocrypha
stoa0108c.stoa001.opp-lat1	la	36	Dionysius Alexandrinus	Epistolae II Dionysii Episcopi ad SS Dionysium	Dionysius of Alexandria, Epistolae II Dionysii Episcopi ad SS Dionysium
stoa0108c.stoa002.opp-lat1	la	11	Dionysius Alexandrinus	Epistola Dionysii Alexandrini episcopi ad Stephanum papam fragmentum
stoa0108d.stoa001.opp-lat1	la	28	SS Dionysius	Epistola I 'Adversus Sabellianos' [Fragmentum]
stoa0108d.stoa002.opp-lat1	la	24	SS Dionysius	In Causa Dionysii Alexandrini de Sabellanismo Accustati	Concilium Romanum/SS Dionysius, In Causa Dionysii Alexandrini de Sabellanismo Accustati
stoa0108f.stoa001.opp-lat1	la	12	Dionysius Exiguus	Ad Eugipium Presbyterum
stoa0108f.stoa002.opp-lat1	la	358	Dionysius Exiguus	Codex Canonum Ecclesiasticorum Sive Codex Canonum Vetus Ecclesiae Romanae
stoa0108f.stoa003.opp-lat1	la	331	Dionysius Exiguus	Collectio Prima Decretorum Pontificum Romanorum
stoa0108f.stoa004.opp-lat1	la	135	Dionysius Exiguus	Collectio Secunda Decretorum Prontificum Romanorum
stoa0108f.stoa005.opp-lat1	la	91	Dionysius Exiguus	De Inventione Capitis Joannis Baptistae
stoa0108f.stoa006.opp-lat1	la	34	Dionysius Exiguus	Epistola 'De Ratione Paschae'
stoa0108f.stoa007.opp-lat1	la	38	Dionysius Exiguus	Epistola Synodica Sancti Cyrilli Contra Nestorium A Dionysio Exiguo Translata
stoa0108f.stoa008.opp-lat1	la	38	Dionysius Exiguus	Epistolae Duae De Ratione Paschae
stoa0108f.stoa009.opp-lat1	la	236	Dionysius Exiguus	Gregorii Nysseni De Creatione Hominis Liber [Interprete Dionysio Exiguo]
stoa0108f.stoa010.opp-lat1	la	91	Dionysius Exiguus	Liber De Pascate Sive Cyclus Paschalis
stoa0108f.stoa011.opp-lat1	la	40	Dionysius Exiguus	Procli Constantinopolitani Ad Armenios De Fide Epistola [Interprete Dionysio]
stoa0108f.stoa012.opp-lat1	la	13	Dionysius Exiguus	Sancti Gregorii Episcopi De Immagine [Translatio]
stoa0110b.stoa004.opp-lat3	la	141	Dracontius Blossius Aemilius	Satisfactio Ad Guntharium Regem Wandalorum Dum Esset In Vinculis
stoa0117.stoa005.opp-lat1	la	59	Eucherius Lugdonensis Episcopus	Epistola Paraenetica Ad Valerianum Cognatum
stoa0117.stoa006.opp-lat1	la	128	Eucherius Lugdonensis Episcopus	Homiliae Quaedam
stoa0117.stoa007.opp-lat1	la	15	Eucherius Lugdonensis Episcopus	Exhortatio Ad Monachos
stoa0117.stoa008.opp-lat1	la	98	Eucherius Lugdonensis Episcopus	Epitomes Operum Cassiani Ad Castorem Aptensem Libri Duo
stoa0117.stoa009.opp-lat1	la	7	Eucherius Lugdonensis Episcopus	Epistola Ad Philonem Presbyterum Suum [Incertus]
stoa0120e.stoa001.opp-lat1	la	59	SS Eusebius	Appendix III. Epistolae
stoa0120f.stoa001.opp-lat1	la	24	Eusebius Vercellenses	Epistolae [ex Galland Bibl]
stoa0120f.stoa002.opp-lat1	la	46	Eusebius Vercellenses	De Sanctissima Trinitate Confessio
stoa0120g.stoa001.opp-lat1	la	26	SS Eutychianus	De decretis Eutychiano adscriptis
stoa0120g.stoa002.opp-lat1	la	15	SS Eutychianus	Exhortatio ad Presbyteros
stoa0120g.stoa003.opp-lat1	la	37	SS Eutychianus	Epistola et Decreta Dubia
stoa0121h.stoa001.opp-lat1	la	17	Faustinus	Homilia De Passione Domini
stoa0121h.stoa002.opp-lat1	la	162	Faustinus	De Trinitate Sive De Fide Contra Arianos. Ad Gallam Placidiam
stoa0121h.stoa003.opp-lat1	la	5	Faustinus	In Codicem Canonum Et Constitutorum Eccleasiae Romanae Recepta
stoa0121i.stoa001.opp-lat1	la	4	SS Felix I	Fragmentum
stoa0121i.stoa002.opp-lat1	la	46	SS Felix I	Epistolae [Dubiae]
stoa0121i.stoa003.opp-lat1	la	67	SS Felix I	Epistolae Et Decreta
stoa0122a.stoa002.opp-lat1	la	18	Philastrius Episcopus	Epistola Dedicatoria
stoa0128b.stoa001.opp-lat1	la	217	Fulgentius Ruspensis Episcopus	Ad Monimum Libri Tres
stoa0128b.stoa002.opp-lat1	la	311	Fulgentius Ruspensis Episcopus	Ad Trasimundum Regem Vandalorum Libri Tres
stoa0128b.stoa003.opp-lat1	la	77	Fulgentius Ruspensis Episcopus	Contra Arianos Liber Unus
stoa0128b.stoa004.opp-lat1	la	80	Fulgentius Ruspensis Episcopus	Contra Sermonem Fastidiosi Ariani Ad Victorem Liber Unus
stoa0128b.stoa005.opp-lat1	la	116	Fulgentius Ruspensis Episcopus	De Incarnatione Filii Dei Et Vilium Animalium Auctore Ad Scarilam
stoa0128b.stoa006.opp-lat1	la	746	Fulgentius Ruspensis Episcopus	Epistolae In Unum Corpus Nunc Primum Collactae
stoa0128b.stoa007.opp-lat1	la	118	Fulgentius Ruspensis Episcopus	Sermones
stoa0128b.stoa009.opp-lat1	la	48	Fulgentius Ruspensis Episcopus	Ad Felicem Notarium De Trinitate Liber Unus
stoa0128b.stoa010.opp-lat1	la	177	Fulgentius Ruspensis Episcopus	De Remissione Peccatorum Ad Euthymium Libri Duo
stoa0128b.stoa011.opp-lat1	la	264	Fulgentius Ruspensis Episcopus	De Veriate Praedestinationis Et Gratiae Dei
stoa0128b.stoa012.opp-lat1	la	150	Fulgentius Ruspensis Episcopus	De Fide Seu De Regula Verae Fidei Ad Petrum Liber Unus
stoa0128b.stoa013.opp-lat1	la	52	Fulgentius Ruspensis Episcopus	Pro Fide Catholica Adversus Pintam Episcopum Arianum Liber Unus
stoa0128b.stoa014.opp-lat1	la	327	Fulgentius Ruspensis Episcopus	Fidei Catholicae Instrumenta [Excerpta]
stoa0128b.stoa015.opp-lat1	la	38	Fulgentius Ruspensis Episcopus	Sermones Duo Hactenius Inediti
stoa0128b.stoa016.opp-lat1	la	58	Fulgentius Ruspensis Episcopus	Liber De Praedestinatione Et Gratia
stoa0128b.stoa017.opp-lat1	la	479	Fulgentius Ruspensis Episcopus	In Sequentes Homilias sive Sermones Praefatio
stoa0143.stoa001.opp-lat2	la	1709	Gregorius Turonensis Episcopus	Historiae Ecclesiasticae Francorum Libri Decem
stoa0143.stoa002.opp-lat2	la	392	Gregorius Turonensis Episcopus	De Miraculis Sancti Martini Episcopi
stoa0149b.stoa001.opp-lat2	la	2946	Hilarius Pictaviensis	Tractatus Super Psalmos
stoa0149b.stoa002.opp-lat2	la	397	Hilarius Pictaviensis	Fragmenta ex opere historico
stoa0149b.stoa003.opp-lat2	la	17	Hilarius Pictaviensis	Fragmenta ex aliis S. Hilarii operibus
stoa0149b.stoa010.opp-lat1	la	73	Hilarius Pictaviensis	Psalmorum XV. XXXI et XLI Interpretatio
stoa0149b.stoa011.opp-lat1	la	721	Hilarius Pictaviensis	In Evangelium Matthaei Commentarius
stoa0149b.stoa012.opp-lat1	la	1903	Hilarius Pictaviensis	De Trinitate libri duodecim
stoa0149b.stoa013.opp-lat1	la	283	Hilarius Pictaviensis	Liber de Synodis seu Fide Orientalium
stoa0149b.stoa014.opp-lat1	la	9	Hilarius Pictaviensis	Apologetica ad reprehensores libri de Synodis responsa
stoa0149b.stoa015.opp-lat1	la	17	Hilarius Pictaviensis	Hilarii epistola ad Abram filiam suam
stoa0149b.stoa016.opp-lat1	la	4	Hilarius Pictaviensis	Hymnus filiae suae abrae missus
stoa0149b.stoa017.opp-lat1	la	6	Hilarius Pictaviensis	Censura alterius hymni Hilario perperam tributi
stoa0149b.stoa019.opp-lat1	la	130	Hilarius Pictaviensis	Liber contra Constantium
stoa0149b.stoa020.opp-lat1	la	40	Hilarius Pictaviensis	Liber contra Arianos vel Auxentium
stoa0149b.stoa023.opp-lat1	la	76	Hilarius Pictaviensis	S. Hilarii Epistola seu Libellus cum praefatione et dissertationibus
stoa0149b.stoa024.opp-lat1	la	15	Hilarius Pictaviensis	Sermo B. hilarii de dedicatione ecclesiae
stoa0149b.stoa025.opp-lat1	la	12	Hilarius Pictaviensis	Liber de Filii et Patris Unitate
stoa0149b.stoa026.opp-lat1	la	5	Hilarius Pictaviensis	Liber de Essentia Patris et Filii
stoa0149c.stoa001.opp-lat2	la	9	Hilarius Arelatensis Episcopus	Epistola Ad Sanctum Eucherium Episcopum Lugdunensem
stoa0154a.stoa001.opp-lat1	la	64	Idatius Aquaeflaviensis Episcopus	Chronicum
stoa0154a.stoa002.opp-lat1	la	71	Idatius Aquaeflaviensis Episcopus	Descriptio Consulum Ex Quo Primum Ordinati Sunt [Codex Parisiensis]
stoa0159.stoa004.opp-lat5	la	2602	Isidorus Hispaliensis	Etymologiarum Libri Viginti
stoa0162.stoa004.opp-lat4	la	1195	Hieronymus	Epistolae
stoa0162.stoa004a.opp-lat1	la	7	Hieronymus	Epistola Ad Constantinum [Incertus]
stoa0162.stoa005.opp-lat1	la	1120	Hieronymus	Chronicum
stoa0162.stoa011.opp-lat1	la	32	Hieronymus	Canones Poenitentiales [Incertus]
stoa0162.stoa023.opp-lat1	la	2888	Hieronymus	Commentariorum In Isaim Prophetam Libri Duodeviginti
stoa0162.stoa029a.opp-lat1	la	248	Hieronymus	Commentarius In Evangelium Secundum Marcum [Incertus]
stoa0162.stoa033.opp-lat1	la	1057	Hieronymus	Commentarius In Epistolas Sancti Pauli [Incertus]
stoa0162.stoa047a.opp-lat1	la	263	Hieronymus	Expositio Quatuor Evangeliorum [Incertus]
stoa0162.stoa050.opp-lat1	la	146	Hieronymus	Translatio Homiliarum Novem In Visiones Isaiae Origenis Adamantii
stoa0162.stoa053.opp-lat1	la	159	Hieronymus	Liber Comitis [Incertus]
stoa0162.stoa056.opp-lat1	la	202	Hieronymus	Martyrologium Vetustissimum Hieronymi Nomine Insignitum
stoa0162.stoa059.opp-lat1	la	132	Hieronymus	Regula Monachorum [Altera Editio]
stoa0162.stoa063.opp-lat1	la	97	Hieronymus	Vita Sancti Hilarionis
stoa0171.stoa003.opp-lat1	la	15	Lactantius	Carmen de Pascha
stoa0171.stoa010.opp-lat2	la	13	Lactantius	Fragmenta
stoa0171.stoa011.opp-lat1	la	32	Lactantius	Aenigmata
stoa0180a.stoa005.opp-lat2	la	5	Lucifer Episcopus	Epistola Ad Florentium
stoa0180a.stoa005.opp-lat3	la	4	Lucifer Episcopus	Epistola Ad Florentium	Florentii Ad Luciferum Calaritanum Epistola
stoa0180a.stoa007.opp-lat1	la	37	Lucifer Episcopus	De Professione Fidei
stoa0180b.stoa001.opp-lat1	la	22	SS Lucius I	Epistola Cypriani ad Lucium Papam
stoa0180b.stoa002.opp-lat1	la	30	SS Lucius I	Epistola ad Galliae Atque Hispaniae Episcopos
stoa0180b.stoa003.opp-lat1	la	7	SS Lucius I	Decreta Ex Gratiano Desumpta
stoa0187b.stoa001.opp-lat2	la	79	Mamertinus Claudius	Gratiarum Actio Juliano Augusto
stoa0189a.stoa001.opp-lat1	la	15	SS Marcellinus	Appendix I. Epistola ad Orientales Episcopos
stoa0189a.stoa002.opp-lat1	la	14	SS Marcellinus	Appendix I. Epistola ad Salomonem Episcopum
stoa0189a.stoa003.opp-lat1	la	38	SS Marcellinus	Appendix II. Epistolae
stoa0190.stoa001.opp-lat1	la	116	Marcellinus Comes	Chronicum
stoa0193.stoa005.opp-lat1	la	42	Martinus Dumiensis Episcopus Bracarensis	Opusculum De Ira
stoa0193.stoa006.opp-lat1	la	17	Martinus Dumiensis Episcopus Bracarensis	Opusculum De Pascha
stoa0193.stoa007.opp-lat1	la	24	Martinus Dumiensis Episcopus Bracarensis	Opuscolum Pro Repellenda Jactantia
stoa0193.stoa008.opp-lat1	la	25	Martinus Dumiensis Episcopus Bracarensis	Opuscolum De Superbia
stoa0193.stoa011.opp-lat1	la	25	Martinus Dumiensis Episcopus Bracarensis	Opusculum Exhortatio Humilitatis
stoa0193.stoa012.opp-lat1	la	36	Martinus Dumiensis Episcopus Bracarensis	Opuscolum Formula De Honestae Vitae
stoa0193.stoa013.opp-lat1	la	14	Martinus Dumiensis Episcopus Bracarensis	Inscriptiones in Basilicum et Refractorio
stoa0193a.stoa001.opp-lat1	la	14	SS Martinus V	Approbatio Hieronymi Regulae Monachorum 'Et Si Cuncorum'
stoa0193a.stoa002.opp-lat1	la	15	SS Martinus V	Approbatio Hieronymi Regulae Monachorum 'Pia Nos Excitat'
stoa0193b.stoa001.opp-lat1	la	10	Martinus Episcopus Turonensis	Sanctus Martinus. Prolegomena
stoa0193b.stoa002.opp-lat1	la	6	Martinus Episcopus Turonensis	Trinae Unitatis Et Trinitatis Confessio
stoa0201d.stoa001.opp-lat1	la	23	SS Miltiades [Melchiades]	De Decretis Melchiadi Papae Attributis
stoa0201d.stoa002.opp-lat1	la	8	SS Miltiades [Melchiades]	Exemplum epistolae
stoa0201d.stoa003.opp-lat1	la	12	SS Miltiades [Melchiades]	Melchiadis Judicium Donastistae Antiqui
stoa0201d.stoa004.opp-lat1	la	21	SS Miltiades [Melchiades]	Melchiadis Sententia de Caeciliani Causa
stoa0201d.stoa005.opp-lat1	la	33	SS Miltiades [Melchiades]	Appendix IV. Epistolae
stoa0213c.stoa001.opp-lat1	la	280	Novatianus	De Trinitate
stoa0213c.stoa002.opp-lat1	la	47	Novatianus	Epistola 'De Cibis Judaicis'
stoa0213c.stoa003.opp-lat1	la	29	Novatianus	Epistola ad Cyprianum Papam
stoa0213f.stoa001.opp-lat1	la	13	Novatus Catholicus	De Humilitate Et Obedientia Et De Calcanda Superbia
stoa0221a.stoa001.opp-lat1	la	117	Paschasius Diaconus	De Spiritu Sancto Libri Duo
stoa0221a.stoa002.opp-lat1	la	8	Paschasius Diaconus	Ad Eugipium
pl.stoa0223.stoa001.opp-lat1	la	99	Antonius "attributed"/Paulinus of Nola	Carmen Adversos Gentes		OpenGreekAndLatin/patrologia_latina-dev/8c651f859f821f0868755596f1a513946ca25350/data/stoa0223/stoa001/stoa0223.stoa001.opp-lat1.xml
stoa0224b.stoa002.opp-lat2	la	11	Paulinus Petricordiensis	De Visitatione Nepotuli Sui
stoa0227b.stoa002.opp-lat1	la	38	Petrus Diaconus	De Incarnatione Et Gratia
stoa0233d.stoa001.opp-lat2	la	71	Sanctus Pontius / Pontius Diaconus	Vita et passio S. Caecilii Cypriani
stoa0233d.stoa002.opp-lat2	la	37	Sanctus Pontius / Pontius Diaconus	Acta proconsularia Sancti Cypriani
stoa0237.stoa001.opp-lat1	la	38	Prosperus Aquitanus	Epistola Ad Augustinum
stoa0237.stoa002.opp-lat1	la	62	Prosperus Aquitanus	De Gratia Dei Et Libero Voluntatis Arbitrio
stoa0237.stoa004.opp-lat1	la	241	Prosperus Aquitanus	Peri Axariston. Seu De Ingratis Carmen In Quatuor Partes Distributum
stoa0237.stoa005.opp-lat1	la	73	Prosperus Aquitanus	Carmen De Providentia Divina [Incertus]
stoa0237.stoa007.opp-lat1	la	10	Prosperus Aquitanus	Confessio [Incertus]
stoa0237.stoa008.opp-lat1	la	12	Prosperus Aquitanus	Epigrammata In Obtrectatorem Augustini
stoa0237.stoa008a.opp-lat1	la	14	Prosperus Aquitanus	Epigrammata In Quempiam Augustini Obtrectatorem
stoa0237.stoa009.opp-lat1	la	624	Prosperus Aquitanus	Expositio Psalmorum A Centesimo Usque Ad CL
stoa0237.stoa011.opp-lat1	la	598	Prosperus Aquitanus	Liber De Promissionibus Et Praedictionibus Dei A Nonnullis [Incertus]
stoa0237.stoa012.opp-lat1	la	295	Prosperus Aquitanus	Libri Duo De Vocatione Omnium Gentium [Incertus]
stoa0237.stoa013.opp-lat1	la	18	Prosperus Aquitanus	Poema Conjugis Ad Uxorem [Incertus]
stoa0237.stoa016.opp-lat1	la	12	Prosperus Aquitanus	Epitaphium Nestorianae Et Pelagianae Haereseon
stoa0238.stoa001.opp-lat2	la	1404	Aurelius Prudentius	Liber Peristephanon
stoa0238.stoa002.opp-lat2	la	315	Aurelius Prudentius	Psychomachia
stoa0238.stoa007.opp-lat3	la	729	Aurelius Prudentius	Contra Symmachum
stoa0238.stoa008.opp-lat2	la	99	Aurelius Prudentius	Dittochaeum
stoa0240a.stoa001.opp-lat1	la	21	Quodvultdeus	De Haeresibus Sancti Augustini Epistolae Quatuor / Admonitio In Librum De Haeresibus
stoa0245b.stoa002.opp-lat1	la	20	Rusticus Helpidius	In Historiam Testamenti Veteris Et Novi Carmina
stoa0249a.stoa001.opp-lat1	la	255	Salvianus Massiliensis Episcopus	Adversus Avaritiam Libri Quatuor
stoa0249c.stoa001.opp-lat1	la	208	Samuel Aniensis	Summarii Temporum
stoa0261.stoa001.opp-lat5	la	414	Sidonius Apollinaris Episcopus	Carmina
stoa0261.stoa002.opp-lat6	la	806	Sidonius Apollinaris Episcopus	Epistolae
stoa0263b.stoa001.opp-lat1	la	25	SS Sixtus III	Epistolae Dubiae	SS Sixtus II, Epistolae Dubiae
stoa0263b.stoa002.opp-lat1	la	43	SS Sixtus III	Epistolae Quae ad Sixtum II Attinent	SS Sixtus II, Epistolae Quae ad Sixtum II Attinent
stoa0263b.stoa003.opp-lat1	la	148	SS Sixtus III	Epistolae Ed Decreta
stoa0267c.stoa001.opp-lat1	la	5	SS Stephanus I	Concilium Romanum Sub SS Stephano I Celebratum
stoa0267c.stoa002.opp-lat1	la	7	SS Stephanus I	Decretoriae Sententiae
stoa0267c.stoa003.opp-lat1	la	48	SS Stephanus I	Epistolae Decretales SS Stephano Adscriptae
stoa0267c.stoa004.opp-lat1	la	39	SS Stephanus I	Epistolae Quae ad SS Stephanum I Papam Attinent
stoa0267c.stoa005.opp-lat1	la	23	SS Stephanus I	Notitia epistolarum non exstantium quae ad Stephanum attinent
stoa0267c.stoa006.opp-lat1	la	12	SS Stephanus I	Notitia ex Libro Pontificali Damasi Papae
stoa0271.stoa002.opp-lat4	la	878	Aurelius Symmachus	Epistolarum Libri Decem
stoa0281a.stoa001.opp-lat1	la	10	Tichonius Afer	Prolegomena
stoa0281a.stoa002.opp-lat1	la	198	Tichonius Afer	De Septem Regulis
stoa0292c.stoa002.opp-lat1	la	114	Victorius Aquitanus	Catalogus Romanorum Pontificum [ex Canonem Paschalem]
stoa0293d.stoa001.opp-lat1	la	94	Vigilius Tapsensis	Contra Arianos Dialogus
stoa0293d.stoa002.opp-lat1	la	218	Vigilius Tapsensis	Contra Arianos Dialogus Probo Judice Interlocutoribus
stoa0293d.stoa003.opp-lat1	la	227	Vigilius Tapsensis	Contra Eutychetem Libri Quinqe
stoa0293d.stoa004.opp-lat1	la	74	Vigilius Tapsensis	Contra Felicianum Et Arianum De Unitate Trinitatis Optatum Liber
stoa0293d.stoa005.opp-lat1	la	311	Vigilius Tapsensis	Contra Marivadum Arianum Diaconum Libri Tres
stoa0293d.stoa006.opp-lat1	la	143	Vigilius Tapsensis	Contra Palladium Arianum Libri Duo
stoa0293d.stoa007.opp-lat1	la	365	Vigilius Tapsensis	De Trinitate Libri Duodecim
stoa0297a.stoa001.opp-lat1	la	1248	Zeno	Tractatus
stoa0297a.stoa002.opp-lat1	la	20	Zeno	Missae Sancti Zenonis E Vetustis Mss Sacramentorum Libris
stoa0297a.stoa003.opp-lat1	la	5	Zeno	Orationes Tres
stoa0297a.stoa004.opp-lat1	la	27	Zeno	Selecta Ex Officio Zenonis Loca
stoa0297a.stoa005.opp-lat1	la	30	Zeno	Testimonia Selecta De Sancto Zenone Veronensi Episcopo
stoa0354.stoa002.opp-lat1	la	12	Anonymus	Carmen de Laudibus Domini
stoa0356.stoa001.opp-lat1	la	11	Concilia Carthaginiensia	Bollandistarum Animadversiones
stoa0356.stoa002.opp-lat1	la	49	Concilia Carthaginiensia	De Baptismo Primum
stoa0356.stoa003.opp-lat1	la	75	Concilia Carthaginiensia	De Basilide et Martialle Hispaniae Episcopis Libellaticis
stoa0356.stoa004.opp-lat1	la	36	Concilia Carthaginiensia	De Infantibus Baptizandis
stoa0356.stoa005.opp-lat1	la	35	Concilia Carthaginiensia	Quod de Baptismo Secundum Est
stoa0356.stoa006.opp-lat1	la	126	Concilia Carthaginiensia	Quod de Baptismo Tertium Est
stoa0356.stoa007.opp-lat1	la	57	Concilia Carthaginiensia	Tempore Cornelii Papae / S. CYPRIANI EPIST. SYNOD. DE LAPSIS
tmp0.tmp0.opp-lat1	la	226	Incertus	Passio Sanctarum Martyrum Perpetua et Felicitas
tmp1.tmp1.opp-lat1	la	99	Incertus	De canone SS. scripturarum
tmp100.tmp100.opp-lat1	la	15	SS Iulius I	Epistola Synodi Sardiniacensis ad SS Julium I Papam
tmp1001.tmp1001.opp-lat1	la	12	Vigilius Tapsensis	Vigilius Tapensis. Notitia ex Cave
tmp101.tmp101.opp-lat1	la	12	SS Iulius I	Epistola Synodi Sardiniacensis ad SS Julium I Papam [ex Hilario]
tmp1011.tmp1011.opp-lat1	la	586	SS Hormisdas	Epistolae Et Decreta
tmp1012.tmp1012.opp-lat1	la	16	SS Hormisdas	Epistola Per Universas Provincias
tmp1013.tmp1013.opp-lat1	la	23	SS Ioannes I	Epistolae
tmp1014.tmp1014.opp-lat1	la	16	Trifolius Presbyter	Ad Beatum Faustum Senatorem Contra Joannem Scytham Monachum
tmp1015.tmp1015.opp-lat1	la	6	Elpis Uxor Boethii	Hymni In Honorem Sanctorum Apostolorum Petri Et Pauli
tmp1017.tmp1017.opp-lat1	la	371	Boethius. Severinus	De Musica
tmp1018.tmp1018.opp-lat1	la	25	Nicolaus Judecus	Epistola Praefaratoria
tmp1019.tmp1019.opp-lat1	la	151	Boethius. Severinus	Euclidis Megarensis Geometriae Libri Duo Ab A M Severino Boethio Translati
tmp102.tmp102.opp-lat1	la	15	SS Iulius I	Admonitio in Epistolam Julii ad Dionysium Alexandrinum
tmp1021.tmp1021.opp-lat1	la	234	Boethius. Severinus	In Prophyrium Dialogi A Victorino Translati
tmp1023.tmp1023.opp-lat1	la	518	Boethius. Severinus	In Categorias Aristotelis Libri Quatuor
tmp1025.tmp1025.opp-lat1	la	932	Boethius	AN MANL. SEV. BOETII IN LIBRUM ARISTOTELIS DE INTERPRETATIONE. LIBRI SEX. EDITIO SECUNDA, SEU MAJORA COMMENTARIA.
tmp1026.tmp1026.opp-lat1	la	312	Boethius. Severinus	Priorum Analyticorum Aristotelis Libri Duo
tmp1027.tmp1027.opp-lat1	la	194	Boethius. Severinus	Posteriorum Analyticorum Aristotelis Libri Duo
tmp1029.tmp1029.opp-lat1	la	138	Boethius. Severinus	De Syllogismo Categorico
tmp103.tmp103.opp-lat1	la	39	SS Iulius I	Epistola Juli Episcopi Romani ad Dionysium Alexandrinum Episcopum
tmp1030.tmp1030.opp-lat1	la	206	Boethius. Severinus	De Syllogismo Hypothetico Libri Duo
tmp1031.tmp1031.opp-lat1	la	59	Boethius. Severinus	De Divisione
tmp1032.tmp1032.opp-lat1	la	76	Boethius. Severinus	Liber De Diffinitione
tmp1033.tmp1033.opp-lat1	la	367	Boethius. Severinus	Topicorum Aristotelis Libri Octo Severino Boethio Interprete
tmp1034.tmp1034.opp-lat1	la	125	Boethius. Severinus	Elencorum Sophisticorum Aristotelis Libri Duo Severino Boetio Interprete
tmp1035.tmp1035.opp-lat1	la	513	Boethius. Severinus	In Topica Ciceronis Commentariorum Libri Sex
tmp1036.tmp1036.opp-lat1	la	158	Boethius. Severinus	De Differentiis Topicis Libri Quatuor
tmp1038.tmp1038.opp-lat1	la	20	Boethius. Severinus	Speculatio De Rhethoricae Cognatione
tmp1039.tmp1039.opp-lat1	la	11	Boethius. Severinus	Locorum Rhethoricorum Distinctio
tmp104.tmp104.opp-lat1	la	103	SS Iulius I	Epistolae Ejusdem
tmp1040.tmp1040.opp-lat1	la	76	Boethius. Severinus	De Disciplina Scholarum
tmp105.tmp105.opp-lat1	la	23	SS Iulius I	Fragmenta Scriptorum SS Juliii I
tmp1053.tmp1053.opp-lat1	la	26	SS Felix IV	Epistolae Et Decreta
tmp1054.tmp1054.opp-lat1	la	36	SS Felix IV	APENDIX AD EPISTOLAS FELICIS IV.
tmp1055.tmp1055.opp-lat1	la	24	Prosperus Conversus / Prosper Ex Manichaeo Conversus	Anathematismi Et Fidei Catholicae Professio
tmp1057.tmp1057.opp-lat1	la	47	SS Bonifacius II	Epistola Et Decreta
tmp1059.tmp1059.opp-lat1	la	17	SS Bonifacius II	Epistola II Ad Eulalium Alexandrinum Episcopum
tmp106.tmp106.opp-lat1	la	12	SS Iulius I	Decreta Decem Juxta Gratianum et Ivonem
tmp1060.tmp1060.opp-lat1	la	13	SS Bonifacius II	Preces Et Justiniani Praedicti Principis
tmp1061.tmp1061.opp-lat1	la	42	Montanus Episcopus Toletanus	Epistolae
tmp1062.tmp1062.opp-lat1	la	77	Eleutherius Tornacensis	Sermones
tmp107.tmp107.opp-lat1	la	24	SS Iulius I	Epistola Increpatoria ad Orientales Episcopos Pro Causis Athanasii
tmp1076.tmp1076.opp-lat1	la	8	Felix IV	EX LIBRO III HINCMARI ARCHIEPISCOPI RHEMENSIS, ADVERSUS OBJECTA GRÆCORUM, AD ODONEM BELLOVACENSSEM ; "NEC NON EX LIBRO III RATRAMI ORBEIENSIS MONACHI…
tmp108.tmp108.opp-lat1	la	15	SS Iulius I	Epistola Orientalium ad SS Julium I Papam
tmp1081.tmp1081.opp-lat1	la	7	Felix IV	FERRANDI DIACONI EPISTOLA AD EGYPPIUM.. DB ESSENTIA TRINITATIS AC DUABUS CHRISTI NATURIS
tmp1084.tmp1084.opp-lat1	la	388	Benedictus Nursinus	Vita Operaque [Ex Libro Dialogorum Sancti Gregorii Magni Excerpta] / Prolegomena
tmp1085.tmp1085.opp-lat1	la	3170	Benedictus Nursinus	Regula
tmp1086.tmp1086.opp-lat1	la	9		Opuscula
tmp1087.tmp1087.opp-lat1	la	7		Epistola Ad Sanctum Remigium Rhemorum Antistitem Missa
tmp1088.tmp1088.opp-lat1	la	5		Sermo In Mortem Sancti Placidi
tmp1089.tmp1089.opp-lat1	la	4		OBSERVATIO CRITICA IN OPUSCULUM SUBSEQUENS
tmp109.tmp109.opp-lat1	la	50	SS Iulius I	Epistola II Contra Orientales Pro Athanasio
tmp1090.tmp1090.opp-lat1	la	20		Ordo Monasticus [Attributus]
tmp1091.tmp1091.opp-lat1	la	28		Sermo In Sanctam Scholaticam
tmp1092.tmp1092.opp-lat1	la	30	Sancti Paulus Et Stefanus Abbati	Regula Ad Monachos
tmp1093.tmp1093.opp-lat1	la	65	Ferreolus Ucetienses Episcopus	Regula Ad Monachos
tmp1094.tmp1094.opp-lat1	la	31	Auctor Incertus	Regula Monasterii Tarnatensis
tmp1095.tmp1095.opp-lat1	la	20	Auctor Incertus	Regula Monachorum Cujusdam Patris
tmp1096.tmp1096.opp-lat1	la	9	Auctor Incertus	Regula Consensoria Monachorum
tmp1097.tmp1097.opp-lat1	la	6	Auctor Incertus	Alia Regula Monachorum
tmp1098.tmp1098.opp-lat1	la	26	Auctor Incertus	Antiquus Ordo Romanus Ad Usum Monasteriorum [Ex Codice Morbacensi]
tmp110.tmp110.opp-lat1	la	33	Victorinus Afrus	Ad Justinum Manichaeum Contra Duo Principia Manichaeorum
tmp1101.tmp1101.opp-lat1	la	23	Dionysius Exiguus	Codex Canonum Ecclesiae Universae. Concilii Nicaeni Oecumenici I
tmp1102.tmp1102.opp-lat1	la	22	Dionysius Exiguus	Codex Canonum Ecclesiae Universae. Concilii Ancyrani
tmp1103.tmp1103.opp-lat1	la	13	Dionysius Exiguus	Codex Canonum Ecclesiae Universae. Concilii Neocaesariensis
tmp1104.tmp1104.opp-lat1	la	14	Dionysius Exiguus	Codex Canonum Ecclesiae Universae. Concilii Gargrensis
tmp1105.tmp1105.opp-lat1	la	28	Dionysius Exiguus	Codex Canonum Ecclesiae Universae. Concilii Antiocheni
tmp1106.tmp1106.opp-lat1	la	24	Dionysius Exiguus	Codex Canonum Ecclesiae Universae. Concilii Laodiceni
tmp1107.tmp1107.opp-lat1	la	17	Dionysius Exiguus	Codex Canonum Ecclesiae Universae. Concilii Constantinopolitani Oecumenici II
tmp1108.tmp1108.opp-lat1	la	15	Dionysius Exiguus	Codex Canonum Ecclesiae Universae. Concilii Ephesini Oecumenici III
tmp1109.tmp1109.opp-lat1	la	29	Dionysius Exiguus	Codex Canonum Ecclesiae Universae. Concilii Chalcedonensis Oecumenici IV
tmp111.tmp111.opp-lat1	la	18	Victorinus Afrus	De Verbis Scripturae
tmp112.tmp112.opp-lat1	la	22	Victorinus Afrus	De Generatione Divina
tmp1120.tmp1120.opp-lat1	la	31	Proterius Alexandrinus Episcopus	Epistola Ad Leonem Papam
tmp1122.tmp1122.opp-lat1	la	1248	Facondus Hermianensis Episcopus	Pro Defensione Trium Capitulorum Concilii Chalcedoniensis Libri XII
tmp1123.tmp1123.opp-lat1	la	13	Facondus Hermianensis Episcopus	Sympsis Chronica Annorum VIII
tmp1124.tmp1124.opp-lat1	la	56	Facondus Hermianensis Episcopus	Contra Mocianum Scholasticum
tmp1125.tmp1125.opp-lat1	la	46	Facondus Hermianensis Episcopus	Epistola Fidei Catholicae In Difensione Trium Capitulorum
tmp1126.tmp1126.opp-lat1	la	238	Fulgentius Ferrandus	Epistolae Et Opuscola
tmp1127.tmp1127.opp-lat1	la	46	Fulgentius Ferrandus	Breviatio Canonum
tmp1129.tmp1129.opp-lat1	la	11	Justus Urgellensis Episcopus	Epistola Ad Sergium Papam
tmp113.tmp113.opp-lat1	la	74	Victorinus Afrus	De Generatione Divini Verbi. ad Candidum Arianum
tmp1130.tmp1130.opp-lat1	la	121	Justus Urgellensis Episcopus	In Cantica Canticorum Salomonis Explicatio Mystica
tmp1131.tmp1131.opp-lat1	la	11	Viventulus Lugdunensis Episcopus	Epistolae
tmp1132.tmp1132.opp-lat1	la	10	Trojanus Santonensis Episcopus	Epistola Ad Eumerium Episcopum Namnetensem
tmp1133.tmp1133.opp-lat1	la	11	Pontianus Africanus Episcopus	Epistola Ad Justinianum Imperatorem
tmp1134.tmp1134.opp-lat1	la	170	Caesarius Arelatensis Episcopus	Vita Operaque [Firmino Et Viventio Episcopis]
tmp1135.tmp1135.opp-lat1	la	186	Caesarius Arelatensis Episcopus	Sermones
tmp1136.tmp1136.opp-lat1	la	25	Caesarius Arelatensis Episcopus	De Canonibus Observandis
tmp1137.tmp1137.opp-lat1	la	22	Caesarius Arelatensis Episcopus	Opusculum De Viduitate Servanda
tmp1138.tmp1138.opp-lat1	la	26	Caesarius Arelatensis Episcopus	Regula Ad Monachos
tmp1139.tmp1139.opp-lat1	la	66	Caesarius Arelatensis Episcopus	Regula Ad Virgines
tmp114.tmp114.opp-lat1	la	19	Victorinus Afrus	Candidi Ariani Epistola ad Marium Victorinum Rethorem
tmp1140.tmp1140.opp-lat1	la	22	Dionysius Exiguus	Sermo ad Sanctimoniales
tmp1141.tmp1141.opp-lat1	la	61	Caesarius Arelatensis Episcopus	Epistolae
tmp1142.tmp1142.opp-lat1	la	18	Caesarius Arelatensis Episcopus	Testamentum
tmp1143.tmp1143.opp-lat1	la	50	Caesarius Arelatensis Episcopus	Concilium Arausicanum II. De Gratia Et Libero Arbitrio
tmp1144.tmp1144.opp-lat1	la	20	Caesarius Arelatensis Episcopus	Appendix ad Opera S. Caesarii
tmp1145.tmp1145.opp-lat1	la	39	Caesarius Arelatensis Episcopus	Epistola Ad Quosdam Germanos
tmp1146.tmp1146.opp-lat1	la	20	Caesarius Arelatensis Episcopus	Epistola 'De Decem Virginibus'
tmp1147.tmp1147.opp-lat1	la	18	Caesarius Arelatensis Episcopus	Homilia
tmp1148.tmp1148.opp-lat1	la	322	Rusticus Diaconus	Contra Acephalos Disputatio
tmp1149.tmp1149.opp-lat1	la	27	Dionysius Exiguus	Opuscula Omissa
tmp115.tmp115.opp-lat1	la	384	Victorinus Afrus	Adversus Arium
tmp1150.tmp1150.opp-lat1	la	10	Leo Senonensis Episcopus	Epistola Ad Chidebertum Francorum Regem
tmp1151.tmp1151.opp-lat1	la	108	Junilius Africanus Episcopus	De Partibus Divinae Legis Liber Duo
tmp1152.tmp1152.opp-lat1	la	14	Mappinus Rhemensis Episcopus	Epistolae
tmp1153.tmp1153.opp-lat1	la	48	Arator Subdiaconus	Epistola Ad Florianum
tmp1154.tmp1154.opp-lat1	la	56	Arator Subdiaconus	Epistola Ad Vigilium
tmp1155.tmp1155.opp-lat1	la	680	Arator Subdiaconus	De Actibus Apostolorum
tmp1156.tmp1156.opp-lat1	la	33	Arator Subdiaconus	Epistola Ad Parthenium
tmp1157.tmp1157.opp-lat1	la	400	Victor Capuanus Episcopus	Ammonii Alexandrini Evangelicae Harmoniae, interprete Victore Episcopo Capuano
tmp1158.tmp1158.opp-lat1	la	12	Victor Capuanus Episcopus	Ex Catena In Quatuor Evangelia A Victore Capuano Latine Reddita
tmp1159.tmp1159.opp-lat1	la	44	Nicetus Trevirensis Episcopus	Opuscola
tmp116.tmp116.opp-lat1	la	13	Victorinus Afrus	VICTORINI DE ΟΜΟΟΥΣΙΩ (homoousio) RECIPIENDO.
tmp1160.tmp1160.opp-lat1	la	25	Nicetus Trevirensis Episcopus	Epistolae Duae
tmp1161.tmp1161.opp-lat1	la	18	Agnellus Ravennas Episcopus	Ad Armenium Epistola 'De Ratione Fidei'
tmp1162.tmp1162.opp-lat1	la	45	Aurelianus Arelatensis Episcopus	Regula Ad Monachos
tmp1163.tmp1163.opp-lat1	la	34	Aurelianus Arelatensis Episcopus	Regula Ad Virgines
tmp1164.tmp1164.opp-lat1	la	9	Aurelianus Arelatensis Episcopus	Epistola Ad Theodebertum Regem [excerpta]
tmp1165.tmp1165.opp-lat1	la	1453	Primasius Adrumetanus Episcopus	In Epistolas Sancti Pauli
tmp1166.tmp1166.opp-lat1	la	547	Primasius Adrumetanus Episcopus	Commentariorum Super Apocalypsim Beati Joannis Liber Quinque
tmp1167.tmp1167.opp-lat1	la	85	Victor Tununensis Episcopus	Chronicon Continuans Ubi Prosper Desinit
tmp1168.tmp1168.opp-lat1	la	33	Liberatus Carthaginensis Diaconus	Praefatio
tmp1169.tmp1169.opp-lat1	la	342	Liberatus Carthaginensis Diaconus	Breviarium
tmp117.tmp117.opp-lat1	la	22	Victorinus Afrus	De Trinitate Hymni
tmp1170.tmp1170.opp-lat1	la	9	Victor Capuanus Episcopus	Fragmentum De Cyclo Paschali
tmp1171.tmp1171.opp-lat1	la	500	Vigilius	Epistolae Et Decreta
tmp1172.tmp1172.opp-lat1	la	137	Vigilius	Constitutum Pro Damnatione Trium Capitolorum [Definitio Fidei Sancti Chalcedoniensis Concilii]
tmp1173.tmp1173.opp-lat1	la	223	Justinianus Imperator	Liber Adversus Origenem
tmp1174.tmp1174.opp-lat1	la	123	Justinianus Imperator	Adversus Nonnullos. Impium Theodorum Atque Iniqua Ejus Dogmata
tmp1176.tmp1176.opp-lat1	la	244	Gildas Sapiens	De Excidio Britanniae Liber Querolus
tmp1178.tmp1178.opp-lat1	la	111	Pelagius I	Epistolae
tmp1179.tmp1179.opp-lat1	la	1569	Cassiodorus Vivariensis Abbas	Variarum Libri Duodecim
tmp118.tmp118.opp-lat1	la	191	Victorinus Afrus	In Epistola Pauli ad Galatas
tmp1180.tmp1180.opp-lat1	la	1340	Cassiodorus Vivariensis Abbas	Historia Ecclesiastica Vocata Tripartita
tmp1181.tmp1181.opp-lat1	la	109	Cassiodorus Vivariensis Abbas	Chronicum Ad Theodorum Regem
tmp1182.tmp1182.opp-lat1	la	17	Cassiodorus Vivariensis Abbas	Computus Paschalis
tmp1184.tmp1184.opp-lat1	la	3754	Cassiodorus Vivariensis Abbas	In Psalterium Expositio
tmp1185.tmp1185.opp-lat1	la	247	Cassiodorus Vivariensis Abbas	Expositio In Cantica Canticorum [Attributa]
tmp1186.tmp1186.opp-lat1	la	152	Cassiodorus Vivariensis Abbas	De Institutione Divinarum Litterarum
tmp1187.tmp1187.opp-lat1	la	219	Cassiodorus Vivariensis Abbas	De Artibus Ac Disciplinis Liberalium Litterarum
tmp1188.tmp1188.opp-lat1	la	92	Cassiodorus Vivariensis Abbas	De Oratione Et De Octo Partibus Orationis [Attributum]
tmp1189.tmp1189.opp-lat1	la	111	Cassiodorus Vivariensis Abbas	De Orthographia
tmp119.tmp119.opp-lat1	la	142	Victorinus Afrus	In Epistola Pauli ad Philippenses Liber Unicus
tmp1190.tmp1190.opp-lat1	la	49	Cassiodorus Vivariensis Abbas	De Schematibus Et Tropis Necnon Et Quibusdam Locis Rethoricis [Incertus]
tmp1191.tmp1191.opp-lat1	la	98	Cassiodorus Vivariensis Abbas	De Anima
tmp1192.tmp1192.opp-lat1	la	353	Cassiodorus Vivariensis Abbas	Complexiones In Epistollis Apostolorum
tmp1195.tmp1195.opp-lat1	la	378	Fredegarius Scholasticus	Chronicum Sive Appendix Ad Gregorii Turonensis Historiam Francorum
tmp1197.tmp1197.opp-lat1	la	32	Fredegarius Scholasticus	Fragmenta Quae Ad Historiam Francorum Pertinent
tmp1198.tmp1198.opp-lat1	la	521	Gregorius Turonensis Episcopus	Libri Miraculorum
tmp1199.tmp1199.opp-lat1	la	364	Gregorius Turonensis Episcopus	Liber De Gloria Beatorum Confessorum
tmp120.tmp120.opp-lat1	la	220	Victorinus Afrus	In Epistolam Pauli ad Ephesios
tmp1200.tmp1200.opp-lat1	la	14	Gregorius Turonensis Episcopus	De Virtutibus Sancti Martini Episcopi
tmp1202.tmp1202.opp-lat1	la	13	Gregorius Turonensis Episcopus	Prosa de Sancto Martino
tmp1203.tmp1203.opp-lat1	la	362	Gregorius Turonensis Episcopus	Vitae Patrum
tmp1204.tmp1204.opp-lat1	la	15	Gregorius Turonensis Episcopus	Fragmenta Commentarii in Psalmos
tmp1205.tmp1205.opp-lat1	la	35	Gregorius Turonensis Episcopus	Opera Sancto Gregorio Episcopo Turonensi Attributa
tmp1206.tmp1206.opp-lat1	la	55	Gregorius Turonensis Episcopus	Historia Septem Dormientium
tmp1207.tmp1207.opp-lat1	la	128	Gregorius Turonensis Episcopus	Vita Sancti Ardii Abbatis
tmp1208.tmp1208.opp-lat1	la	243	Gregorius Turonensis Episcopus	Antiqua Monumenta Quae Gregorii Turonensis Opera Illustrant
tmp1209.tmp1209.opp-lat1	la	31	Ioannes III	Epistola Ad Episcopos Germaniae Et Galliae
tmp121.tmp121.opp-lat1	la	55	Victorinus Afrus	De Physicis Liber
tmp1210.tmp1210.opp-lat1	la	14	Ioannes III	Epistola Ad Eraldum Viennae Antistitem
tmp1212.tmp1212.opp-lat1	la	25	Martinus Dumiensis Episcopus Bracarensis	Opuscolum Libellus De Moribus
tmp1219.tmp1219.opp-lat1	la	13	Martinus Dumiensis Episcopus Bracarensis	Epitaphium
tmp122.tmp122.opp-lat1	la	48	Osius Cordubensi Episcopus	Sententiae in Concilio Sardiniacensis
tmp1220.tmp1220.opp-lat1	la	95	Germanus Parisiensis Episcopus	Vita
tmp1221.tmp1221.opp-lat1	la	20	Germanus Parisiensis Episcopus	Epistola Ad Brunichildem Reginam
tmp1222.tmp1222.opp-lat1	la	24	Germanus Parisiensis Episcopus	Privilegium Monasterii Sancti Germani
tmp1223.tmp1223.opp-lat1	la	48	Germanus Parisiensis Episcopus	Expositio Brevis Antiquae Liturgiae Gallicanae
tmp1224.tmp1224.opp-lat1	la	1027	Germanus Parisiensis Episcopus	De Liturgia Gallicana Libri Tres
tmp1225.tmp1225.opp-lat1	la	143	Germanus Parisiensis Episcopus	De Cursu Gallicano Disquisitio
tmp1226.tmp1226.opp-lat1	la	101	Germanus Parisiensis Episcopus	Probationes Quasdam Liturgiae Gallicanae
tmp1227.tmp1227.opp-lat1	la	37	Germanus Parisiensis Episcopus	Sacrae Scripturae Lectiones
tmp1228.tmp1228.opp-lat1	la	504	Anomynus	Sacramentarum Gallicanum
tmp1229.tmp1229.opp-lat1	la	85	Anomynus	Antiphonarium Monasterii Benchorensis
tmp123.tmp123.opp-lat1	la	19	Osius Cordubensi Episcopus	Epistola ad Constantium Augustum
tmp1230.tmp1230.opp-lat1	la	19	Anomynus	Origo Cantuum Et Cursum Ecclesiasticorum Ex Codice Vetustissimo
tmp1231.tmp1231.opp-lat1	la	45	Anomynus	Antiquum Martyrologium Gallicanum
tmp1232.tmp1232.opp-lat1	la	29	Anomynus	Calendarium Anglicanum
tmp1233.tmp1233.opp-lat1	la	23	Anomynus	Veteres Litaniae Anglicanae
tmp1234.tmp1234.opp-lat1	la	117	Venantius Fortunatus Episcopus	Sanctae Radegundis Reginae Vita Duobus Libris Composita
tmp1235.tmp1235.opp-lat1	la	16	Radegundis Regina Franciae	Testamentum
tmp1236.tmp1236.opp-lat1	la	13	Ioannes III	DECRETUM EPISCOPORUM, QUOD SUSCEPTA BEATÆ RADEGUNDIS EPISTOLA CONSCRIPSERUNT
tmp1237.tmp1237.opp-lat1	la	16	Benedictus I	Fragmentum Epistolae Ad Grandensem Patriarcham
tmp1238.tmp1238.opp-lat1	la	24	Benedictus I	Epistola Ad David Episcopum
tmp1239.tmp1239.opp-lat1	la	22	Licinianus Carthaginensis Episcopus	Epistola Ad Gregorium Papam
tmp124.tmp124.opp-lat1	la	16	SS Liberius	Oratio Marcellinam S Ambrosii Sororem Dato Verginitatis Velo Consecrantis
tmp1240.tmp1240.opp-lat1	la	38	Licinianus Carthaginensis Episcopus	Epistola Ad Epiphanium Diaconum
tmp1241.tmp1241.opp-lat1	la	17	Licinianus Carthaginensis Episcopus	Epistola Ad Vincentium Episcopum Ebositanae Insulae
tmp1242.tmp1242.opp-lat1	la	15	Veranus	Sententia De Castitate Sacerdotum
tmp1243.tmp1243.opp-lat1	la	225	Pelagius II	Epistolae Et Decreta
tmp1244.tmp1244.opp-lat1	la	37	Aunarius Autissiodorensis Episcopus	Concilium Antissiodorense
tmp1245.tmp1245.opp-lat1	la	14	Aunarius Autissiodorensis Episcopus	Epistola Ad Stephanum Abbatem
tmp1246.tmp1246.opp-lat1	la	15	Aunarius Autissiodorensis Episcopus	Stephani Abbatis Epistola Ad Sanctum Aunarium
tmp1247.tmp1247.opp-lat1	la	23	Sedatus Biterrensis Episcopus	Homilia De Epiphania
tmp1248.tmp1248.opp-lat1	la	65	Brigida	Sanctae Brigidae Virginis Vita A Cogitoso Adornata
tmp1249.tmp1249.opp-lat1	la	36	Marius Aventicensis Episcopus	Chronicum
tmp125.tmp125.opp-lat1	la	157	SS Liberius	Epistolae et Dicta
tmp1250.tmp1250.opp-lat1	la	213	Luculentus	In Aliquot Novi Testamenti Partes Commentarii [Ex Codicibus Priscis]
tmp1251.tmp1251.opp-lat1	la	15	Joannes Arelatensis Episcopus	Epistola Ad Virgines Monasterii Sanctae Mariae
tmp1252.tmp1252.opp-lat1	la	38	Joannes Biclarensis Abbas	Chronicum Continuans Ubi Victor Desinit
tmp1253.tmp1253.opp-lat1	la	88	Leandrus Hispaliensis Episcopus	Regula
tmp1254.tmp1254.opp-lat1	la	13	Ioannes III	BEATORUM LEANDRI, ISIDORI ET FLORENTINÆ
tmp1255.tmp1255.opp-lat1	la	25	Leandrus Hispaliensis Episcopus	Homilia In Laudem Ecclesiae
tmp1256.tmp1256.opp-lat1	la	17	Florianus Abbas Romani Monasterii	Epistola Ad Sanctum Nicetium
tmp1257.tmp1257.opp-lat1	la	505	Justinianus Imperator	Novellae Ad Religionem Pertinentes
tmp1258.tmp1258.opp-lat1	la	230	Justinianus Imperator	Leges Selectae
tmp1259.tmp1259.opp-lat1	la	16	Theodoricus Rex Gothorum	Praeceptio Missa Per Germanum et Carosum Episcopum
tmp126.tmp126.opp-lat1	la	35	SS Liberius	Gesta Liberii Papae
tmp1260.tmp1260.opp-lat1	la	18	Theodoricus Rex Gothorum	Praeceptio Altera Missa Ad Synodum
tmp1261.tmp1261.opp-lat1	la	16	Theodoricus Rex Gothorum	Ad Theodoricum Regem Relatio Episcoporum
tmp1262.tmp1262.opp-lat1	la	15	Theodoricus Rex Gothorum	Praeceptio Tertia
tmp1263.tmp1263.opp-lat1	la	16	Theodoricus Rex Gothorum	Synodo Ecclesiasticae Vir Spectabilis Anagnosticus Regis
tmp1264.tmp1264.opp-lat1	la	14	Theodoricus Rex Gothorum	Praeceptio Quarta
tmp1265.tmp1265.opp-lat1	la	15	Clodoveus I Rex Francorum	Praeceptum Ad Episcopos Post Bellum Gothicum
tmp1266.tmp1266.opp-lat1	la	18	Clotarius I Rex Francorum	Constitutio Generalis
tmp1267.tmp1267.opp-lat1	la	15	Chidelbertus II Rex Francorum	Constitutio De Abolendis Reliquis Idolatriae
tmp1268.tmp1268.opp-lat1	la	15	Recaredus Rex Visigotorum	Edictum De Confirmatione Concilii Toletani
tmp1269.tmp1269.opp-lat1	la	17	Ioannes III	Ad Sigebertum Regem Epistola Concilii Parisiensis
tmp127.tmp127.opp-lat1	la	9	SS Liberius	Epistola 01 ad Athanasium Episcopum
tmp1270.tmp1270.opp-lat1	la	7254	Auctores Varii	DE VITIS PATRUM LIBRI DECEM / Vitae Patrum sive Historiae Eremiticae Libri Decem
tmp1272.tmp1272.opp-lat1	la	648	SS Gregorius I Magnus	Vita [Joanne Diacono]
tmp1273.tmp1273.opp-lat1	la	802	SS Gregorius I Magnus	Vita [Ex Ejus Scripstis]
tmp1274.tmp1274.opp-lat1	la	10		Tabulae Donariorum Marmoreae / TABULA MARMOREA AD PORTICUM S. PETRI PARIETI AFFIXA
tmp1275.tmp1275.opp-lat1	la	27		DE TABULIS DONARIORUM MARMOREIS
tmp1276.tmp1276.opp-lat1	la	2526		Moralium Libri Sive Expositio In Librum Beati Job. Pars I
tmp1277.tmp1277.opp-lat1	la	3228	Gregorius I Magnus	Moralium Libri Sive Expositio In Librum Beati Job. Pars II
tmp1279.tmp1279.opp-lat1	la	1210	Gregorius I Magnus	Homiliarum In Ezechielem Prophetam Libri Duo
tmp128.tmp128.opp-lat1	la	11	SS Liberius	Epistola 02 Rescriptum Athanasii ad Liberium Papam
tmp1281.tmp1281.opp-lat1	la	1017	Gregorius I Magnus	Homiliarum In Evangelia Libri Duo
tmp1282.tmp1282.opp-lat1	la	538	Gregorius I Magnus	Regulae Pastoralis Liber
tmp1283.tmp1283.opp-lat1	la	13	Gregorius I Magnus	ARGUMENTUM IN QUATUOR LIBROS DIALOGORUM SANCTI GRGORII MAGNI
tmp1284.tmp1284.opp-lat1	la	46	Gregorius I Magnus	VINDICIÆ DIALOGORUM SANCTI GREGORII MAGNI &gt; AUCTOUE PETRO GUSSANVILLÆO
tmp1287.tmp1287.opp-lat1	la	866	Gregorius I Magnus	Dialogorum Libri IV De Vita Et Miraculis Patrum Italicorum
tmp1288.tmp1288.opp-lat1	la	5	Gregorius I Magnus	(Regulae Pastoralis) Variae Lectiones Prolixiores
tmp129.tmp129.opp-lat1	la	17	SS Liberius	Epistola 03 ad Omnes Generaliter Episcopos
tmp1291.tmp1291.opp-lat1	la	4236	Gregorius I Magnus	Registri Epistolarum
tmp1292.tmp1292.opp-lat1	la	117	Gregorius I Magnus	Registri Epistolarum [Appendix]
tmp1294.tmp1294.opp-lat1	la	945	Gregorius I Magnus	Liber Sacramentorum
tmp1295.tmp1295.opp-lat1	la	119	Gregorius I Magnus	Liber Sacramentorum. Appendix
tmp1297.tmp1297.opp-lat1	la	430	Gregorius I Magnus	Liber Antiphonarius
tmp1298.tmp1298.opp-lat1	la	10	Gregorius I Magnus	Liber Antiphonarius. Appendix
tmp1299.tmp1299.opp-lat1	la	12	Gregorius I Magnus	(Liber Responsalis.) Observationes Praeviae
tmp130.tmp130.opp-lat1	la	11	SS Liberius	Epistola 04 Athanasii et Aegyptorum Episcoporum ad Liberum Papam
tmp1300.tmp1300.opp-lat1	la	742	Gregorius I Magnus	Liber Responsalis
tmp1301.tmp1301.opp-lat1	la	12	Gregorius I Magnus	Hymni A Beato Gregorio Papa Conscripti
tmp1303.tmp1303.opp-lat1	la	1679	Gregorius I Magnus	In Librum Primum Regum Variarum Expositionum Libri Sex
tmp1304.tmp1304.opp-lat1	la	280	Gregorius I Magnus	Super Cantica Canticorum Expositio
tmp1306.tmp1306.opp-lat1	la	405	Gregorius I Magnus	In Septem Pslamos Poenitentiales Expositio
tmp1308.tmp1308.opp-lat1	la	73	Gregorius I Magnus	Concordia Quorumdam Testimoniorum
tmp1309.tmp1309.opp-lat1	la	2140	Paterius Notarius Gregorii I	Liber De Expositione Veteris Ac Novi Testamenti
tmp131.tmp131.opp-lat1	la	14	SS Liberius	Epistola 05 ad Athanasium et Episcopos Aegyptios Responsoria
tmp1310.tmp1310.opp-lat1	la	1388	Alulfus Tornacensis	De Expositione Novi Testamenti
tmp1312.tmp1312.opp-lat1	la	16	Eutropius Episcopus	Epistola 'De Octo Vitiis'
tmp1313.tmp1313.opp-lat1	la	17	Eutropius Episcopus	Epistola 'De Discrictione Monachorum Et Ruina Monasteriorum'
tmp1315.tmp1315.opp-lat1	la	7	Tarra Monachus	Epistola Ad Recaredum Regem
tmp1316.tmp1316.opp-lat1	la	5	Dinothus Abbas	Vita Operaque [Ex Fabric Biblioth] / NOTITIA HISTORICA IN DINOTHUM ABBATEM
tmp1317.tmp1317.opp-lat1	la	9	Dinothus Abbas	Responsio Ad Augustinum Monachum
tmp1318.tmp1318.opp-lat1	la	4	Dynamus Patricius	Vita Operaque [Ex Fabricii Bibl]
tmp1319.tmp1319.opp-lat1	la	6	Dynamus Patricius	Epistolae Duae
tmp132.tmp132.opp-lat1	la	10	Potamuius Episcopus	Vita Operaque [Editor]
tmp1320.tmp1320.opp-lat1	la	22	Dynamus Patricius	Vita Sancti Marii
tmp1321.tmp1321.opp-lat1	la	28	Dynamus Patricius	Vita Sancti Maximi
tmp1322.tmp1322.opp-lat1	la	13	Augustinus Apostolus Anglorum	Vita Operaque / IN VITAM SANCTI AUGUSTINI ADMONITIO
tmp1323.tmp1323.opp-lat1	la	170	Augustinus Apostolus Anglorum	Vita Operaque [Auctore Gocelino Monacho] / VITA S. AUGUSTINI, AUCTORE GOCELINO MONACHO
tmp1324.tmp1324.opp-lat1	la	4	Augustinus Apostolus Anglorum	Epistolae
tmp1325.tmp1325.opp-lat1	la	9	Augustinus Apostolus Anglorum	Fondatio Abbatiae
tmp1326.tmp1326.opp-lat1	la	7	Augustinus Apostolus Anglorum	Privilegium Abbatiae Cantauriensis A Sancto Augustino Datum
tmp1327.tmp1327.opp-lat1	la	8	SS Bonifacius IV	Concilium Romanum [AD 0610]
tmp1328.tmp1328.opp-lat1	la	6	Concilium Romanum III	Decretum Synodi
tmp1329.tmp1329.opp-lat1	la	4	Concilium Romanum III	Epistola Ad Athelbertum Regem Anglicorum
tmp133.tmp133.opp-lat1	la	34	Potamuius Episcopus	Tractatus Duo
tmp1330.tmp1330.opp-lat1	la	6	Bulgaranus Comes	Vita Operaque [Ex Antonii Bibl Hisp]
tmp1331.tmp1331.opp-lat1	la	14	Bulgaranus Comes	Epistolae Tres Ad Episcopum Franciae Directae
tmp1333.tmp1333.opp-lat1	la	7	Paulus Emeritanus Diaconus	Ad Exterum Res Hispanas Amantem
tmp1334.tmp1334.opp-lat1	la	5	Paulus Emeritanus Diaconus	Exemplaria Pauli Collecta
tmp1335.tmp1335.opp-lat1	la	190	Paulus Emeritanus Diaconus	De Vita Patrum Emeritensium
tmp1336.tmp1336.opp-lat1	la	77	Tamaius De Vargas. Thomas	Apospasmaton De Rebus Emeritensibus Ex Hispania Antiqua
tmp1337.tmp1337.opp-lat1	la	7	Gondemarus Rex Gothorum	Vita Operaque [Ex Mariana Hist Esp] / NOTITIA HISTORICA IN GONDEMARUM
tmp1338.tmp1338.opp-lat1	la	7	Gondemarus Rex Gothorum	Decretum De Ecclesia Toletana
tmp1339.tmp1339.opp-lat1	la	4	(S. Benedictus Discipulus?)	NOTITIA HISTORICA IN MARCUM CASSINENSEM
tmp1340.tmp1340.opp-lat1	la	7	Marcus Cassinensis	Carmen De Sancto Benedicto
tmp1341.tmp1341.opp-lat1	la	3	Warnaharius Lingonensis Episcopus	Vita Operaque [Fabric Biblioth] / NOTITIA HISTORICA IN S. WARNAHARIUM
tmp1342.tmp1342.opp-lat1	la	36	Warnaharius Lingonensis Episcopus	Acta Sanctorum Martyrum
tmp1343.tmp1343.opp-lat1	la	18	Warnaharius Lingonensis Episcopus	Vita Sancti Desiderii
tmp1344.tmp1344.opp-lat1	la	52	Columbanus Hibernus	Regula Coenobialis [Ex Gallandii Biblioth]
tmp1345.tmp1345.opp-lat1	la	18	Columbanus Hibernus	De Poenitentiarum Mensura Taxanda Liber
tmp1346.tmp1346.opp-lat1	la	108	Columbanus Hibernus	Instructiones Variae Vulgo Dictae Semones
tmp1347.tmp1347.opp-lat1	la	92	Columbanus Hibernus	Epistolae Sex Ad Diversos
tmp1348.tmp1348.opp-lat1	la	40	Columbanus Hibernus	Carmina
tmp1349.tmp1349.opp-lat1	la	13	Columbanus Hibernus	Diplomata
tmp1350.tmp1350.opp-lat1	la	3	Alphanus Beneventianus Episcopus	Vita Operaque [Ex Italia Sacra]
tmp1351.tmp1351.opp-lat1	la	5	Alphanus Beneventianus Episcopus	Charta Renuntiationis Jurium Ecclesiae Sancti Martini
tmp1352.tmp1352.opp-lat1	la	3	Alphanus Beneventianus Episcopus	Vita Operaque [Ex Frabricii Biblioth]
tmp1353.tmp1353.opp-lat1	la	31	Alphanus Beneventianus Episcopus	Interpretatio Mystica Progenitorum Christi
tmp1354.tmp1354.opp-lat1	la	29	Alphanus Beneventianus Episcopus	Explanatio Eorundem Nominum Ab Eodem Compilata
tmp1355.tmp1355.opp-lat1	la	4		NOTITIA HISTORICA IN ETHELBERTHUM
tmp1356.tmp1356.opp-lat1	la	13	Ethelbertus Anglorum Rex	Donationes Ad Diversas Ecclesias
tmp1357.tmp1357.opp-lat1	la	40	Ethelbertus Anglorum Rex	Decretum De Rebus Dei Et Ecclesiae Non Abstrahendis
tmp1358.tmp1358.opp-lat1	la	7	SS Adeodatus I	Epistola Ad Gordianum Hispaliensem Episcopum
tmp1359.tmp1359.opp-lat1	la	4	SS Adeodatus I	Decretum De Electione Romani Pontifici Deusdedit [Adeusdati]
tmp1360.tmp1360.opp-lat1	la	6	Sisebutus Gothorum Rex	Vita Operaque [Ex Antonii Biblioth]
tmp1361.tmp1361.opp-lat1	la	53	Sisebutus Gothorum Rex	Epistolae
tmp1362.tmp1362.opp-lat1	la	26	Sisebutus Gothorum Rex	Vita Et Passio Sancti Desideri
tmp1363.tmp1363.opp-lat1	la	5	Bertichramnus Cenomanensis Episcopus	Fortunati Versus Ad Bertichramnum
tmp1364.tmp1364.opp-lat1	la	69	Bertichramnus Cenomanensis Episcopus	Testamentum
tmp1365.tmp1365.opp-lat1	la	5	Protandius Vesuntinus Archiepiscopus	Vita Operaque [Ex Dunod] / ΝΟΤITIΑ HISTORICA IN PROTADI
tmp1366.tmp1366.opp-lat1	la	33	Protandius Vesuntinus Archiepiscopus	Liturgia
tmp1367.tmp1367.opp-lat1	la	23	Protandius Vesuntinus Archiepiscopus	Carta Restaurationis Capituli Sancti Stephani
tmp1368.tmp1368.opp-lat1	la	4	Protandius Vesuntinus Archiepiscopus	Catalogus Episcoporum Sanctae Bisunticensis Ecclesiae
tmp1369.tmp1369.opp-lat1	la	8	Protandius Vesuntinus Archiepiscopus	Catalogus Alter Episcoporum Vesuntionensis Ecclesiae
tmp1370.tmp1370.opp-lat1	la	19	SS Bonifacius V	Epistolae Tres
tmp1371.tmp1371.opp-lat1	la	6	SS Bonifacius V	Epistola Ad Justum Catauriensem Archiepiscopum
tmp1372.tmp1372.opp-lat1	la	9	Sonniatus Rhemensis Archiepiscopus	Statuta
tmp1373.tmp1373.opp-lat1	la	3	Verus Ruthenensis Episcopus	Vita Operaque [Ex Fabric Biblioth] / NOTITIA HISTORICA IN VERUM
tmp1374.tmp1374.opp-lat1	la	5	Verus Ruthenensis Episcopus	Epistolae (Duae)
tmp1375.tmp1375.opp-lat1	la	6	Chlotarius II Francorum Rex	Ecclesiasticae Praeceptiones. Decretio De Servis Et Asilis [AD 0595]
tmp1376.tmp1376.opp-lat1	la	13	Chlotarius II Francorum Rex	Edictum De Synodo Parisiensi [AD 0615]
tmp1377.tmp1377.opp-lat1	la	4	Chlotarius II Francorum Rex	Praeceptum Pro Monasterio Sancti Dionysii
tmp1378.tmp1378.opp-lat1	la	5	Chlotarius II Francorum Rex	Epistola Ad Arnulphum
tmp1379.tmp1379.opp-lat1	la	31	Chlotarius II Francorum Rex	Charta Qua Lonegisilus Monasteriolum A Se Conditum Ac Quidquid Acquisivit
tmp1380.tmp1380.opp-lat1	la	57	SS Honorius I	Epistolae
tmp1381.tmp1381.opp-lat1	la	36	SS Honorius I	Documenta Varia
tmp1382.tmp1382.opp-lat1	la	244	Dagobertus Francorum Rex	Ecclesiasticae Preceptiones
tmp1383.tmp1383.opp-lat1	la	18	Hadoinudus Cenomanensis Episcopus	Scripta Quae Exstant
tmp1384.tmp1384.opp-lat1	la	67	Sulpicius Bituricensis Episcopus	Vita
tmp1385.tmp1385.opp-lat1	la	9	Sulpicius Bituricensis Episcopus	Epistolae Tres
tmp1386.tmp1386.opp-lat1	la	7		NOTITIA HISTORICA IN SANCTUM AUTBERTUM
tmp1387.tmp1387.opp-lat1	la	6	Autbertus Cameracensis Episcopus	Charta De Monasterio Wallerensi
tmp1388.tmp1388.opp-lat1	la	27	SS Ioannes IV	Epistolae
tmp1389.tmp1389.opp-lat1	la	4	Maximus Caesaraugustanus Episcopus	Epistola Ad Argebatum Episcopum Portugalensem
tmp1390.tmp1390.opp-lat1	la	45	Maximus Caesaraugustanus Episcopus	Chronicon
tmp1391.tmp1391.opp-lat1	la	9	Eutrandus Ticinensis Diaconus	Chronicon
tmp1392.tmp1392.opp-lat1	la	7	Victor Carthaginensis Episcopus	Vita Operaque [Ex Baron Annal]
tmp1393.tmp1393.opp-lat1	la	11	Victor Carthaginensis Episcopus	Epistola Ad Theodorum Papam
tmp1394.tmp1394.opp-lat1	la	169	Braulio Caesaraugustiani Episcopus	Epistolae
tmp1395.tmp1395.opp-lat1	la	52	Braulio Caesaraugustiani Episcopus	Vita S. Aemiliani Confessoris
tmp1396.tmp1396.opp-lat1	la	18	Braulio Caesaraugustiani Episcopus	Acta De Martyribus Caesaraugustianis
tmp1397.tmp1397.opp-lat1	la	14	Taio Caesaraugustianus Episcopus	Epistolae
tmp1398.tmp1398.opp-lat1	la	1027	Taio Caesaraugustianus Episcopus	Sententiarum Libri Quinque
tmp1399.tmp1399.opp-lat1	la	10	Taio Caesaraugustianus Episcopus	De Visione Taionis Episcopus
tmp1401.tmp1401.opp-lat1	la	149	Isidorus Hispaliensis	Appendix
tmp1402.tmp1402.opp-lat1	la	451	Isidorus Hispaliensis	Variae Lectiones
tmp1403.tmp1403.opp-lat1	la	395	Isidorus Hispalensis	Differentiarum Sive De Proprietate Sermonum Libri Duo
tmp1404.tmp1404.opp-lat1	la	145	Isidorus Hispalensis	Allegoriae Quaedam Sacrae Scripturae
tmp1405.tmp1405.opp-lat1	la	121	Isidorus Hispalensis	De Ortu Et Obitu Patrum Qui In Scriptura Laudibus Efferuntur
tmp1406.tmp1406.opp-lat1	la	116	Isidorus Hispalensis	In Libros Veteris Ac Novi Testamenti Proemia
tmp1407.tmp1407.opp-lat1	la	98	Isidorus Hispalensis	Liber Numerorum Qui In Sanctis Scripturis Occurrunt
tmp1408.tmp1408.opp-lat1	la	34	Isidorus Hispalensis	De Veteri Et Novo Testamento Quaestiones
tmp1409.tmp1409.opp-lat1	la	956	Isidorus Hispalensis	Mysticorum Expositiones Sacramentorum Seu Quaestiones In Vetus Testamentum
tmp1410.tmp1410.opp-lat1	la	47	Isidorus Hispalensis	Appendix Ad Libros Regum
tmp1411.tmp1411.opp-lat1	la	54	Isidorus Hispalensis	VARIAE LECTIONES
tmp1413.tmp1413.opp-lat1	la	410	Isidorus Hispalensis	De Fide Catholica Ex Veteri Et Novo Testamento Contra Judeos
tmp1414.tmp1414.opp-lat1	la	948	Isidorus Hispalensis	Sententiarum Libri Tres
tmp1415.tmp1415.opp-lat1	la	410	Isidorus Hispalensis	De Ecclesiasticis Officiis
tmp1416.tmp1416.opp-lat1	la	188	Isidorus Hispalensis	Synonyma De Lamentatione Animae Peccatricis
tmp1417.tmp1417.opp-lat1	la	128	Isidorus Hispalensis	Regula Monachorum
tmp1418.tmp1418.opp-lat1	la	93	Isidorus Hispalensis	Epistolae
tmp1419.tmp1419.opp-lat1	la	183	Isidorus Hispalensis	De Ordine Creaturarum Liber
tmp1421.tmp1421.opp-lat1	la	11	Isidorus Hispalensis	EXCELLENTISSIMO ET EMINENTISSIMO PRINCIPI, ET D. D. LUDOVICO BORBONIO S. R. E. PRESBYTERO CARDINALI TIT. S. MARIÆ DE SCALA , ARCHIEPISCOPO TOLETANO…
tmp1422.tmp1422.opp-lat1	la	235	Isidorus Hispalensis	De Natura Rerum Ad Sisebestum Regem Liber
tmp1423.tmp1423.opp-lat1	la	200	Isidorus Hispalensis	Chronicon
tmp1424.tmp1424.opp-lat1	la	117	Isidorus Hispalensis	Historia De Regibus Gothorum. Wandalorum Et Suevorum
tmp1425.tmp1425.opp-lat1	la	126	Isidorus Hispalensis	De Viris Illustribus Liber
tmp1426.tmp1426.opp-lat1	la	11	Auctor Incertus	Archiepiscopi Toletani Veteres (Appendix II)
tmp1427.tmp1427.opp-lat1	la	28	Isidorus Hispalensis	Carmina [Ascripta] (Appendix III)
tmp1428.tmp1428.opp-lat1	la	19	Isidorus Hispalensis	Chronica Regum Visigothorum (Incertus) (Appendix IV)
tmp1429.tmp1429.opp-lat1	la	19	Auctor Incertus	Chronologia,et series Gothicorum regum ex Codice Reliovaticano 667 (Appendix V)
tmp1430.tmp1430.opp-lat1	la	78	Isidorus Hispalensis	Expositio In Canticum Canticorum Salomonis [Incertus] (Appendix VI)
tmp1431.tmp1431.opp-lat1	la	72	Isidorus Hispalensis	De Conflictu Vitiorum Et Virtutum (Incertus) (Appendix VII)
tmp1432.tmp1432.opp-lat1	la	49	Isidorus Hispalensis	Expositio In Missa (Incertus) (Appendix VIII)
tmp1433.tmp1433.opp-lat1	la	268	Isidorus Hispalensis	Sententiarum Liber Quartus (Incertus) (Appendix IX)
tmp1434.tmp1434.opp-lat1	la	20	Isidorus Hispalensis	Exhortatio Humilitatis (Incertus) (Appendix X)
tmp1435.tmp1435.opp-lat1	la	87	Isidorus Hispalensis	Testimonia Divinae Scripturae Et Patrum (Incertus)
tmp1436.tmp1436.opp-lat1	la	59	Isidorus Hispalensis	Sermones (Incertus)
tmp1437.tmp1437.opp-lat1	la	88	Isidorus Hispalensis	De Ecclesiasticis Dogmatibus (Incertus)
tmp1438.tmp1438.opp-lat1	la	25	Isidorus Hispalensis	Sentantiae Differentiarum De Activa Vita Atque Contemplativa [Incertus] (Appendix XIV)
tmp1439.tmp1439.opp-lat1	la	30	Isidorus Hispalensis	NORMA VIVENDI (Appendix XV)
tmp1440.tmp1440.opp-lat1	la	20	Isidorus Hispalensis	Exhortatio Poenitendi Cum Consolatione Et Misericordia Dei [Incertus]
tmp1441.tmp1441.opp-lat1	la	34	Isidorus Hispalensis	Lamentum Poenitantiae (Incertus)
tmp1442.tmp1442.opp-lat1	la	76	Isidorus Hispalensis	ORATIO PRO CURREPTIUNE VITÆ. FLENDA SEMPER PECCATA (Appendix XVIII)
tmp1443.tmp1443.opp-lat1	la	8	Isidorus Hispalensis	Oratio Contra Insidias Diaboli (Incertus)
tmp1444.tmp1444.opp-lat1	la	109	Isidorus Hispalensis	Liber De Ortu Et Obitu Patrum Incertus
tmp1445.tmp1445.opp-lat1	la	50	Isidorus Hispalensis	Liber De Numeris (Incertus)
tmp1446.tmp1446.opp-lat1	la	92	Isidorus Hispalensis	Glossae in Sacram Scripturam
tmp1447.tmp1447.opp-lat1	la	71	Isidorus Hispalensis	Differentiarum, sive de Proprietate Sermonum, Liber
tmp1448.tmp1448.opp-lat1	la	245	Isidorus Hispalensis	Liber Glossarum (Appendix XXIV)
tmp1449.tmp1449.opp-lat1	la	292	Isidorus Hispaliensis	Collectio Canonum S. Isidoro Ascripta
tmp1450.tmp1450.opp-lat1	la	323	Isidorus Hispaliensis	Documenta / Graecorum Concilia
tmp1451.tmp1451.opp-lat1	la	201	Isidorus Hispaliensis	Documenta / Africae Concilia
tmp1452.tmp1452.opp-lat1	la	208	Isidorus Hispaliensis	Documenta / Galliae Concilia
tmp1453.tmp1453.opp-lat1	la	1057		Documenta / Concilia Hispaniae
tmp1454.tmp1454.opp-lat1	la	697	Isidorus Hispaliensis	Epistolae Decretalium
tmp1456.tmp1456.opp-lat1	la	25	Isidorus Hispaliensis	Liturgia Mozarabica [Benedictio Aque]
tmp1457.tmp1457.opp-lat1	la	4090	Isidorus Hispaliensis	Liturgia Mozarabica [Missale Mixtum]
tmp1458.tmp1458.opp-lat1	la	5	Isidorus Hispaliensis	Liturgia Mozarabica [Benedictio Panis]
tmp1459.tmp1459.opp-lat1	la	24	Isidorus Hispaliensis	Tabula ad Inveniendum que Continentur in Isto Missali
tmp1460.tmp1460.opp-lat1	la	49	Isidorus Hispaliensis	Missa Sancti Pelagii Martyris (Appendix Prima)
tmp1461.tmp1461.opp-lat1	la	25	Isidorus Hispaliensis	Appendix (Secunda). Calendaria
tmp175.tmp175.opp-lat1	la	189	AA VV (Auctores Varii)	Monumenta Vetera Ad Donatistarum Historiam Pertinentia [Libertas. J]
tmp176.tmp176.opp-lat1	la	773	AA VV (Auctores Varii)	Gesta Collationis Carthagini Habitae Honorii Caesaris Jussu inter Catholicos et Donatistas
tmp177.tmp177.opp-lat1	la	67	AA VV (Auctores Varii)	Leges In Donatistas
tmp178.tmp178.opp-lat1	la	22	AA VV (Auctores Varii)	Veterum Fragmenta De Donastistis
tmp185.tmp185.opp-lat1	la	94	Faustinus Et Marcellinus	Adversus Damasum Libellus Precum Ad Imperatores
tmp191.tmp191.opp-lat1	la	6	SS Damasus I	Appendix
tmp196.tmp196.opp-lat1	la	205	Theodosius	Theodosius Magnus et Pacatus. Panegyricus Pacati Theodosio Magno dictum
tmp197.tmp197.opp-lat1	la	72	Theodosius	Selecta Thedosii De Religione Decreta
tmp198.tmp198.opp-lat1	la	8		EPISTOLA CONCILII CONSTANTINOPOLITANI OECUMENICI AD THEODOSIUM IMPERATOREM
tmp2.tmp2.opp-lat1	la	60	Anonymus	Chronicon. Liber Generationis ab Adami Usque ad Ordinem
tmp200.tmp200.opp-lat1	la	9		PROLEGOMENA
tmp201.tmp201.opp-lat1	la	28	Vigilius Episcopus	Epistolae Duae
tmp202.tmp202.opp-lat1	la	146	Monumenta Vetera Ad Arianorum Doctrinam Pertinentia	Epistolae Et Decreta
tmp203.tmp203.opp-lat1	la	169	Monumenta Vetera Ad Arianorum Doctrinam	Sermonum Arianorum Fragmenta
tmp204.tmp204.opp-lat1	la	33	Monumenta Vetera Ad Arianorum Doctrinam	Sermonum Antiquorum Reliquiae
tmp205.tmp205.opp-lat1	la	11	Monumenta Vetera Ad Arianorum Doctrinam	Contra Arianos Fragmentum
tmp206.tmp206.opp-lat1	la	36	Monumenta Vetera Ad Arianorum Doctrinam	Sermones Dominicales
tmp207.tmp207.opp-lat1	la	6	Monumenta Vetera Ad Arianorum Doctrinam	Expositio Fidei
tmp208.tmp208.opp-lat1	la	78	Monumenta Vetera Ad Arianorum Doctrinam	Breviarium Fidei Adversos Arianos Haereticos
tmp210.tmp210.opp-lat1	la	34	Furius Dionysius Filocalus	Kalendarium Anno CCCLIV Conscriptum
tmp211.tmp211.opp-lat1	la	28	Polemeus Silvius	Kalendarium Anno CCCCIIL Conscriptum
tmp212.tmp212.opp-lat1	la	24		Natales Aliquot Sanctorum ex Fastis Consularibus excerpti
tmp217.tmp217.opp-lat1	la	113	Pacianus	Epistolae Tres Ad Sympronianum Novantianum
tmp218.tmp218.opp-lat1	la	32	Pacianus	Paraenesis, sive Exhortatorius Libellus, ad Poenitentiam
tmp219.tmp219.opp-lat1	la	19	Pacianus	Sermo de Baptismo
tmp220.tmp220.opp-lat1	la	33	Julius Hilarianus	Chronologia Sive Libellus De Mundi Duratione
tmp221.tmp221.opp-lat1	la	36	Julius Hilarianus	Expositum De Die Paschae Et Mensis
tmp222.tmp222.opp-lat1	la	76	SS Siricius	Epistola I Ad Himerium Episcopum
tmp223.tmp223.opp-lat1	la	3	SS Siricius	Epistola II Valentiniani Imperatoris Ad Pipianum
tmp224.tmp224.opp-lat1	la	3		EPISTOLA III. MAXIMI IMPERATORIS AD SIRICIUM PAPAM
tmp225.tmp225.opp-lat1	la	31	SS Siricius	Epistola IV Ad Anysium Thessalonicensem
tmp226.tmp226.opp-lat1	la	44	SS Siricius	Epistola V Ad Episcopos Africae
tmp227.tmp227.opp-lat1	la	20	SS Siricius	Epistola VI Ad Diversos Episcopos
tmp228.tmp228.opp-lat1	la	21	SS Siricius	Epistola VII Ad Diversos Episcopos Missa Adversus Jovinianum Haereticum
tmp229.tmp229.opp-lat1	la	21		EPISTOLX VIII. SEU RESCRIPTUM AMBROSII, ALIORUMQUE EPISCOPORUM AD SIRICIUM PAPAM DE CAUSA SUPRADICTA
tmp230.tmp230.opp-lat1	la	22	SS Siricius	Epistola VIIII Ad Anysium Thessalonicensem Aliosque Illyrici Episcopos
tmp231.tmp231.opp-lat1	la	63	SS Siricius	Epistola X Seu Canones Synodi Romanorum Ad Gallos Episcopos
tmp232.tmp232.opp-lat1	la	36		Addenda. Epistola Synodica
tmp233.tmp233.opp-lat1	la	53		Decretorum Damaso I Papae Ascriptorum Censura
tmp234.tmp234.opp-lat1	la	5		Duo Carmina a quibusdam insuper Damaso Papae ascripta
tmp235.tmp235.opp-lat1	la	4		Monitum in sequentem kalendarium
tmp236.tmp236.opp-lat1	la	58		Kalendarium Antiquissimum Ecclesiae Carthaginensis
tmp26.tmp26.opp-lat1	la	105		Carthaginiensis Synodus
tmp27.tmp27.opp-lat1	la	5		Carthaginense concilium / CONCILIUM VIII, HABITUM CIRCA ANNUM CCLVII.
tmp3.tmp3.opp-lat1	la	9	AA VV	Epistolae Confessorum Romanorum et Carthaginensium
tmp324.tmp324.opp-lat1	la	23	Anonymus	Exhortatio Ad Monachos [Eius Opera Prodierunt Sub Nomine Athanasii]
tmp325.tmp325.opp-lat1	la	47	Anonymus	Exhortatio Ad Sponsam Christi [Eius Opera Prodierunt Sub Nomine Athanasii]
tmp327.tmp327.opp-lat1	la	159	Ambrosius	Sermones Tres
tmp329.tmp329.opp-lat1	la	13		Elogia Symmachiana
tmp332.tmp332.opp-lat1	la	7		Synopsis Panegyrici
tmp336.tmp336.opp-lat1	la	50	Publius Victor	Descriptio Urbis Romae
tmp337.tmp337.opp-lat1	la	166	Vettius Aquilinus	Opera attributa. Liber In Genesin
tmp338.tmp338.opp-lat1	la	27	Vettius Aquilinus	De Laudibus Domini
tmp339.tmp339.opp-lat1	la	15	Vettius Aquilinus	Triumphus Christi Heroicus
tmp340.tmp340.opp-lat1	la	7		EPISTOLA NUNCUPATORIA
tmp341.tmp341.opp-lat1	la	6	Optatianus Porphyrius	Testimonia
tmp342.tmp342.opp-lat1	la	9	Optatianus Porphyrius	Epistola Porphyrii Ad Constantinum
tmp343.tmp343.opp-lat1	la	9	Optatianus Porphyrius	Epistola Constantini Ad Porphyrium
tmp344.tmp344.opp-lat1	la	155	Optatianus Porphyrius	Panegyricus Constantino Augusto
tmp345.tmp345.opp-lat1	la	9	Coelius Sedulius	Epigramma
tmp346.tmp346.opp-lat1	la	35	Coelius Sedulius	Decretum De Libris Recipiendis Et Non Recipiendis
tmp347.tmp347.opp-lat1	la	11	Severus Rhetor	Carmen Bucolicum De Virtute Signi Crocis Domini
tmp348.tmp348.opp-lat1	la	54	Valeria Faltonia Proba	Centones Virgiliani Ad Testimonium Veteris Et Novi Testamenti
tmp349.tmp349.opp-lat1	la	480	Ausonius Decius	Opera quae exstant praefatunculae
tmp35.tmp35.opp-lat1	la	11	Anonymus	DE ANONYMO AUCTORE TRACTATUS ADVERSUS NOVATIANUM
tmp350.tmp350.opp-lat1	la	65	Phoebaudus Aginnensis Episcopus	Liber Contra Arianos
tmp351.tmp351.opp-lat1	la	69	Phoebaudus Aginnensis Episcopus	De Fide Orthodoxa
tmp352.tmp352.opp-lat1	la	8	Phoebaudus Aginnensis Episcopus	Libellus De Fidei
tmp353.tmp353.opp-lat1	la	47	SS Anastasius I	Epistolae Et Decreta
tmp354.tmp354.opp-lat1	la	14	SS Anastasius I	Epistolae Duae Anastasio Perperam Attributae
tmp355.tmp355.opp-lat1	la	17	Cromatius Episcopus Aquileiensis	Tractatus Singularis Seu Sermo De Octo Beatitudinibus
tmp356.tmp356.opp-lat1	la	157	Cromatius Episcopus Aquileiensis	In Evangelium Sancti Matthaei
tmp357.tmp357.opp-lat1	la	4	Cromatius Episcopus Aquileiensis	Dicta
tmp358.tmp358.opp-lat1	la	26	Cromatius Episcopus Aquileiensis	Scripta [Falso Attributa]
tmp359.tmp359.opp-lat1	la	50	Sanctus Victricus	Liber de Laude Sanctorum
tmp360.tmp360.opp-lat1	la	629	SS Innocentius I	Epistolae Et Decreta
tmp361.tmp361.opp-lat1	la	40	SS Innocentius I	Appendix. Notitia. Epistolarum non exstantium, quae ad Innocentium attinent.
tmp362.tmp362.opp-lat1	la	17	SS Innocentius I	Decreta Ex Epistolis Excerpta
tmp363.tmp363.opp-lat1	la	31	SS Innocentius I	Epistolae Sancto Innocentio Attributae
tmp364.tmp364.opp-lat1	la	190	SS Zosimus	Epistolae Et Decreta
tmp365.tmp365.opp-lat1	la	3	SS Zosimus	Decreta Ex Epistolis Excerpta
tmp366.tmp366.opp-lat1	la	6	SS Zosimus	Epistola Sancti Zosimo Papae Attributa
tmp367.tmp367.opp-lat1	la	17	Paulinus Mediolanensis	Libellus Adversus Coelestium
tmp368.tmp368.opp-lat1	la	67	Paulinus Mediolanensis	De Benedictionibus Patriarcharum
tmp369.tmp369.opp-lat1	la	48	Severus Majoricensis	Epistola de Judaeis
tmp370.tmp370.opp-lat1	la	144	SS Bonifacius I	Epistolae Et Decreta
tmp371.tmp371.opp-lat1	la	9	SS Bonifacius I	Decreta Ex Epistolis Excerpta
tmp372.tmp372.opp-lat1	la	5	SS Bonifacius I	Epistolae Sancto Bonifacio Attributae
tmp373.tmp373.opp-lat1	la	741	Gaudentius Brixiae Episcopus	Tractatus Vel Sermones Qui Exstant
tmp374.tmp374.opp-lat1	la	8	Gaudentius Brixiae Episcopus	Beati Filastrii Episcopi Carmen Saphicum Pentametrum
tmp375.tmp375.opp-lat1	la	15	Aurelius Episcopus Carthaginensis	Epistola Ad Omnes Episcopos
tmp376.tmp376.opp-lat1	la	5	Aurelius Episcopus Carthaginensis	Synodica Aurelii Carthaginensis Episcopi
tmp377.tmp377.opp-lat1	la	4	Aurelius Episcopus Carthaginensis	Epistola Ad Damasum Papam
tmp378.tmp378.opp-lat1	la	76	Bachiarius Monachus	Professio Fidei
tmp379.tmp379.opp-lat1	la	106	Bachiarius Monachus	Liber De Reparatione Lapsi
tmp380.tmp380.opp-lat1	la	351	Zacchaeus Christianus	Consultationum Zacchaei Christiani Et Apollonii Philosophi Libri Tres
tmp381.tmp381.opp-lat1	la	59	Evagrius Monachus	Alteercaio inter Theophilum Christianum et Simonem Judaeum Euagrio Autore
tmp382.tmp382.opp-lat1	la	24	Evagrius Monachus	Sententiae
tmp383.tmp383.opp-lat1	la	1055	Rufinus Aquileiensis	Vita
tmp384.tmp384.opp-lat1	la	149	Rufinus Aquileiensis	De Benedictionibus Patriarcharum Libri Duo
tmp385.tmp385.opp-lat1	la	229	Rufinus Aquileiensis	Commentarius In Symbolum Apostolorum
tmp386.tmp386.opp-lat1	la	267	Rufinus Aquileiensis	Historia Monachorum Seu Liber De Vitis Patrum
tmp387.tmp387.opp-lat1	la	318	Rufinus Aquileiensis	In Suam Et Eusebii Caesariensis Latinam Ab Eo Factam Historiam / Historia Ecclesiastica
tmp388.tmp388.opp-lat1	la	323	Rufinus Aquileiensis	Apologiae In Sanctum Hieronimum Libri Duo
tmp389.tmp389.opp-lat1	la	18	Rufinus Aquileiensis	Apologia Quam Pro Se Misit Ad Anastasium Romanae Urbis Episcopum
tmp39.tmp39.opp-lat1	la	13		Appendix. Passio S. Cypriani
tmp390.tmp390.opp-lat1	la	23	Rufinus Aquileiensis	Epistola Anastasiii Romae Urbis Episcopi Ad Joannem Episcopum Jerosolymorum
tmp392.tmp392.opp-lat1	la	1499	Rufinus Aquileiensis	Commentarius In LXXV Psalmos [Attributus]
tmp394.tmp394.opp-lat1	la	325	Rufinus Aquileiensis	Commentarium In Oseam
tmp395.tmp395.opp-lat1	la	108	Rufinus Aquileiensis	Commentarium In Joel Prophetam
tmp396.tmp396.opp-lat1	la	215	Rufinus Aquileiensis	Commentarius In Amos Prophetam
tmp397.tmp397.opp-lat1	la	72	Rufinus Aquileiensis	Vita Sanctae Eugeniae Virginis Ac Martyris [Incertus]
tmp398.tmp398.opp-lat1	la	7	Rufinus Aquileiensis	Libellus De Fide Seu Duodecim Anathematismi [Incertus]
tmp399.tmp399.opp-lat1	la	143	Rufinus Aquileiensis	Provinciae Palestinae Liber De Fide [Incertus]
tmp407.tmp407.opp-lat1	la	54	Hieronymus	Vita Sancti Pauli Eremitae
tmp409.tmp409.opp-lat1	la	31	Hieronymus	Vita Malchi monachi
tmp411.tmp411.opp-lat1	la	56	Hieronymus	Regulae S. Pachomii Translatio Latina
tmp412.tmp412.opp-lat1	la	14	Hieronymus	Instituta S. Pachomii
tmp413.tmp413.opp-lat1	la	10	Hieronymus	Praecepta et judicia S. Pachomii
tmp414.tmp414.opp-lat1	la	9	Hieronymus	Praecepta ac leges S. Pachomii
tmp415.tmp415.opp-lat1	la	5	Hieronymus	Monita S. Pachomii
tmp416.tmp416.opp-lat1	la	51	Hieronymus	PP. Pachomii et Theodori Epistolae et verba mystica
tmp417.tmp417.opp-lat1	la	212	Hieronymus	Interpretatio libri Didymi de Spiritu sancto ad Paulinianum
tmp418.tmp418.opp-lat1	la	7		((ADMONITIO))
tmp419.tmp419.opp-lat1	la	112	Hieronymus	Dialogus contra Luciferianos
tmp420.tmp420.opp-lat1	la	97	Hieronymus	Liber de perpetua virginitate B. Mariae
tmp421.tmp421.opp-lat1	la	524	Hieronymus	Adversus Jovinianum libri duo
tmp422.tmp422.opp-lat1	la	56	Hieronymus	Liber contra Vigiliantium
tmp423.tmp423.opp-lat1	la	159	Hieronymus	Liber contra Joan. Hierosolymitanum
tmp424.tmp424.opp-lat1	la	350	Hieronymus	Apologia adversus libros Rufini
tmp425.tmp425.opp-lat1	la	6		((ADMONITIO))
tmp426.tmp426.opp-lat1	la	375	Hieronymus	Dialogus adversus Pelagianos
tmp427.tmp427.opp-lat1	la	31	Hieronymus	THEODORI MOPSUESTENI EPISCOPI FRAGMENTA
tmp428.tmp428.opp-lat1	la	603	Hieronymus	Liber de viris illustribus
tmp429.tmp429.opp-lat1	la	13	Hieronymus	De vitis apostolorum
tmp430.tmp430.opp-lat1	la	5	Hieronymus	Epistola ad Desiderium de duodecim doctoribus
tmp431.tmp431.opp-lat1	la	10		HIERONYMUS DESIDERIO
tmp432.tmp432.opp-lat1	la	449		Liber de nominibus Hebraicis
tmp433.tmp433.opp-lat1	la	271		Liber de situ et nominibus locorum Hebraicorum
tmp434.tmp434.opp-lat1	la	20		Excerpta ex Hieronymi libris de aliquot Palaestinae locis cum tabula geographica
tmp435.tmp435.opp-lat1	la	350		Liber Hebraicarum Quaestionum in Genesim
tmp436.tmp436.opp-lat1	la	457		Commentarius in Ecclesiasten
tmp437.tmp437.opp-lat1	la	84		Interpretatio homiliarum duarum Origenis in Canticum, ad Damasum papam
tmp438.tmp438.opp-lat1	la	269		Graeca fragmenta libri nominum Hebraicorum Hieronymianae interpretationi comparata
tmp439.tmp439.opp-lat1	la	15	D. Joannis Marianaeus / Martianaeus, Johannes, 1647-1717?	De Origeniano lexico nominum Hebraicorum Jaonnis Martianaei praefatio
tmp440.tmp440.opp-lat1	la	276		Origenianum Lexicum nominum Hebraicorum cum interpretatione Hieronymiana comparatum
tmp441.tmp441.opp-lat1	la	108		Origeniani Lexici Aliud Exemplar
tmp442.tmp442.opp-lat1	la	15		De decem Dei nominibus capitulum
tmp443.tmp443.opp-lat1	la	44		Capituli Graeci De decem Dei nominibus. Aliud et melius exemplar
tmp444.tmp444.opp-lat1	la	41		Libri nominum Hebraicorum pars quaedam ex operibus Philonis Judaei collecta
tmp445.tmp445.opp-lat1	la	29		Libri nominum Hebraicorum pars quaedam ex operibus Flavii Josephi collecta
tmp446.tmp446.opp-lat1	la	6		((ADMONITIO))
tmp447.tmp447.opp-lat1	la	33		Liber nominum Locorum ex Actis
tmp448.tmp448.opp-lat1	la	7		Hebraici alphabeti interpretatio
tmp449.tmp449.opp-lat1	la	7	Pseudo-Hieronymus / Auctor incertus (Hieronymus Stridonensis?)	De Deo et nominibus ejus
tmp450.tmp450.opp-lat1	la	4		((ADMONITIO))
tmp451.tmp451.opp-lat1	la	29	Incertus, Augustinus? Hieronymus?	De benedictionibus Jacob patriarchae
tmp452.tmp452.opp-lat1	la	14	Incertus, Augustinus? Hieronymus?	De benedictionibus Jacob patriarchae. Aliud exemplar.
tmp453.tmp453.opp-lat1	la	4		((ADMONITIO))
tmp454.tmp454.opp-lat1	la	15	Pseudo-Hieronymus / Auctor incertus (Hieronymus Stridonensis?)	Decem tentationes populi Israel in deserto
tmp455.tmp455.opp-lat1	la	4		ITEM - SUCCINCTA COMMEMORATIO DECEM TENTATIONUM
tmp456.tmp456.opp-lat1	la	24	Pseudo-Hieronymus / Auctor incertus (Hieronymus Stridonensis?)	Commentarius in canticum Debborae
tmp457.tmp457.opp-lat1	la	6		((ADMONITIO))
tmp458.tmp458.opp-lat1	la	260	Pseudo-Hieronymus / Auctor incertus (Hieronymus Stridonensis?)	Quaestiones Hebraicae in libros Regum et Paralipomenon
tmp459.tmp459.opp-lat1	la	39	Pseudo-Hieronymus / Auctor incertus (Hieronymus Stridonensis?)	Excerpta ex commentario in Jobum, qui manuscriptus Amstelodami exstabat, et putatur esse Hieronymi
tmp464.tmp464.opp-lat1	la	1764	Hieronymus	Commentariorum In Ezechielem Prophetam Libri Quatuordecim
tmp465.tmp465.opp-lat1	la	359	Hieronymus	Commentariorum In Danielem Prophetam Liber Unus
tmp466.tmp466.opp-lat1	la	444	Hieronymus	Homiliae XIV In Jeremiam
tmp467.tmp467.opp-lat1	la	392	Hieronymus	Homiliae XIV In Ezechielem
tmp468.tmp468.opp-lat1	la	26	Hieronymus	In Lamentationes Jeremiae
tmp469.tmp469.opp-lat1	la	510	Hieronymus	Commentariorum In Osee Prophetam Libri Tres
tmp470.tmp470.opp-lat1	la	162	Hieronymus	Commentariorum In Joelem Prophetam Liber Unus
tmp471.tmp471.opp-lat1	la	424	Hieronymus	Commentariorum In Amos Prophetam Libri Tres
tmp472.tmp472.opp-lat1	la	80	Hieronymus	Commentariorum In Abdiam Prophetam Liber Unus
tmp473.tmp473.opp-lat1	la	137	Hieronymus	Commentariorum In Jonam Prophetam Liber Unus
tmp474.tmp474.opp-lat1	la	303	Hieronymus	Commentariorum In Micheam Prophetam Libri Duo
tmp475.tmp475.opp-lat1	la	163	Hieronymus	Commentariorum In Naum Prophetam Liber Unus
tmp476.tmp476.opp-lat1	la	252	Hieronymus	Commentariorum In Abacuc Prophetam Libri Duo
tmp477.tmp477.opp-lat1	la	200	Hieronymus	Commentariorum In Sophoniam Prophetam Liber Unus
tmp478.tmp478.opp-lat1	la	108	Hieronymus	Commentariorum In Aggeum Prophetam Liber Unus
tmp479.tmp479.opp-lat1	la	497	Hieronymus	Commentariorum In Zachariam Prophetam Libri Duo
tmp480.tmp480.opp-lat1	la	139	Hieronymus	Commentariorum In Malachiam Prophetam Liber Unus
tmp481.tmp481.opp-lat1	la	783	Hieronymus	Commentariorum In Evangelium Matthaei Libri Quattuor
tmp482.tmp482.opp-lat1	la	316	Hieronymus	Translatio Homiliarum XXXIX Origenis In Evangelium Lucae
tmp483.tmp483.opp-lat1	la	500	Hieronymus	Commentariorum In Epistolam Beati Pauli Ad Galatas Libri Tres
tmp484.tmp484.opp-lat1	la	440	Hieronymus	Commentariorum In Epistolam Beati Pauli Ad Ephesios Libri Tres
tmp485.tmp485.opp-lat1	la	173	Hieronymus	Commentariorum In Epistolam Beati Pauli Ad Titum Liber Unus
tmp486.tmp486.opp-lat1	la	70	Hieronymus	Commentariorum In Epistolam Beati Pauli Ad Philemonem Liber Unus
tmp487.tmp487.opp-lat1	la	612	Hieronymus	Commentarii In Librum Job
tmp488.tmp488.opp-lat1	la	1678	Hieronymus	Breviarium In Psalmos
tmp489.tmp489.opp-lat1	la	85	Hieronymus	Liber De Expositione Psalmorum
tmp492.tmp492.opp-lat1	la	30	Auctores Varii	C. L. Ptolemaei Inerrantium stellarum significationes (a Graeco translatae)
tmp495.tmp495.opp-lat1	la	24	Hieronymus	Divina Bibliotheca. Praefatio Sancti Hieronimi In Pemtateuchum
tmp496.tmp496.opp-lat1	la	288	Hieronymus	Divina Bibliotheca 01. Liber Bresith Qui Dicitur Genesis
tmp497.tmp497.opp-lat1	la	221	Hieronymus	Divina Bibliotheca 02. Liber Elle Smoth Qui Dicitur Exodus
tmp498.tmp498.opp-lat1	la	141	Hieronymus	Divina Bibliotheca 03. Liber Vajecra Qui Dicitur Leviticus
tmp499.tmp499.opp-lat1	la	219	Hieronymus	Divina Bibliotheca 04. Liber Vajedabber Qui Dicitur Numeri
tmp500.tmp500.opp-lat1	la	206	Hieronymus	Divina Bibliotheca 05. Liber Elle Addabarim Qui Dicitur Deuteronomium
tmp501.tmp501.opp-lat1	la	142	Hieronymus	Divina Bibliotheca 06. Liber Josue Ben Nun
tmp502.tmp502.opp-lat1	la	131	Hieronymus	Divina Bibliotheca 07. Liber Sophtim Qui Dicitur Judicum
tmp503.tmp503.opp-lat1	la	20	Hieronymus	Divina Bibliotheca 08. Liber Ruth
tmp504.tmp504.opp-lat1	la	437	Hieronymus	Divina Bibliotheca 09. Libri Duo Samuelis Vel Liber I Malachiam
tmp505.tmp505.opp-lat1	la	394	Hieronymus	Divina Bibliotheca 10. Libro Duo Malachim
tmp506.tmp506.opp-lat1	la	273	Hieronymus	Divina Bibliotheca 11. Liber Isaiae Prophetae
tmp507.tmp507.opp-lat1	la	294	Hieronymus	Divina Bibliotheca 12. Liber Jeremiae Prophetae
tmp508.tmp508.opp-lat1	la	32	Hieronymus	Divina Bibliotheca 13. Liber Cinoth Seu Lamentationes Jeremiae Prophetae
tmp509.tmp509.opp-lat1	la	277	Hieronymus	Divina Bibliotheca 14. Liber Ezechielis Prophetae
tmp510.tmp510.opp-lat1	la	225	Hieronymus	Divina Bibliotheca 15. Libri XII Prophetarum
tmp511.tmp511.opp-lat1	la	170	Hieronymus	Divina Bibliotheca 16. Liber Job
tmp512.tmp512.opp-lat1	la	669	Hieronymus	Divina Bibliotheca 17. Liber Pslamorum
tmp513.tmp513.opp-lat1	la	129	Hieronymus	Divina Bibliotheca 18. Liber Masloth Qui Dicitur Liber Proverbiorum
tmp514.tmp514.opp-lat1	la	44	Hieronymus	Divina Bibliotheca 19. Liber Coeleth Qui Dicitur Liber Ecclesiastes
tmp515.tmp515.opp-lat1	la	21	Hieronymus	Divina Bibliotheca 20. Liber Sor Assirim Qui Dicitur Canticum Canticorum
tmp516.tmp516.opp-lat1	la	120	Hieronymus	Divina Bibliotheca 21. Liber Danielis Prophetae
tmp517.tmp517.opp-lat1	la	340	Hieronymus	Divina Bibliotheca 22. Liber Dabre Jamin Qui Dicitur Paralipomenion
tmp518.tmp518.opp-lat1	la	138	Hieronymus	Divina Bibliotheca 23. Liber Ezrae
tmp519.tmp519.opp-lat1	la	72	Hieronymus	Divina Bibliotheca 24. Liber Ester
tmp521.tmp521.opp-lat1	la	61	Hieronymus	Divina Bibliotheca 25 Liber Tobiae
tmp522.tmp522.opp-lat1	la	84	Hieronymus	Divina Bibliotheca 26 Liber Judith
tmp523.tmp523.opp-lat1	la	265	Hieronymus	Divina Bibliotheca 27 Liber Job
tmp524.tmp524.opp-lat1	la	1239	Hieronymus	Divina Bibliotheca 28 Liber Psalmorum Iuxta Septuaginta Emendatus
tmp528.tmp528.opp-lat1	la	109	Hieronymus	Divina Bibliotheca 29 Liber Sapientiae
tmp529.tmp529.opp-lat1	la	300	Hieronymus	Divina Bibliotheca 30 Liber Eclesiastici
tmp530.tmp530.opp-lat1	la	356	Hieronymus	Divina Bibliotheca 31 Libri Duo Machabeorum
tmp532.tmp532.opp-lat1	la	166	Hieronymus	Divina Bibliotheca 32 Evamgelium Secundum Matthaeum
tmp533.tmp533.opp-lat1	la	98	Hieronymus	Divina Bibliotheca 33 Evangelium Secundum Marcum
tmp534.tmp534.opp-lat1	la	172	Hieronymus	Divina Bibliotheca 34 Evangelium Secundum Lucam
tmp535.tmp535.opp-lat1	la	130	Hieronymus	Divina Bibliotheca 35 Evangelium Secundum Joannem
tmp536.tmp536.opp-lat1	la	153	Hieronymus	Divina Bibliotheca 36 Liber Actuum Apostolorum
tmp537.tmp537.opp-lat1	la	70	Hieronymus	Divina Bibliotheca 37 Epistola Beati Pauli Ad Romanos
tmp538.tmp538.opp-lat1	la	63	Hieronymus	Divina Bibliotheca 38 Epistola Beati Pauli Ad Corinthos Prima
tmp539.tmp539.opp-lat1	la	45	Hieronymus	Divina Bibliotheca 39 Epistola Beati Pauli Ad Corinthos Secunda
tmp540.tmp540.opp-lat1	la	24	Hieronymus	Divina Bibliotheca 40 Epistola Beati Pauli Ad Galatas
tmp541.tmp541.opp-lat1	la	25	Hieronymus	Divina Bibliotheca 41 Epistola Beati Pauli Ad Ephesios
tmp542.tmp542.opp-lat1	la	18	Hieronymus	Divina Bibliotheca 42 Epistola Beati Pauli Ad Philippenses
tmp543.tmp543.opp-lat1	la	16	Hieronymus	Divina Bibliotheca 43 Epistola Beati Pauli Ad Colossenses
tmp544.tmp544.opp-lat1	la	16	Hieronymus	Divina Bibliotheca 44 Epistola Beati Pauli Ad Thessalonicenses Prima
tmp545.tmp545.opp-lat1	la	10	Hieronymus	Divina Bibliotheca 45 Epistola Beati Pauli Ad Thessalonicenses Secunda
tmp546.tmp546.opp-lat1	la	19	Hieronymus	Divina Bibliotheca 46 Epistola Beati Pauli Ad Timotheum Prima
tmp547.tmp547.opp-lat1	la	14	Hieronymus	Divina Bibliotheca 47 Epistola Beati Pauli Ad Timotheum Secundam
tmp548.tmp548.opp-lat1	la	10	Hieronymus	Divina Bibliotheca 48 Epistola Beati Pauli Ad Titum
tmp549.tmp549.opp-lat1	la	6	Hieronymus	Divina Bibliotheca 49 Epistola Beati Pauli Ad Philemonem
tmp550.tmp550.opp-lat1	la	47	Hieronymus	Divina Bibliotheca 50 Epistola Beati Pauli Ad Hebraeos
tmp552.tmp552.opp-lat1	la	18	Hieronymus	Divina Bibliotheca 51 Epistola Beati Jacobi Catholica
tmp553.tmp553.opp-lat1	la	18	Hieronymus	Divina Bibliotheca 52 Beati Petri Epistola Prima
tmp554.tmp554.opp-lat1	la	13	Hieronymus	Divina Bibliotheca 53 Beati Petri Epistola Secunda
tmp555.tmp555.opp-lat1	la	22	Hieronymus	Divina Bibliotheca 54 Beati Joannis Epistola Prima
tmp556.tmp556.opp-lat1	la	5	Hieronymus	Divina Bibliotheca 55 Beati Joannis Epistola Secunda
tmp557.tmp557.opp-lat1	la	5	Hieronymus	Divina Bibliotheca 56 Beati Joannis Epistola Tertiam
tmp558.tmp558.opp-lat1	la	7	Hieronymus	Divina Bibliotheca 57 Beati Judae Epistola Catholica
tmp559.tmp559.opp-lat1	la	82	Hieronymus	Divina Bibliotheca 58 Beati Joannis Apocalypsis
tmp56.tmp56.opp-lat1	la	15	Synodus Mesopotamica Archelai	Documenta
tmp562.tmp562.opp-lat1	la	1370	Hieronymus	Divina Bibliotheca 99 Codicum Variantes Lectiones
tmp581.tmp581.opp-lat1	la	79	Flavius Lucius Dexter	Chronicum [Apologia Ad Lectorem]
tmp582.tmp582.opp-lat1	la	2143	Flavius Lucius Dexter	Chronicon Omnimodae Historiae
tmp583.tmp583.opp-lat1	la	63	Flavius Lucius Dexter	In Prophetiam Danielis De Quattuor Animalibus
tmp584.tmp584.opp-lat1	la	146	Flavius Lucius Dexter	Apologeticus Contra Recentes Impugnatorem
tmp585.tmp585.opp-lat1	la	16	Paulus Orosius	Ad Augustinum Consultatio
tmp586.tmp586.opp-lat1	la	34	Paulus Orosius	Libellus Emendationis Sive Satisfactionis
tmp587.tmp587.opp-lat1	la	8	Paulus Orosius	Epistola Episcoporum Africae De Leporii Libello
tmp701.tmp701.opp-lat1	la	7	Avitus Presbyter	Epistola Ad Palchonium De Reliquiis Sancti Stephani / AVITI AD PALCHONIUM EPISTOLA, DE RELIQUIIS SANCTI SΤΕΡΗΑΝI, ET DE LUCIANI EPISTOLA A SE E GRÆCO…
tmp703.tmp703.opp-lat1	la	40	Lucianus Presbyter Caphamargalae	Epistola Ad Omnem Ecclesiam / LUCIANI EPISTOLA AD OMNEM ECCLESIAM TOTIUSQUE ORBIS CHRISTIANOS, DE REVELATIONE CORPORIS STEPHANI MARTYRIS
tmp705.tmp705.opp-lat1	la	5	Anastasius Bibliothecarius	ANASTASII AD LANDULEUM EPISTOLA, DE SCRIPTURA TRANSLATIONIS STEPHANI MARTYRIS
tmp706.tmp706.opp-lat1	la	15		Scriptura De Translatione Sancti Stephani [Incertus] / SCRIPTURA DE ALIA DETECTIONE AC TRANSLATIONE SANCTI STEPHANI IN URBEM BYZANTIUM, QUAM…
tmp707.tmp707.opp-lat1	la	46	Severus Minoricensis	Epistola Ad Omnem Ecclesiam De Virtutibus Ad Judaeorum Conversionem /SEVERI EPISTOLA AD OMNEM ECCLESIAM, DE VIRTUTIBUS IN MINORICENSI INSULA FACTIS…
tmp709.tmp709.opp-lat1	la	92	Auctor Incertus	De Miraculis Sancti Stephani Protomartyris / DE MIRACULIS SANCTI STEPHANI PROTOMARTYRIS LIBRI DUO AD EVODIUΜ
tmp717.tmp717.opp-lat1	la	17	Orosius	Consultatio Sive Commonitorium Ad Sanctum Augustinum
tmp729.tmp729.opp-lat1	la	17	Augustinus	Commonitorium Quomodo Sit Agendum Cum Manichaeis Qui Convertuntur [Auctore Incerto]
tmp730.tmp730.opp-lat1	la	75	Augustinus	Contra Felicianum Arianum De Unitate Trinitatis [Auctore Vigilio Tapsense]
tmp731.tmp731.opp-lat1	la	9	Alcuinus	Quaestiones De Trinitate Et De Genesi
tmp732.tmp732.opp-lat1	la	86	Augustinus	De incarnatione verbi ad Januarium; ex Origenis opere Peri Archon
tmp733.tmp733.opp-lat1	la	36	Augustinus	De Trinitate Et Unitate Dei [Incertus]
tmp734.tmp734.opp-lat1	la	48	Augustinus	De Essentia Divinitatis [Incertus]
tmp735.tmp735.opp-lat1	la	31	Augustinus	De Unitate Sanctae Trinitatis Dialogus [Incertus]
tmp736.tmp736.opp-lat1	la	43	Augustinus	De Ecclesiasticis Dogmatibus [Incertus 'Gennadius Massiliensis']
tmp738.tmp738.opp-lat1	la	153	Augustinus	Ad Donatistas Post Collationem
tmp739.tmp739.opp-lat1	la	17	Augustinus	De Rusticiano Subdiacono A Donatistis Rebaptizato [Incertus]
tmp740.tmp740.opp-lat1	la	52	Auctor Incertus	Contra Fulgentium Donatistam
tmp741.tmp741.opp-lat1	la	362	Augustinus	Excerpta Et Scripta Vetera Ad Donatistarum Historiam Pertinentia
tmp745.tmp745.opp-lat1	la	8	Augustinus	Epistola Ad Valerium Comitem
tmp747.tmp747.opp-lat1	la	944	Augustinus	Contra Julianum
tmp749.tmp749.opp-lat1	la	26	Augustinus	Ad Valentinum Epistolae Duae Cum Subsequente Libro Transmissae
tmp750.tmp750.opp-lat1	la	138	Augustinus	De Gratia Et Libero Arbitrio Ad Valentinum
tmp752.tmp752.opp-lat1	la	17	Valentinus	Epistola Ad Sanctum Augustinum Post Librum De Gratia Et Libero Arbitrio
tmp753.tmp753.opp-lat1	la	131	Augustinus	De Correptione Et Gratia
tmp754.tmp754.opp-lat1	la	24	Prosperus Aquitanus	Epistola Inter Augustianas CCXXV
tmp755.tmp755.opp-lat1	la	24	Prosperus Aquitanus	Epistola Inter Augustianas CCXXVI
tmp756.tmp756.opp-lat1	la	129	Augustinus	De Praedestinatione Sanctorum. Admonitio Petita Ex Lovaniensium Editione
tmp757.tmp757.opp-lat1	la	172	Augustinus	De Dono Perseverantiae
tmp758.tmp758.opp-lat1	la	2243	Augustinus	Contra Secundam Juliani Responsionem
tmp76.tmp76.opp-lat1	la	1656	Constantinus Imperator	Decreta et Constitutiones
tmp760.tmp760.opp-lat1	la	290	Augustinus	Hypomnesticon Vulgo Libri Hypognosticon
tmp761.tmp761.opp-lat1	la	444	Augustinus	Sermones Inediti Admixtis Quibusdam Dubiis
tmp762.tmp762.opp-lat1	la	254	Augustinus	Sermones X [Ex Cod Cassinen]. Sanctissimo Domino Nostro Pio Papae VII
tmp763.tmp763.opp-lat1	la	49	Augustinus	Opusculum I Sive Liber De Oratione
tmp764.tmp764.opp-lat1	la	22	Augustinus	Opusculum II Sive Liber De Quatuor Virtutibus Charitatis
tmp765.tmp765.opp-lat1	la	10	Augustinus	Opusculum III Sive Homilia In Dominica II Adventus
tmp766.tmp766.opp-lat1	la	14	Augustinus	Opusculum IIII Sive Sermo In Circumcisione Domini
tmp768.tmp768.opp-lat1	la	28	Augustinus	Sermones Quatuor
tmp769.tmp769.opp-lat1	la	7	Augustinus	Soliloquiorum Adscriptorum Caput Postremum [Incertus]
tmp77.tmp77.opp-lat1	la	8	Constantinus Imperator	Ad Synodum in Palatio Habitam Oratio de Pace
tmp770.tmp770.opp-lat1	la	22	Augustinus	Sermones Quatuor Sancto Augustino Attributi [Incertus]
tmp772.tmp772.opp-lat1	la	198	Marius Mercator	Commonitorium De Coelestio Imperatori Oblatum
tmp773.tmp773.opp-lat1	la	268	Marius Mercator	Liber Subnotationum In Verba Juliani
tmp775.tmp775.opp-lat1	la	41	Marius Mercator	Nestorii Epistolae Tres
tmp776.tmp776.opp-lat1	la	120	Marius Mercator	Nestorii Tractatus Contra Haeresim Pelagii Seu Coelestii
tmp777.tmp777.opp-lat1	la	77	Marius Mercator	Symbolum Theodori Mopsuesteni Et Ejus Refutatio
tmp778.tmp778.opp-lat1	la	34	Marius Mercator	Epistola Anastasii Romanae Urbis Episcopi Ad Joannem Hierosolymorum Episcopum
tmp779.tmp779.opp-lat1	la	66	Marius Mercator	Fides Rufini
tmp78.tmp78.opp-lat1	la	365	Constantinus Imperator	Oratio ad Sanctorum Coetum
tmp780.tmp780.opp-lat1	la	457	Marius Mercator	Contra Haeresim Nestorianam Impii Nestorianii Sermones
tmp782.tmp782.opp-lat1	la	120	Marius Mercator	Collectio Prima Excerptorum ex Libro Nestorii. Marii Translationes
tmp783.tmp783.opp-lat1	la	28		Collectio Secunda
tmp784.tmp784.opp-lat1	la	12		Collectio Tertia
tmp785.tmp785.opp-lat1	la	7		Collectio Quarta
tmp787.tmp787.opp-lat1	la	88		Contra Haeresim Nestorianam Nestorii Blasphemiarum Capitula XII
tmp789.tmp789.opp-lat1	la	137		Cyrilli Apologeticus Pro XII Capitibus Adversus Orientales Episcopos
tmp79.tmp79.opp-lat1	la	378	Constantinus Imperator	Epistolae
tmp790.tmp790.opp-lat1	la	115		Cyrilli Apologeticus Adversus Theodoretum
tmp792.tmp792.opp-lat1	la	133		Cyrilli Scholia De Incarnatione Unigeniti
tmp794.tmp794.opp-lat1	la	35		Theodoretus Mopsuestenus
tmp795.tmp795.opp-lat1	la	55		Theodori Mopsuesteni Excerpta
tmp797.tmp797.opp-lat1	la	70		Theodoretus Cyrensis
tmp798.tmp798.opp-lat1	la	17		Eutherius Thyanensis
tmp799.tmp799.opp-lat1	la	6	Cassianus Ioannes	Epistolas Castoris Aptensis Episcopi Ad Cassianum Abbatem Massiliensem
tmp80.tmp80.opp-lat1	la	60	Constantinus Imperator	Appendix ad Opera Constantini. Variae lectiones, notae
tmp800.tmp800.opp-lat1	la	144	Pachomius	Regula a Hieronymo In Latinum Sermonem Conversa
tmp801.tmp801.opp-lat1	la	44	Cassianus Ioannes	Paucae Quaedam Sententiae Piam Interpretationem Desiderantes
tmp803.tmp803.opp-lat1	la	27	Vigilius Diachonus	Regula Monachorum [Quae Vulgo Dicitur Regula Orientalis]
tmp804.tmp804.opp-lat1	la	76	Fastidius Episcopus	De Vita Christiana Liber Unus
tmp805.tmp805.opp-lat1	la	18	Antoninus Honoratus Episcopus	Epistola Consolatoria Ad Arcadium
tmp807.tmp807.opp-lat1	la	166	Vincentius Lirinensis	Commonitorium Primum [ex Editione Baluziana]
tmp808.tmp808.opp-lat1	la	39	Vincentius Lirinensis	Commonitorium Secundum
tmp81.tmp81.opp-lat1	la	106	Nazarius	Panegyricus Constantino Augusto Dictus
tmp814.tmp814.opp-lat1	la	109	Hilarius Arelatensis Episcopus	Sermo De Vita Sancti Honorati Episcopi Arelatensis
tmp816.tmp816.opp-lat1	la	14	Hilarius Arelatensis Episcopus	Sermo De Miraculo Sancti Genesii Martyris Arelatensis
tmp817.tmp817.opp-lat1	la	48	Hilarius Arelatensis Episcopus	Versus In Natali Machabeorum Martyrium
tmp818.tmp818.opp-lat1	la	23	Hilarius Arelatensis Episcopus	Metrum In Genesim Ad Leonem Papam
tmp82.tmp82.opp-lat1	la	46	Sigonius	Panegyricus Maximiano et Constantino Dictus [Incertus]
tmp825.tmp825.opp-lat1	la	9	Prosperus Aquitanus	Admonitio in Prosperi Pro Augustino Responsiones Ad Capitula Gallorum
tmp826.tmp826.opp-lat1	la	87	Prosperus Aquitanus	Responsiones Ad Capitula Objectionum Gallorum Calumniantium
tmp827.tmp827.opp-lat1	la	44	Prosperus Aquitanus	Pro Augustino Responsiones Ad Capitula Objectionum Vincentianarum
tmp828.tmp828.opp-lat1	la	73	Prosperus Aquitanus	Pro Augustino Responsiones Ad Excerpta Genuensium
tmp829.tmp829.opp-lat1	la	29	Prosperus Aquitanus	(De Gratia Dei Et Libero Voluntatis Arbitrio/) Liber in Quo Proferuntur Auctoritates Episcoporum, etc. / S. PROSPERI AQUITANI LIBER CUI TITULUS…
tmp83.tmp83.opp-lat1	la	76	Eumenius	Panegyrico Constantino Augusto
tmp831.tmp831.opp-lat1	la	255	Prosperus Aquitanus	Pro Defensione Augustini Contra Cassiani Presbyteri Librum / Liber Contra Collatorem / S. PROSPERI AQUITANI DE GRATIA DEI ET LIBERO ARBITRIO a LIBER…
tmp834.tmp834.opp-lat1	la	289	Prosperus Aquitanus	Sententiarum Ex Operibus Augustini Delibatarum Liber Unus
tmp835.tmp835.opp-lat1	la	150	Prosperus Aquitanus	Epigrammatum Ex Sententiis Sancti Augustini Liber Unus
tmp836.tmp836.opp-lat1	la	256	Prosperus Aquitanus	Chronicum Integrum In Dua Partes Distributum
tmp837.tmp837.opp-lat1	la	10	Prosperus Aquitanus	Chronicum Integrum In Dua Partes Distributum [Appendicula]
tmp84.tmp84.opp-lat1	la	6		SYNOPSIS ORATIONIS PRO RESTAURANDIS SCHOLIS AUGUSTODUNI
tmp846.tmp846.opp-lat1	la	41	Concilium Arausicanum I	Concilium Arausicanum I
tmp848.tmp848.opp-lat1	la	31	Prosperus Aquitanus	Chronicum Alterum Sive Pseudochronicum [Incertus]
tmp85.tmp85.opp-lat1	la	52	Eumenius	Gratiarum Actio Constantino Augusto Flaviensium Nomine
tmp852.tmp852.opp-lat1	la	1966	Petrus Chrysologus	Sermones
tmp853.tmp853.opp-lat1	la	60	Petrus Chrysologus	Sermones VII A Sancto Patre Quondam Abjudicati
tmp854.tmp854.opp-lat1	la	11	Sirmondus Jacobus	Historia Praedestinatiana Quibus Initiis Exorta / EPISTOLA AD FRANCISCUM CARDINALEM BARBERINUM. DE HAC S. VALERIANI EDITIONE
tmp855.tmp855.opp-lat1	la	245	Valerianus Cemeliensis Episcopus	Homiliae XX
tmp856.tmp856.opp-lat1	la	10	Valerianus Cemeliensis Episcopus	Epistola Ad Monachos
tmp857.tmp857.opp-lat1	la	22	Nicetas Aquileiensis Episcopus	De Ratione Fidei
tmp858.tmp858.opp-lat1	la	46	Nicetas Aquileiensis Episcopus	De Spiritu Sancto Potentia
tmp859.tmp859.opp-lat1	la	12	Nicetas Aquileiensis Episcopus	De Diversibus Appellationibus DN Jesu Christo Convenientibus
tmp86.tmp86.opp-lat1	la	80		Incerti Panegyricus Constantino Augusto
tmp860.tmp860.opp-lat1	la	32	Nicetas Aquileiensis Episcopus	Explanatio Symboli Habita Ad Competentes
tmp861.tmp861.opp-lat1	la	10	Nicetas Aquileiensis Episcopus	Fragmenta Sex
tmp862.tmp862.opp-lat1	la	10	Nicetas Aquileiensis Episcopus	Appendicula. Vetera Monumenta Duo Capituli
tmp869.tmp869.opp-lat1	la	322	Anonymus	Praedestinatus Sive Praedestinatorum Haeresis
tmp87.tmp87.opp-lat1	la	392	AA VV	Monumenta Vetera ad Donatistarum Historiam Pertinentia
tmp872.tmp872.opp-lat1	la	57	Patricius	Confessio
tmp873.tmp873.opp-lat1	la	22	Patricius	Epistola Ad Coroticum
tmp874.tmp874.opp-lat1	la	22	Patricius	Synodus
tmp875.tmp875.opp-lat1	la	10	Patricius	Canones Alli Sancti Patricio Ascripti
tmp876.tmp876.opp-lat1	la	15	Patricius	Synodus Episcoporum Patricii Auxilii Issernini
tmp877.tmp877.opp-lat1	la	9	Patricius	Canones Alii Sancti Patricio Ascripti
tmp878.tmp878.opp-lat1	la	8	Patricius	Proverbia Aliqua
tmp879.tmp879.opp-lat1	la	14	Patricius	Charta
tmp88.tmp88.opp-lat1	la	28	SS Silvester I	Fragmenta
tmp880.tmp880.opp-lat1	la	33	Patricius	De Tribus Habitaculis Liber
tmp881.tmp881.opp-lat1	la	15	Patricius	Hymnus Alphabeticus in Laudem S. Patricii tum Viventis Secundino Episcopo ascriptus
tmp882.tmp882.opp-lat1	la	54	Capreolus Carthaginensis	Epistolae
tmp884.tmp884.opp-lat1	la	37	Urbanus Presbyter	Epistola 'De Obitu Sancti Paulini' [Ex Surio]
tmp886.tmp886.opp-lat1	la	401	Eustathius	In HexameronSancti Basilii Latina Metaphrasis
tmp888.tmp888.opp-lat1	la	93	Salonius Viennensis Episcopus	In Parabolas Salomonis Expositio Mystica
tmp889.tmp889.opp-lat1	la	70	Salonius Viennensis Episcopus	In Ecclesiasten Expositio Mystica
tmp89.tmp89.opp-lat1	la	39	SS Silvester I	Varia Dubiae Auctoritatis Scripta
tmp891.tmp891.opp-lat1	la	1552	SS Leo I. Magnus	Sermones In Praecupuis Totius Anni Festivitatibus Ad Romanam Plebem Habiti
tmp892.tmp892.opp-lat1	la	228	SS Leo I. Magnus	Sermones [Attributi]
tmp894.tmp894.opp-lat1	la	2732	SS Leo I. Magnus	Epistolae
tmp895.tmp895.opp-lat1	la	85	SS Leo I. Magnus	De Epistolis Deperditis
tmp896.tmp896.opp-lat1	la	32	SS Leo I. Magnus	Appendix Secunda Ad Secundam Patrem Operum S. Leonis Magni / FRAGMENTA S. LEONI MAGNO ATTRIBUTA
tmp897.tmp897.opp-lat1	la	540	SS Leo I. Magnus	Liber Sacramentorum Romanae Ecclesiae
tmp899.tmp899.opp-lat1	la	8	SS Leo I. Magnus	Allocutio Archidiaconi Ad Episcopum Pro Reconciliatione Poenitentium
tmp90.tmp90.opp-lat1	la	70	SS Silvester I	Canon vel Constitutio 'Qualiter Ecclesiastici Gradus Custodiantur'
tmp901.tmp901.opp-lat1	la	93	SS Leo I. Magnus	Epistola Ad Sacram Virginem Demetriadem Seu De Humilitate Tractatus [Attributus]
tmp902.tmp902.opp-lat1	la	985	SS Leo I. Magnus	De Haeresis Et Historia Manichaeorum Libri Duo
tmp903.tmp903.opp-lat1	la	486	SS Leo I. Magnus	De Priscillianistarum haeresi et historia liber unicus
tmp904.tmp904.opp-lat1	la	162	SS Leo I. Magnus	De Pelagiana Haeresi Liber Unicus
tmp905.tmp905.opp-lat1	la	1136	SS Leo I. Magnus	De Eutychiana Haeresi Et Historia Libri Duo
tmp906.tmp906.opp-lat1	la	12	SS Leo I. Magnus	Epistolae, Canones / APPENDIX
tmp907.tmp907.opp-lat1	la	103	SS Leo I. Magnus	Sermones inediti
tmp909.tmp909.opp-lat1	la	1230	Maximus Taurinensis Episcopus	Homiliae In Quatuor Classes Distributae
tmp91.tmp91.opp-lat1	la	14	SS Marcus	Vita Operaque [Ex Labbaeo]
tmp910.tmp910.opp-lat1	la	879	Maximus Taurinensis Episcopus	Sermones In Tres Classes Distributi
tmp911.tmp911.opp-lat1	la	19	Maximus Taurinensis Episcopus	Sermones Alteri / ADDENDA
tmp912.tmp912.opp-lat1	la	129	Maximus Taurinensis Episcopus	Tractatus
tmp913.tmp913.opp-lat1	la	97	Maximus Taurinensis Episcopus	Expositiones De Capitulis Evangeliorum
tmp914.tmp914.opp-lat1	la	338	Maximus Taurinensis Episcopus	Sermones [Incertus]
tmp915.tmp915.opp-lat1	la	28	Maximus Taurinensis Episcopus	Homiliae [Incertus]
tmp916.tmp916.opp-lat1	la	181	Maximus Taurinensis Episcopus	Epistolae [Incertus]
tmp917.tmp917.opp-lat1	la	82	SS Hilarius	Epistolae
tmp918.tmp918.opp-lat1	la	8	SS Hilarius	Decreta
tmp92.tmp92.opp-lat1	la	19	SS Marcus	Scripta Dubiae Auctoritatis
tmp920.tmp920.opp-lat1	la	110	SS Simplicius	Epistolae
tmp922.tmp922.opp-lat1	la	17	Lupus Trecensis Episcopus	Epistolae
tmp924.tmp924.opp-lat1	la	8	Ruricius Lemovicensis Episcopus	Epitaphium [Ex Venantii Fortunati Libro IV]
tmp925.tmp925.opp-lat1	la	11	Victor Vitensis	Homilia De Sancto Cypriano Episcopo Et Martyre [Incertus]
tmp93.tmp93.opp-lat1	la	31	SS Iulius I	Monumenta Genuina
tmp930.tmp930.opp-lat1	la	17	Sidonius Apollinaris Episcopus	Coronis Sidoniana
tmp933.tmp933.opp-lat1	la	16	Perpetuus Turonensis Episcopus	Testamentum
tmp934.tmp934.opp-lat1	la	8	Perpetuus Turonensis Episcopus	Epitaphium
tmp936.tmp936.opp-lat1	la	48	Cerealis Castellinensis Episcopus	Contra Maximinum Arianum Libellus
tmp938.tmp938.opp-lat1	la	9	Eugenius Carthaginensis Episcopus	Excerptum Ex GregorioTuronensis
tmp939.tmp939.opp-lat1	la	26	Eugenius Carthaginensis Episcopus	Epistola Ad Cives Duos
tmp94.tmp94.opp-lat1	la	9		MONITUM IN EPISTOLAM AD ANTIOCHENOS (Ex Constantio)
tmp940.tmp940.opp-lat1	la	318	SS Felix III	Epistolae Et Decreta
tmp941.tmp941.opp-lat1	la	10	Gennadius Massiliensis	De Scriptoribus Ecclesiasticis. Testimonia
tmp942.tmp942.opp-lat1	la	281	Gennadius Massiliensis	Liber De Scriptoribus Ecclesiasticis
tmp943.tmp943.opp-lat1	la	490	SS Gelasius I	Epistolae Et Decreta
tmp944.tmp944.opp-lat1	la	17	SS Gelasius I	Fragmenta
tmp945.tmp945.opp-lat1	la	73	SS Gelasius I	Canones Gelasio Ascripti
tmp946.tmp946.opp-lat1	la	35	SS Gelasius I	Concilium Romanum I (AD 0494)
tmp947.tmp947.opp-lat1	la	31	SS Gelasius I	Concilium Romanum I Decreta
tmp948.tmp948.opp-lat1	la	35	SS Gelasius I	Concilium Romanum II (AD 0495)
tmp949.tmp949.opp-lat1	la	373	Avitus Viennensis Episcopus	Epistolae
tmp95.tmp95.opp-lat1	la	120	SS Iulius I	Epistola ad Antiochenos
tmp950.tmp950.opp-lat1	la	24	Avitus Viennensis Episcopus	Homilia De Rogationibus
tmp951.tmp951.opp-lat1	la	27	Avitus Viennensis Episcopus	Fragmenta Alia [Ex Gregorii Turonensis Libro II]
tmp952.tmp952.opp-lat1	la	21	Avitus Viennensis Episcopus	Sententia Ex Epistola Beati Pauli Ad Romanos
tmp953.tmp953.opp-lat1	la	24	Avitus Viennensis Episcopus	Sententia Ad Corinthios Primae
tmp954.tmp954.opp-lat1	la	10	Avitus Viennensis Episcopus	Sententia Ad Corinthios Secundae
tmp955.tmp955.opp-lat1	la	8	Avitus Viennensis Episcopus	Sententia Ad Galatas
tmp956.tmp956.opp-lat1	la	18	Avitus Viennensis Episcopus	Sententia Ad Ephesios
tmp957.tmp957.opp-lat1	la	14	Avitus Viennensis Episcopus	Sententia Ad Philippenses
tmp958.tmp958.opp-lat1	la	8	Avitus Viennensis Episcopus	Sententia Ad Colossenses
tmp959.tmp959.opp-lat1	la	12	Avitus Viennensis Episcopus	Sententia Ad Thessalonicenses Primae
tmp96.tmp96.opp-lat1	la	21	SS Iulius I	Epistola ad Presbyteros. Diaconos et Popolum Alexandriae
tmp960.tmp960.opp-lat1	la	16	Avitus Viennensis Episcopus	Sententia Ad Timotheum Primae
tmp961.tmp961.opp-lat1	la	8	Avitus Viennensis Episcopus	Sententia Ad Timotheum Secundae
tmp962.tmp962.opp-lat1	la	14	Avitus Viennensis Episcopus	Sententia Ad Hebraeos
tmp963.tmp963.opp-lat1	la	201	Avitus Viennensis Episcopus	Poematum De Mosaicae Historiae Gestis Libri Quinque
tmp964.tmp964.opp-lat1	la	19	Avitus Viennensis Episcopus	Epistolae Quatuor
tmp965.tmp965.opp-lat1	la	9	Avitus Viennensis Episcopus	De Divinitate Spiritus Sancti [Fragmenta]
tmp966.tmp966.opp-lat1	la	22	Avitus Viennensis Episcopus	Collatio Episcoporum Coram Rege Gundebaldo Adversos Arianos
tmp967.tmp967.opp-lat1	la	31	Avitus Viennensis Episcopus	Feria Tertia In Rogationibus
tmp969.tmp969.opp-lat1	la	30	Joannis Diaconus	Epistola Ad Senarium Virum Illustrem
tmp97.tmp97.opp-lat1	la	10	SS Iulius I	Epistola Valentis et Ursacii ad Julium Papam
tmp972.tmp972.opp-lat1	la	418	Julianus Pomerius	De Vita Contemplativa Libri Tres
tmp973.tmp973.opp-lat1	la	88	Anonymus	Libellus de Genealogiis Patriarcharum
tmp974.tmp974.opp-lat1	la	60	Anonymus	De Computo Paschali
tmp975.tmp975.opp-lat1	la	19	Gelasius I	Ordo Monasticus in veteri Scotiae monasterio de Kil-ros
tmp976.tmp976.opp-lat1	la	1341	Aurelius Prudentius	Carmina
tmp98.tmp98.opp-lat1	la	8	SS Iulius I	Monitum in Epistolam Marcellii Ancyrani ad Julium Papam
tmp982.tmp982.opp-lat1	la	988	Dracontius Blossius Aemilius	Carmen De Deo
tmp985.tmp985.opp-lat1	la	7	Merobaudes Scholasticus	Carmen De Christo
tmp986.tmp986.opp-lat1	la	18	Orientius Ausciensis Episcopus	Sanctus Orientius Prolegomenon
tmp987.tmp987.opp-lat1	la	10	Auspicius Tullensis Episcopus	Epistola Ad Arbogastem Comitem Trevirorum
tmp988.tmp988.opp-lat1	la	7	Paulinus Petricordiensis	Epistola Ad Perpetuum Episcopum
tmp99.tmp99.opp-lat1	la	21	SS Iulius I	Epistola Marcellii Ancyrani ad SS Julium I Papam
tmp990.tmp990.opp-lat1	la	20	Amoenus	Enchiridion Veteris Et Novi Testamenti
tmp991.tmp991.opp-lat1	la	6	Amoenus	Aegyptius Deum Martini Invocans. Tempestatis Periculum Effugit
tmp992.tmp992.opp-lat1	la	8	Amoenus	In Leontium Episcopum Redditum Burdegalensi Ecclesiae Acrostichis
tmp994.tmp994.opp-lat1	la	28	Drepanius Florus	Psalmi Et Hymni
tmp995.tmp995.opp-lat1	la	15	Auctor Incertus	Carmen de Laudibus Domini
tmp999.tmp999.opp-lat1	la	121	SS Symmachus	Epistolae Et Decreta
''';
