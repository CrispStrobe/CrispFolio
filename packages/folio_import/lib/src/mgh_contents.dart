import 'package:folio_core/folio_core.dart';

/// The works in those volumes of the *Monumenta Germaniae Historica* that hold several. The
/// edition abbreviates them, `Agnelli lib. pont. eccl. Rav.`, and the title of the volume does
/// not name them, so that nobody would find Agnellus of Ravenna.
///
/// Each has the place where it begins, and either its author and title or the id of another text
/// of the same work. Those with an id were compared word by word: a life of the same saint is
/// often another work. Where nobody knows the author, the same title is the same work. Left out are appendices, excerpts, and what `worksWithin` has.
final Map<String, List<WorkWithin>> mghContents = _read(_table);

Map<String, List<WorkWithin>> _read(String table) {
  final out = <String, List<WorkWithin>>{};
  var works = <WorkWithin>[], language = '';
  for (final line in table.trim().split('\n')) {
    final part = line.split('|');
    if (part.length == 2 && part[0].startsWith('bsb')) {
      works = out['openmgh.${part[0]}'] = [];
      language = part[1];
    } else if (part.length == 2) {
      works.add(WorkWithin(place: part[0], work: part[1], language: language));
    } else {
      final [place, author, title] = part;
      works.add(
        WorkWithin(
          place: place,
          author: author.isEmpty ? 'Anonymous' : author,
          title: title,
          language: language,
        ),
      );
    }
  }
  return out;
}

/// `volume|language`, and below it `place|author|title` or `place|id of the work`.
const _table = '''
bsb00000617|la
18|Alexander of Roes|Memoriale de praerogativa imperii Romani
68|Alexander of Roes|Noticia seculi
104|Alexander of Roes|Pavo
bsb00000620|la
23|Laurence of Amalfi|Passio S. Wenceslai regis
44|Laurence of Amalfi|Sermo in vigilia S. Benedicti
50|Laurence of Amalfi|Vita S. Zenobii episcopi
71|Laurence of Amalfi|Epistolae exegeticae
76|Laurence of Amalfi|De divisione
bsb00000625|la
19|Gunzo|Epistola ad Augienses
95|Anselm of Besate|Rhetorimachia
bsb00000630|la
135||Die Disputation zu Ceuta (1179)
167||Die Disputation zu Mallorca (1286)
bsb00000646|mul
91|Alexander of Roes|Memoriale de praerogativa imperii Romani
149|Alexander of Roes|Noticia seculi
172|Alexander of Roes|Pavo
bsb00000652|la
235|Lupold of Bebenburg|Tractatus de iuribus regni et imperii Romanorum
413|Lupold of Bebenburg|Libellus de zelo christianae religionis veterum principum Germanorum
509|Lupold of Bebenburg|Ritmaticum querulosum et lamentosum dictamen
bsb00000654|la
3|Dietrich of Nieheim|Historie de gestis Romanorum principum
145|Dietrich of Nieheim|Cronica
293|Dietrich of Nieheim|Gesta Karoli magni imperatoris
bsb00000682|la
123|Heinrich Taube von Selbach|Vitae episcoporum Eichstetensium
bsb00000702|la
89||Chronica universalis Turicensis
bsb00000705|la
62|Radbod of Utrecht|Vita altera S. Bonifatii
79||Vita tertia S. Bonifatii
90||Vita quarta S. Bonifatii auctore Moguntino
107||Vita quinta S. Bonifatii
111|Otloh of St. Emmeram|Vita S. Bonifatii
bsb00000708|la
155||De origine gentis Swevorum
bsb00000709|la
1|Wipo|Gesta Chuonradi II. imperatoris
bsb00000714|la
109||Vita Mathildis reginae antiquior
145||Vita Mathildis reginae posterior
bsb00000720|la
135|Lantbert of Deutz|Vita S. Heriberti
202|Lantbert of Deutz|Miracula S. Heriberti
267|Lantbert of Deutz|Carmina
bsb00000722|la
1||Carmen de bello Saxonico
24||Conquestio Heinrici IV. imperatoris ad Heinricum filium
bsb00000723|la
27||Chronica de gestis principum
119||Chronica Ludovici imperatoris quarti
151||Chronica de ducibus Bavariae
bsb00000730|la
14||Gesta Federici I. imperatoris in Lombardia
74||Gesta Federici I. imperatoris in expeditione sacra
bsb00000737|la
130|John Porta of Annoniaco|Itinerarium cardinalis
bsb00000740|la
144|migne-fathers.jonas-vita-columbani
309|Jonas of Bobbio|Vita S. Vedastis
326|Jonas of Bobbio|Vita S. Iohannis abbatis Reomaensis
bsb00000741|la
1|Lampert of Hersfeld|Annales
343|Lampert of Hersfeld|Libellus de institutione Herveldensis ecclesiae
bsb00000744|la
3||Annales S. Petri Erphesfurtenses antiqui
25||S. Petri Erphesfurtensis auctarium et continuatio Chronici Ekkehardi
48||Annales S. Petri Erphesfurtenses breves et maiores
68||Chronici Ekkehardi continuatio brevis
72||Annales Erphordenses fratrum Praedicatorum
150||Cronica S. Petri Erfordensis moderna
443||Chronici Saxonici continuatio Erfordensis
486||Cronica minor Minoritae Erphordensis
724||Liber cronicorum sive annalis Erfordensis
784||Cronicae Erfordenses Engelhusianae
bsb00000749|la
333||Passio S. Sigismundi regis
350||Vita S. Chlodovaldi
432||Vita S. Arnulfi
453||Vita S. Geretrudis
464.2||Virtutes S. Geretrudis
482||Vita S. Balthildis
511||Vita Dagoberti III. regis Francorum
bsb00000750|la
2||Vita S. Lucii confessoris Curiensis
11||Passio S. Quirini Tegernseensis
55||Conversio et passio S. Afrae
68||Passio S. Floriani
87||Vita S. Servatii vel potius Aravatii episcopi Tungrensis
94||Vita S. Bibiani vel Viviani episcopi Santonensis
102||Vita S. Memorii presbyteri et martyris
108||Vita S. Aniani episcopi Aurelianensis
120||Vita S. Lupi episcopi Trecensis
131||Vita patrum Iurensium Romani, Lupicini, Eugendi
168||Vita S. Severini abbatis Acaunensis
174||Vita abbatum Acaunensium
186||Vita S. Eptadii presbyteri Cervidunensis
197||Vita S. Apollinaris episcopi Valentinensis
215||Vita S. Genovefae virginis Parisiensis
354|Balther of Säckingen|Vita S. Fridolini
372||Vita S. Melanii episcopi Redonici
377||Vita S. Iuniani confessoris Commodoliacensis
383||Vita S. Aviti confessoris Aurelianensis
389||Vita S. Carileffi abbatis Anisolensis
396||Vita S. Leonardi confessoris Nobiliacensis
406|Jonas of Bobbio|Vita S. Vedastis
428||Vita S. Fidoli abbatis Trecensis
505|Jonas of Bobbio|Vita S. Iohannis abbatis Reomaensis
521||Vita S. Nicetii episcopi Lugdunensis
526|Ado of Vienne|Vita S. Theudarii abbatis Viennensis
533||Vita S. Tigris virginis Mauriennensis
537|Gislemar|Vita S. Droctovei abbatis Parisiensis
545||Vita S. Dalmatii episcopi Ruteni
553||Vita et virtutes S. Eparchii reclusi Ecolismensis
567||Miracula S. Martini abbatis Vertavensis
613||Vita S. Betharii episcopi Carnoteni
652||Vita S. Gaugerici episcopi Camaracensis
bsb00000751|la
160||Vita S. Walarici abbatis Leuconaensis
179||Vita S. Lupi episcopi Senonici
191||Vita S. Austrigisili episcopi Biturigi
215||Vitae SS. Amati, Romarici, Adelphii
251|Wetti of Reichenau|Vita S. Galli
339||Vita S. Rusticulae sive Marciae abbatissae Arelatensis
357||Passio S. Thrudperti martyris Brisgoviensis
371||Vita S. Sulpicii episcopi Biturigi
411||Vita S. Goaris confessoris Rhenani
434||Vita S. Fursei abbatis Latiniacensis
534||Vita S. Bavonis confessoris Gandavensis
563||Vita S. Desiderii Cadurcae urbis episcopi
606||Vita S. Sigiramni abbatis Longoretensis
628||Vita S. Geremari abbatis Flaviacensis
bsb00000752|la
13||Vita S. Wandregiseli abbatis Fontanellensis
33||Vita S. Germani abbatis Grandivallensis
49||Vita S. Sadalbergae abbatissae Laudunensis
72|migne-carolingian.adso-vita-frodoberti
104||Vita S. Remacli
116||Vita S. Vincentiani confessoris
135||Vita S. Menelei abbatis Menatensis
160||Vita S. Nivardi episcopi Remensis
184|Hildegar of Meaux|Vita S. Faronis episcopi Meldensis
209||Passio S. Ragneberti martyris
225||Passio S. Praeiecti episcopi et martyris Arverni
282||Passiones S. Leudegarii episcopi et martyris Augustodunensis
365||Inventio S. Memmii episcopi Catalaunensis
377||Visio Baronti monachi Longoretensis
428||Vita S. Amandi episcopi
553||Vita S. Audoini episcopi Rotomagensis
583||Vita S. Filiberti abbatis Gemeticensis et Heriensis
608||Vita S. Lantberti abbatis Fontanellensis et episcopi Lugdunensis
618||Vita S. Ansberti episcopi Rotomagensis
646||Vita S. Condedi anachoretae Belcinnacensis
653||Vita S. Eremberti episcopi Tolosani
661||Vita S. Vulframni episcopi Senonici
682||Vita S. Ermenlandi abbatis Antrensis
722||Passio S. Kiliani martyris Wirziburgensis
753.2||Vitae SS. Audomari, Bertini, Winnoci
bsb00000753|la
8||Vita S. Erhardi episcopi Bavarici
37||Vita S. Odiliae abbatissae Hohenburgensis
55||Passio SS. Desiderii episcopi et Reginfridi diaconi martyrum Alsegaudiensium
66||Vita S. Anstrudis abbatissae Laudunensis
85||Vita S. Aldegundis abbatissae Malbodiensis
119||Vita S. Boniti episcopi Arverni
157||Vita S. Hrodberti episcopi Salisburgensis
193|Stephen of Ripon|Vita S. Wilfridi I. episcopi Eboracensis
273||Vita S. Trudonis confessoris Hasbaniensis
353||Vitae S. Landiberti episcopi Traiectensis
438||Vita S. Landelini abbatis Lobbiensis et Crispiniensis
453||Vitae SS. Ursmari et Erminonis episcoporum et abbatum Lobbiensium
482||Vita S. Hugberti episcopi Traiectensis
560|Arbeo of Freising|Vita S. Corbiniani
bsb00000754|la
7||Vita et miracula S. Leutfredi
24||Vita S. Pardulfi
46||Vita S. Eucherii
155||Vita S. Gangulfi
177||Vita S. Bertuini
185||Vita S. Gamalberti
247|Constantius of Lyon|Vita S. Germani episcopi Autissiodorensis
295||Vita S. Lupi episcopi Trecensis
311||Vita S. Sollemnis
329||Vita abbatum Acaunensium
432||Vita S. Lonoghylii
444||Vita S. Richarii
456||Libellus de ecclesiis Claromontanis
528||Origo Francorum
761|Gregory of Tours|Passio sanctorum martyrum septem dormientium
bsb00000762|la
1||Annales Marbacenses
104||Annales Alsatici breviores
bsb00000763|la
1||Annales Mettenses priores
99||Annales Mettenses posteriores
bsb00000765|la
26|Arbeo of Freising|Vita S. Haimhrammi
188|Arbeo of Freising|Vita S. Corbiniani
bsb00000772|la
1|migne-carolingian.regino-chronicon
154|Adalbert of Magdeburg|Continuatio Reginonis
bsb00000773|de
1||Sächsische Weltchronik
385|Eberhard of Gandersheim|Reimchronik von Gandersheim
430||Braunschweigische Reimchronik
586||Chronik des Stiftes S. Simon und Judas zu Goslar
609||Holsteinische Reimchronik
bsb00000774|de
1|Jans Enikel|Weltchronik
598|Jans Enikel|Fürstenbuch
687||Landbuch von Österreich und Steier
bsb00000776|de
46||Trierer Silvester
115||Annolied
bsb00000789|la
1|Corippus|Iohannis
111|Corippus|In laudem Iustini Augusti minoris
bsb00000794|la
279|Aurelius Symmachus|Relationes
318|Aurelius Symmachus|Orationes
bsb00000826|la
3|Merobaudes|Carmina
231|Eugenius of Toledo|Carmina et epistulae
bsb00000827|la
11|Aldhelm|Carmina ecclesiastica
59|Aldhelm|De metris et enigmatibus ac pedum regulis
350|Aldhelm|Carmen de virginitate
bsb00000828|la
5|Guido of Arezzo|Epistola ad Heribertum archiepiscopum Mediolanensem
8||De ordinando pontifice auctor Gallicus
17|Peter Damian|Liber gratissimus
77|Peter Damian|Disceptatio synodalis
100|Humbert of Silva Candida|Adversus simoniacos libri tres
255||Pseudo-Udalrici epistola de continentia clericorum
263|Gebhard of Salzburg|Epistola ad Herimannum Mettensem episcopum
284|Wenrich of Trier|Epistola sub Theoderici episcopi Virdunensis nomine composita
303|Manegold of Lautenbach|Ad Gebehardum liber
434|Petrus Crassus|Defensio Heinrici IV. regis
454||Dicta cuiusdam de discordia papae et regis
462|Wido of Osnabrück|Liber de controversia inter Hildebrandum et Heinricum imperatorem
472||Liber canonum contra Heinricum quartum
519|Anselm of Lucca|Liber contra Wibertum
532|Wido of Ferrara|De scismate Hildebrandi
571|Bonizo of Sutri|Liber ad amicum
622|Clement III (antipope)|Decretum Wiberti vel Clementis papae
bsb00000829|la
7|Bernold of Constance|Libelli
170||Altercatio inter Urbanum et Clementem
184||Liber de unitate ecclesiae conservanda
286||Walrami et Herrandi epistolae de causa Heinrici regis
300|Deusdedit|Libellus contra invasores et symoniacos et reliquos scismaticos
369|Beno|Benonis aliorumque cardinalium scripta
425.2||Tractatus Garsiae Tholetani canonici de Albino et Rufino
437|Sigebert of Gembloux|Apologia contra eos qui calumniantur missas coniugatorum sacerdotum
451|Sigebert of Gembloux|Leodicensium epistola adversus Paschalem papam
466|Hugh of Fleury|Tractatus de regia potestate et sacerdotali dignitate
498||Tractatus de investitura episcoporum
508|Rangerius of Lucca|Liber de anulo et baculo
535|Gregory of Catino|Orthodoxa defensio imperialis
546|Bruno of Segni|Libellus de symoniacis
563|Bruno of Segni|Epistolae quatuor
568|Placidus of Nonantola|Liber de honore ecclesiae
640|Ivo of Chartres|Epistolae ad litem investiturarum spectantes
659||Disputatio vel defensio Paschalis papae
668|Hildebert of Lavardin|Epistolae de Paschali papa
680|Geoffrey of Vendôme|Libelli
bsb00000830|la
2||Epistola de vitanda missa uxoratorum sacerdotum
12||Epistola de sacramentis haereticorum
22|Hesso|Relatio de concilio Remensi
38|Honorius of Autun|Libelli
85|Arnulf of Lisieux|Invectiva in Girardum Engolismensem episcopum
110||Tractatus de scismaticis
136|Gerhoh of Reichersberg|Libelli selecti
526||Dialogus de pontificatu sanctae Romanae ecclesiae
547||Carmina ad schisma Alexandrinum pertinentia
555|Walter of Châtillon|Carmina
573||Cameracensium et Noviomensium clericorum epistolae
579||Defensio pro filiis presbyterorum
588||Tractatus pro clericorum conubio
597|Bernold of Constance|Libellus de vitanda excommunicatorum communione
603|Theobald of Étampes|Epistola ad Roscelinum
608||De paenitentia regum et de investitura regali collectanea
615||De simoniaca haeresi carmen
618||Satira in Mettenses
622||Monachi exulis S. Laurentii Leodiensis opusculum
642||Tractatus Eboracenses
691|Marbod of Rennes|Opuscula aliquot
697||Carmina in simoniam et Romanorum avaritiam
711|Hugo Metellus|Opuscula
720|Hunald|Carmen de anulo et baculo
bsb00000858|la
7||Historia Langobardorum codicis Gothani
198||Pauli continuationes
265|Agnellus of Ravenna|Liber pontificalis ecclesiae Ravennatis
393||Chronica patriarcharum Gradensium
398||Gesta episcoporum Neapolitanorum
467||Chronica S. Benedicti Casinensis
490||Catalogus regum Langobardorum et ducum Beneventanorum
498||Catalogus comitum Capuae
541||Liber de apparitione S. Michaelis in monte Gargano
546|migne-fathers.autpertus-vita-paldonis
555.2||Vita S. Barbati episcopi Beneventani
564||Fundatio monasterii S. Salvatoris Montis-Amiati
566||Vita S. Anselmi abbatis Nonantulani
573.2||Sanctorum translationes Beneventi factae
583||Miracula S. Antonini abbatis Surrentini
591||Historiae Langobardorum fabulosae
bsb00000944|la
502|Matthias of Neuenburg|Gesta Bertholdi episcopi Argentinensis
bsb00050770|la
505|Heimo of Bamberg|Computus
bsb00050862|la
371|Gregory of Tours|Liber de miraculis B. Andreae apostoli
397|Gregory of Tours|Passio sanctorum martyrum septem dormientium
404|Gregory of Tours|De cursu stellarum ratio
429||Passio S. Iuliani martyris
''';
