// Made by tool/generate_works.py. Do not change by hand.

const rows = r'''
diorisis.0532-001	grc	800	Achilles Tatius	Leucippe and Clitophon	Diorisis	103+799702
diorisis.0545-001	grc	2014	Aelian	De Natura Animalium	Diorisis	799912+2013847
diorisis.0545-003	grc	44	Aelian	Epistulae Rusticae	Diorisis	2813865+44051
diorisis.0545-002	grc	762	Aelian	Varia Historia	Diorisis	2858018+762434
diorisis.0058-001	grc	265	Aeneas Tacticus	Poliorcetica	Diorisis	3620561+265095
diorisis.0026-003	grc	365	Aeschines	Against Ctesiphon	Diorisis	3885764+365186
diorisis.0026-001	grc	267	Aeschines	Against Timarchus	Diorisis	4251058+266760
diorisis.0026-002	grc	242	Aeschines	The Speech on the Embassy	Diorisis	4517934+242170
diorisis.0085-005	grc	187	Aeschylus	Agamemnon	Diorisis	4760204+187273
diorisis.0085-007	grc	119	Aeschylus	Eumenides	Diorisis	4947577+119366
diorisis.0085-006	grc	124	Aeschylus	Libation Bearers	Diorisis	5067050+124133
diorisis.0085-002	grc	118	Aeschylus	Persians	Diorisis	5191282+118015
diorisis.0085-003	grc	136	Aeschylus	Prometheus Bound	Diorisis	5309404+136295
diorisis.0085-004	grc	118	Aeschylus	Seven Against Thebes	Diorisis	5445810+117746
diorisis.0085-001	grc	113	Aeschylus	Suppliant Maidens	Diorisis	5563664+113155
diorisis.0090-001	grc	34	Agathemerus	Geographiae Informatio	Diorisis	5676934+34286
diorisis.0027-004	grc	58	Andocides	Against Alcibiades	Diorisis	5711329+57971
diorisis.0027-002	grc	39	Andocides	On His Return	Diorisis	5769404+38812
diorisis.0027-001	grc	192	Andocides	On the Mysteries	Diorisis	5808323+191595
diorisis.0027-003	grc	52	Andocides	On the Peace	Diorisis	6000021+51713
diorisis.0028-002	grc	50	Antiphon	First Tetralogy	Diorisis	6051839+49733
diorisis.0028-006	grc	64	Antiphon	On the Choreutes	Diorisis	6101678+63953
diorisis.0028-005	grc	115	Antiphon	On the Murder of Herodes	Diorisis	6165745+114997
diorisis.0028-001	grc	34	Antiphon	Prosecution Of The Stepmother For Poisoning	Diorisis	6280875+33577
diorisis.0028-003	grc	41	Antiphon	Second Tetralogy	Diorisis	6314558+41378
diorisis.0028-004	grc	37	Antiphon	Third Tetralogy	Diorisis	6356041+36549
diorisis.0001-001	grc	876	Apollonius Rhodius	Argonautica	Diorisis	6392701+876220
diorisis.0551-005	grc	42	Appian	Gallic History	Diorisis	7269023+41866
diorisis.0551-008	grc	185	Appian	Hannibalic War	Diorisis	7310991+184567
diorisis.0551-012	grc	91	Appian	Illyrian Wars	Diorisis	7495659+90904
diorisis.0551-003	grc	24	Appian	Italy	Diorisis	7586656+23516
diorisis.0551-002	grc	17	Appian	Kings	Diorisis	7610265+16606
diorisis.0551-011	grc	82	Appian	Macedonian Affairs	Diorisis	7626977+81961
diorisis.0551-014	grc	467	Appian	Mithridatic Wars	Diorisis	7709042+467401
diorisis.0551-010	grc	9	Appian	Numidian Affairs	Diorisis	8176547+8918
diorisis.0551-009	grc	480	Appian	Punic Wars	Diorisis	8185563+480307
diorisis.0551-004	grc	69	Appian	Samnite History	Diorisis	8665973+68867
diorisis.0551-006	grc	20	Appian	Sicily and the Other Islands	Diorisis	8734956+20050
diorisis.0551-013	grc	262	Appian	Syrian Wars	Diorisis	8755105+262183
diorisis.0551-017	grc	2230	Appian	The Civil Wars	Diorisis	9017390+2230037
diorisis.0551-007	grc	303	Appian	Wars in Spain	Diorisis	11247528+302536
diorisis.0653-001	grc	156	Aratus	Phaenomena	Diorisis	11550162+156376
diorisis.0719-001	grc	173	Aretaeus	De causis et signis acutorum morborum	Diorisis	11706665+173368
diorisis.0719-002	grc	314	Aretaeus	De causis et signis diuturnorum morborum	Diorisis	11880163+314293
diorisis.0719-003	grc	295	Aretaeus	De curatione acutorum morborum	Diorisis	12194576+294931
diorisis.0719-004	grc	150	Aretaeus	De curatione diuturnorum morborum	Diorisis	12489630+150119
diorisis.0284-001	grc	40	Aristides, Aelius	Orationes 1 Dindorf 43 Keil	Diorisis	12639875+40208
diorisis.0284-010	grc	43	Aristides, Aelius	Orationes 10 Dindorf 30 Keil	Diorisis	12680210+42722
diorisis.0284-011	grc	27	Aristides, Aelius	Orationes 11 Dindorf 31 Keil	Diorisis	12723059+27402
diorisis.0284-012	grc	55	Aristides, Aelius	Orationes 12 Dindorf 32 Keil	Diorisis	12750588+54666
diorisis.0284-013	grc	549	Aristides, Aelius	Orationes 13 Dindorf 1 Keil	Diorisis	12805380+548995
diorisis.0284-014	grc	165	Aristides, Aelius	Orationes 14 Dindorf 26 Keil	Diorisis	13354502+165173
diorisis.0284-015	grc	38	Aristides, Aelius	Orationes 15 Dindorf 17 Keil	Diorisis	13519802+38367
diorisis.0284-016	grc	63	Aristides, Aelius	Orationes 16 Dindorf 27 Keil	Diorisis	13558296+63170
diorisis.0284-017	grc	25	Aristides, Aelius	Orationes 17 Dindorf 44 Keil	Diorisis	13621593+24536
diorisis.0284-018	grc	25	Aristides, Aelius	Orationes 18 Dindorf 39 Keil	Diorisis	13646256+25258
diorisis.0284-019	grc	22	Aristides, Aelius	Orationes 19 Dindorf 22 Keil	Diorisis	13671641+21988
diorisis.0284-002	grc	44	Aristides, Aelius	Orationes 2 Dindorf 37 Keil	Diorisis	13693755+44478
diorisis.0284-020	grc	17	Aristides, Aelius	Orationes 20 Dindorf 18 Keil	Diorisis	13738360+16970
diorisis.0284-021	grc	36	Aristides, Aelius	Orationes 21 Dindorf 20 Keil	Diorisis	13755457+35880
diorisis.0284-022	grc	24	Aristides, Aelius	Orationes 22 Dindorf 21 Keil	Diorisis	13791464+23746
diorisis.0284-023	grc	99	Aristides, Aelius	Orationes 23 Dindorf 47 Keil	Diorisis	13815337+98756
diorisis.0284-024	grc	112	Aristides, Aelius	Orationes 24 Dindorf 48 Keil	Diorisis	13914220+111701
diorisis.0284-025	grc	69	Aristides, Aelius	Orationes 25 Dindorf 49 Keil	Diorisis	14026048+68602
diorisis.0284-026	grc	152	Aristides, Aelius	Orationes 26 Dindorf 50 Keil	Diorisis	14094777+152471
diorisis.0284-027	grc	88	Aristides, Aelius	Orationes 27 Dindorf 51 Keil	Diorisis	14247375+87654
diorisis.0284-028	grc	5	Aristides, Aelius	Orationes 28 Dindorf 52 Keil	Diorisis	14335156+4622
diorisis.0284-029	grc	77	Aristides, Aelius	Orationes 29 Dindorf 5 Keil	Diorisis	14339904+77300
diorisis.0284-003	grc	63	Aristides, Aelius	Orationes 3 Dindorf 46 Keil	Diorisis	14417330+63021
diorisis.0284-030	grc	89	Aristides, Aelius	Orationes 30 Dindorf 6 Keil	Diorisis	14480477+88841
diorisis.0284-031	grc	48	Aristides, Aelius	Orationes 31 Dindorf 7 Keil	Diorisis	14569444+47647
diorisis.0284-032	grc	42	Aristides, Aelius	Orationes 32 Dindorf 8 Keil	Diorisis	14617217+41722
diorisis.0284-033	grc	112	Aristides, Aelius	Orationes 33 Dindorf 11 Keil	Diorisis	14659066+112451
diorisis.0284-034	grc	119	Aristides, Aelius	Orationes 34 Dindorf 12 Keil	Diorisis	14771644+118952
diorisis.0284-035	grc	53	Aristides, Aelius	Orationes 35 Dindorf 13 Keil	Diorisis	14890723+52526
diorisis.0284-036	grc	49	Aristides, Aelius	Orationes 36 Dindorf 14 Keil	Diorisis	14943376+48722
diorisis.0284-037	grc	64	Aristides, Aelius	Orationes 37 Dindorf 15 Keil	Diorisis	14992225+63531
diorisis.0284-038	grc	81	Aristides, Aelius	Orationes 38 Dindorf 9 Keil	Diorisis	15055882+80810
diorisis.0284-039	grc	82	Aristides, Aelius	Orationes 39 Dindorf 10 Keil	Diorisis	15136819+82473
diorisis.0284-004	grc	16	Aristides, Aelius	Orationes 4 Dindorf 41 Keil	Diorisis	15219418+16220
diorisis.0284-040	grc	43	Aristides, Aelius	Orationes 40 Dindorf 29 Keil	Diorisis	15235765+42811
diorisis.0284-041	grc	25	Aristides, Aelius	Orationes 41 Dindorf 19 Keil	Diorisis	15278703+25225
diorisis.0284-042	grc	127	Aristides, Aelius	Orationes 42 Dindorf 23 Keil	Diorisis	15304055+126749
diorisis.0284-043	grc	104	Aristides, Aelius	Orationes 43 Dindorf 25 Keil (sp.)	Diorisis	15430937+103824
diorisis.0284-044	grc	87	Aristides, Aelius	Orationes 44 Dindorf 24 Keil	Diorisis	15534888+87267
diorisis.0284-045	grc	555	Aristides, Aelius	Orationes 45 Dindorf 2 Keil	Diorisis	15622281+555234
diorisis.0284-046	grc	999	Aristides, Aelius	Orationes 46 Dindorf 3 Keil	Diorisis	16177641+999054
diorisis.0284-047	grc	83	Aristides, Aelius	Orationes 47 Dindorf 4 Keil	Diorisis	17176821+83498
diorisis.0284-048	grc	203	Aristides, Aelius	Orationes 48 Dindorf 36 Keil	Diorisis	17260446+202507
diorisis.0284-049	grc	222	Aristides, Aelius	Orationes 49 Dindorf 28 Keil	Diorisis	17463080+222439
diorisis.0284-005	grc	31	Aristides, Aelius	Orationes 5 Dindorf 40 Keil	Diorisis	17685645+30820
diorisis.0284-050	grc	80	Aristides, Aelius	Orationes 50 Dindorf 34 Keil	Diorisis	17716592+80339
diorisis.0284-051	grc	46	Aristides, Aelius	Orationes 51 Dindorf 33 Keil	Diorisis	17797058+46164
diorisis.0284-052	grc	69	Aristides, Aelius	Orationes 52 Dindorf 16 Keil	Diorisis	17843349+68934
diorisis.0284-053	grc	173	Aristides, Aelius	Orationes 53 Dindorf 53 Keil (sp.)	Diorisis	17912416+173026
diorisis.0284-054	grc	207	Aristides, Aelius	Orationes 54 Dindorf 54 Keil (sp.)	Diorisis	18085575+207025
diorisis.0284-055	grc	9	Aristides, Aelius	Orationes 55 Dindorf 53 Keil	Diorisis	18292727+9444
diorisis.0284-006	grc	25	Aristides, Aelius	Orationes 6 Dindorf 42 Keil	Diorisis	18302297+25499
diorisis.0284-007	grc	31	Aristides, Aelius	Orationes 7 Dindorf 38 Keil	Diorisis	18327922+31311
diorisis.0284-008	grc	52	Aristides, Aelius	Orationes 8 Dindorf 45 Keil	Diorisis	18359359+51653
diorisis.0284-009	grc	56	Aristides, Aelius	Orationes 9 Dindorf 35 Keil (sp.)	Diorisis	18411144+55922
diorisis.0019-001	grc	151	Aristophanes	Acharnians	Diorisis	18467170+150983
diorisis.0019-006	grc	224	Aristophanes	Birds	Diorisis	18618252+223912
diorisis.0019-003	grc	202	Aristophanes	Clouds	Diorisis	18842264+202216
diorisis.0019-010	grc	158	Aristophanes	Ecclesiazusae	Diorisis	19044587+158307
diorisis.0019-009	grc	196	Aristophanes	Frogs	Diorisis	19202993+196192
diorisis.0019-002	grc	187	Aristophanes	Knights	Diorisis	19399286+186962
diorisis.0019-007	grc	168	Aristophanes	Lysistrata	Diorisis	19586352+167930
diorisis.0019-005	grc	171	Aristophanes	Peace	Diorisis	19754381+170851
diorisis.0019-011	grc	165	Aristophanes	Plutus	Diorisis	19925332+164906
diorisis.0019-008	grc	152	Aristophanes	Thesmophoriazusae	Diorisis	20090349+151815
diorisis.0019-004	grc	210	Aristophanes	Wasps	Diorisis	20242263+209630
diorisis.0086-001	grc	793	Aristotle	Analytica priora et posteriora	Diorisis	20452014+793071
diorisis.0086-034	grc	176	Aristotle	Ars Poetica	Diorisis	21245187+176027
diorisis.0086-003	grc	298	Aristotle	Athenian Constitution	Diorisis	21421326+298443
diorisis.0086-006	grc	142	Aristotle	Categories	Diorisis	21719870+141529
diorisis.0086-016	grc	42	Aristotle	De Insomniis	Diorisis	21884337+42260
diorisis.0086-017	grc	86	Aristotle	De Interpretatione	Diorisis	21926706+86264
diorisis.0086-028	grc	122	Aristotle	De Mundo	Diorisis	22115633+122129
diorisis.0086-037	grc	103	Aristotle	De Respiratione	Diorisis	22237868+102872
diorisis.0086-041	grc	128	Aristotle	De Sensu et Sensibilibus	Diorisis	22340855+128033
diorisis.0086-008	grc	23	Aristotle	De divinatione per somnum	Diorisis	21861515+22719
diorisis.0086-018	grc	32	Aristotle	De juventute et senectute, De vita et morte	Diorisis	22013104+31747
diorisis.0086-020	grc	30	Aristotle	De longitudine et brevitate vitae	Diorisis	22044975+29708
diorisis.0086-024	grc	41	Aristotle	De memoria et reminiscentia	Diorisis	22074801+40733
diorisis.0086-042	grc	51	Aristotle	De somno et vigilia	Diorisis	22468998+50931
diorisis.0086-029	grc	116	Aristotle	Economics	Diorisis	22520029+116163
diorisis.0086-009	grc	428	Aristotle	Eudemian Ethics	Diorisis	22636298+427771
diorisis.0086-025	grc	1204	Aristotle	Metaphysics	Diorisis	23064171+1203945
diorisis.0086-010	grc	929	Aristotle	Nicomachean Ethics	Diorisis	24268225+929383
diorisis.0086-029-1	grc	90	Aristotle	Oeconomica II	Diorisis	25197712+89864
diorisis.0086-035	grc	1128	Aristotle	Politics	Diorisis	25287675+1127990
diorisis.0086-038	grc	738	Aristotle	Rhetoric	Diorisis	26415764+738448
diorisis.0086-045	grc	25	Aristotle	Virtues and Vices	Diorisis	27154320+24944
diorisis.0074-006	grc	23	Arrian	Acies Contra Alanos	Diorisis	27179371+23150
diorisis.0074-001	grc	1428	Arrian	Anabasis	Diorisis	27202617+1428034
diorisis.0074-003	grc	112	Arrian	Cynegeticus	Diorisis	28630750+112198
diorisis.0074-002	grc	248	Arrian	Indica	Diorisis	28743042+248062
diorisis.0074-004	grc	75	Arrian	Periplus Ponti Euxini	Diorisis	28991213+75245
diorisis.0074-005	grc	159	Arrian	Tactica	Diorisis	29066553+158815
diorisis.0556-001	grc	108	Asclepiodotus	Tactica	Diorisis	29225470+107587
diorisis.0008-001	grc	5345	Athenaeus	Deipnosophistae	Diorisis	29333163+5345341
diorisis.1216-001	grc	123	Barnabas	Barnabae Epistula	Diorisis	34678611+123208
diorisis.2040-002	grc	95	Basilius	De legendis gentilium libris	Diorisis	34801937+95098
diorisis.2040-004	grc	2602	Basilius	Epistulae	Diorisis	34897134+2602110
diorisis.0036-001	grc	16	Bion of Phlossa	Epitaphius Adonis	Diorisis	37499358+15673
diorisis.0036-002	grc	7	Bion of Phlossa	Epithalamium Achillis et Deidameiae	Diorisis	37515163+6594
diorisis.0533-003	grc	43	Callimachus	Epigrams	Diorisis	37521858+43012
diorisis.0533-004	grc	55	Callimachus	Epigrams, Fragmenta	Diorisis	37564982+54877
diorisis.0533-016	grc	18	Callimachus	Hymn to Apollo	Diorisis	37619966+18109
diorisis.0533-017	grc	42	Callimachus	Hymn to Artemis	Diorisis	37638183+41586
diorisis.0533-019	grc	21	Callimachus	Hymn to Athena	Diorisis	37679876+21076
diorisis.0533-018	grc	50	Callimachus	Hymn to Delos	Diorisis	37701058+49719
diorisis.0533-020	grc	22	Callimachus	Hymn to Demeter	Diorisis	37750885+22361
diorisis.0533-015	grc	16	Callimachus	Hymn to Zeus	Diorisis	37773351+16321
diorisis.4091-001	grc	77	Callistratus	Statuarum Descriptiones	Diorisis	37789789+77021
diorisis.0385-001	grc	3542	Cassius Dio	Historiae Romanae	Diorisis	37866920+3542043
diorisis.0554-001	grc	713	Chariton	Chaereas and Callirhoe	Diorisis	41409075+712690
diorisis.0363-007	grc	636	Claudius Ptolemy	Tetrabiblos	Diorisis	42121874+635771
diorisis.0555-008	grc	15	Clement of Alexandria	Exhortation to Endurance, or to the Newly Baptized	Diorisis	42757798+15389
diorisis.0555-001	grc	467	Clement of Alexandria	Protrepticus	Diorisis	42773302+466869
diorisis.0555-006	grc	181	Clement of Alexandria	Quis Dis Salvetur	Diorisis	43240291+180917
diorisis.0535-001	grc	43	Demades	On the Twelve Years	Diorisis	43421316+42607
diorisis.0613-001	grc	285	Demetrius	De Elocutione	Diorisis	43464027+285153
diorisis.0014-022	grc	108	Demosthenes	Against Androtion	Diorisis	43749290+108428
diorisis.0014-033	grc	49	Demosthenes	Against Apaturius	Diorisis	43857828+48759
diorisis.0014-027	grc	88	Demosthenes	Against Aphobus 1	Diorisis	43906697+87688
diorisis.0014-028	grc	32	Demosthenes	Against Aphobus 2	Diorisis	43994495+31540
diorisis.0014-029	grc	76	Demosthenes	Against Aphobus 3	Diorisis	44026145+76449
diorisis.0014-023	grc	300	Demosthenes	Against Aristocrates	Diorisis	44102707+300346
diorisis.0014-025	grc	132	Demosthenes	Against Aristogeiton 1	Diorisis	44403168+131874
diorisis.0014-026	grc	35	Demosthenes	Against Aristogeiton 2	Diorisis	44535157+34957
diorisis.0014-039	grc	54	Demosthenes	Against Boeotus 1	Diorisis	44570224+54089
diorisis.0014-040	grc	75	Demosthenes	Against Boeotus 2	Diorisis	44624423+75439
diorisis.0014-055	grc	42	Demosthenes	Against Callicles	Diorisis	44699972+42488
diorisis.0014-054	grc	64	Demosthenes	Against Conon	Diorisis	44742566+64027
diorisis.0014-056	grc	62	Demosthenes	Against Dionysodorus	Diorisis	44806706+62462
diorisis.0014-057	grc	89	Demosthenes	Against Eubulides	Diorisis	44869278+88890
diorisis.0014-047	grc	99	Demosthenes	Against Evergus And Mnesibulus	Diorisis	44958291+99161
diorisis.0014-035	grc	69	Demosthenes	Against Lacritus	Diorisis	45057561+68974
diorisis.0014-044	grc	78	Demosthenes	Against Leochares	Diorisis	45126645+78007
diorisis.0014-020	grc	220	Demosthenes	Against Leptines	Diorisis	45204761+219603
diorisis.0014-043	grc	107	Demosthenes	Against Macartatus	Diorisis	45424475+107029
diorisis.0014-038	grc	37	Demosthenes	Against Nausimachus and Xenopeithes	Diorisis	45531632+36727
diorisis.0014-048	grc	64	Demosthenes	Against Olympiodorus	Diorisis	45568472+63601
diorisis.0014-030	grc	47	Demosthenes	Against Onetor 1	Diorisis	45632182+46923
diorisis.0014-031	grc	20	Demosthenes	Against Onetor 2	Diorisis	45679214+19807
diorisis.0014-037	grc	74	Demosthenes	Against Pantaenetus	Diorisis	45699133+73616
diorisis.0014-042	grc	45	Demosthenes	Against Phaenippus	Diorisis	45772860+44831
diorisis.0014-034	grc	61	Demosthenes	Against Phormio	Diorisis	45817799+61437
diorisis.0014-041	grc	40	Demosthenes	Against Spudias	Diorisis	45879344+39653
diorisis.0014-058	grc	90	Demosthenes	Against Theocrines	Diorisis	45919108+89894
diorisis.0014-024	grc	282	Demosthenes	Against Timocrates	Diorisis	46009113+282492
diorisis.0014-032	grc	38	Demosthenes	Against Zenothemis	Diorisis	46291716+38430
diorisis.0014-011	grc	28	Demosthenes	Answer to Philip's Letter	Diorisis	46330264+28137
diorisis.0014-052	grc	41	Demosthenes	Apollodorus Against Callipus	Diorisis	46358522+41253
diorisis.0014-053	grc	39	Demosthenes	Apollodorus Against Nicostratus	Diorisis	46399899+39406
diorisis.0014-050	grc	88	Demosthenes	Apollodorus Against Polycles	Diorisis	46439426+88105
diorisis.0014-049	grc	80	Demosthenes	Apollodorus Against Timotheus	Diorisis	46527653+80017
diorisis.0014-001	grc	38	Demosthenes	First Olynthiac	Diorisis	46607778+38443
diorisis.0014-004	grc	67	Demosthenes	First Philippic	Diorisis	46646329+66829
diorisis.0014-036	grc	77	Demosthenes	For Phormio	Diorisis	46713262+77370
diorisis.0014-015	grc	45	Demosthenes	For the Liberty of the Rhodians	Diorisis	46790756+44948
diorisis.0014-016	grc	37	Demosthenes	For the Megalopolitans	Diorisis	46835819+36794
diorisis.0014-010	grc	90	Demosthenes	Fourth Philippic	Diorisis	46872722+89578
diorisis.0014-007	grc	47	Demosthenes	On Halonnesus	Diorisis	46962406+47392
diorisis.0014-051	grc	28	Demosthenes	On The Trierarchic Crown	Diorisis	48109352+28427
diorisis.0014-017	grc	38	Demosthenes	On the Accession of Alexander	Diorisis	47009920+37867
diorisis.0014-008	grc	85	Demosthenes	On the Chersonese	Diorisis	47047897+84518
diorisis.0014-018	grc	388	Demosthenes	On the Crown	Diorisis	47132520+388011
diorisis.0014-019	grc	459	Demosthenes	On the False Embassy	Diorisis	47520644+459464
diorisis.0014-014	grc	52	Demosthenes	On the Navy-Boards	Diorisis	47980219+51631
diorisis.0014-005	grc	31	Demosthenes	On the Peace	Diorisis	48031955+30753
diorisis.0014-013	grc	46	Demosthenes	On the Public Fund	Diorisis	48062819+46416
diorisis.0014-012	grc	30	Demosthenes	Philip's Letter	Diorisis	48137887+30374
diorisis.0014-002	grc	43	Demosthenes	Second Olynthiac	Diorisis	48168370+42667
diorisis.0014-006	grc	43	Demosthenes	Second Philippic	Diorisis	48211146+43060
diorisis.0014-061	grc	75	Demosthenes	The Erotic Essay	Diorisis	48254315+74959
diorisis.0014-060	grc	52	Demosthenes	The Funeral Speech 51-61	Diorisis	48329391+52478
diorisis.0014-003	grc	49	Demosthenes	Third Olynthiac	Diorisis	48381977+49165
diorisis.0014-009	grc	87	Demosthenes	Third Philippic	Diorisis	48431250+86593
diorisis.0014-021	grc	298	Demosthenes	╬║╬▒╧ä╬▒╠Ç ╬£╬╡╬╣╬┤╬╣╠ü╬┐╧à ╧Ç╬╡╧ü╬╣╠Ç ╧ä╬┐╧à═é ╬Ü╬┐╬╜╬┤╧à╠ü╬╗╬┐╧à	Diorisis	48518002+297682
diorisis.0014-046	grc	36	Demosthenes (Apollodorus )	Against Stephanus 2	Diorisis	48815811+35645
diorisis.0014-059	grc	175	Demosthenes (Apollodorus)	Against Neaera	Diorisis	48851577+175491
diorisis.0014-045	grc	111	Demosthenes (Apollodorus)	Against Stephanus 1	Diorisis	49027194+111354
diorisis.0029-005	grc	37	Dinarchus	Against Aristogiton	Diorisis	49138658+37068
diorisis.0029-004	grc	150	Dinarchus	Against Demosthenes	Diorisis	49175836+150357
diorisis.0029-006	grc	29	Dinarchus	Against Philocles	Diorisis	49326301+29062
diorisis.0612-001	grc	3381	Dio Chrysostom	Orations	Diorisis	49355467+3381427
diorisis.0060-001	grc	2295	Diodorus Siculus	Bibliotheca Historica, Books I-V	Diorisis	52737024+2294601
diorisis.0060-001-1	grc	3445	Diodorus Siculus	Bibliotheca Historica, Books XI-XVII	Diorisis	55031759+3444866
diorisis.0060-001-2	grc	1493	Diodorus Siculus	Bibliotheca Historica, Books XVIII-XX	Diorisis	58476760+1492697
diorisis.0004-001	grc	2012	Diogenes Laertius	Lives of Eminent Philosophers	Diorisis	59969585+2012344
diorisis.0081-008	grc	67	Dionysius of Halicarnassus	Ad Ammaeum	Diorisis	61982047+67132
diorisis.0081-001	grc	5550	Dionysius of Halicarnassus	Antiquitates Romanae, Books I-X	Diorisis	62049318+5549765
diorisis.0081-012	grc	397	Dionysius of Halicarnassus	De Compositione Verborum	Diorisis	67618853+396644
diorisis.0081-006	grc	432	Dionysius of Halicarnassus	De Demosthene	Diorisis	68015618+432124
diorisis.0081-009	grc	79	Dionysius of Halicarnassus	De Dinarcho	Diorisis	68447861+79020
diorisis.0081-005	grc	104	Dionysius of Halicarnassus	De Isaeo	Diorisis	68526997+104012
diorisis.0081-004	grc	126	Dionysius of Halicarnassus	De Isocrate	Diorisis	68631128+126221
diorisis.0081-003	grc	153	Dionysius of Halicarnassus	De Lysia	Diorisis	68757465+153346
diorisis.0081-010	grc	333	Dionysius of Halicarnassus	De Thucydide	Diorisis	68910931+332648
diorisis.0081-011	grc	51	Dionysius of Halicarnassus	De Thucydidis idiomatibus (epistula ad Ammaeum)	Diorisis	69243734+50538
diorisis.0081-002	grc	20	Dionysius of Halicarnassus	De antiquis oratoribus	Diorisis	67599213+19508
diorisis.0081-015	grc	86	Dionysius of Halicarnassus	Epistula ad Pompeium Geminum	Diorisis	69294408+86480
diorisis.0081-007	grc	5	Dionysius of Halicarnassus	Libri secundi de antiquis oratoribus reliquiae	Diorisis	69381042+5227
diorisis.0557-001	grc	1385	Epictetus	Discourses	Diorisis	69386370+1384643
diorisis.0557-002	grc	95	Epictetus	Enchiridion	Diorisis	70771115+94598
diorisis.0557-003	grc	78	Epictetus	Fragments	Diorisis	70865813+78000
diorisis.0537-012	grc	25	Epicurus	Epistula ad Menoeceum	Diorisis	70943924+24870
diorisis.1799-001	grc	1387	Euclides	Elements	Diorisis	70968892+1386831
diorisis.0006-017	grc	169	Euripides	Bacchae	Diorisis	72355821+169342
diorisis.0006-012	grc	167	Euripides	Electra	Diorisis	72525261+167278
diorisis.0006-007	grc	159	Euripides	Hecuba	Diorisis	72692636+158922
diorisis.0006-014	grc	215	Euripides	Helen	Diorisis	72851654+215463
diorisis.0006-009	grc	178	Euripides	Heracles	Diorisis	73067216+177719
diorisis.0006-010	grc	201	Euripides	Ion	Diorisis	73245029+200933
diorisis.0006-018	grc	195	Euripides	Iphigenia in Aulis	Diorisis	73446071+195085
diorisis.0006-013	grc	183	Euripides	Iphigenia in Tauris	Diorisis	73641266+182991
diorisis.0006-016	grc	217	Euripides	Orestes	Diorisis	73824355+216661
diorisis.0006-015	grc	216	Euripides	Phoenissae	Diorisis	74041117+216394
diorisis.0006-019	grc	122	Euripides	Rhesus	Diorisis	74257608+121514
diorisis.0006-008	grc	157	Euripides	Suppliants	Diorisis	74379223+157166
diorisis.0006-011	grc	161	Euripides	Trojan Women	Diorisis	74536492+160563
diorisis.2018-002	grc	1928	Eusebius of Caesarea	Historia Ecclesiastica	Diorisis	74697179+1928365
diorisis.0526-001	grc	5817	Flavius Josephus	Antiquitates Judaicae	Diorisis	76625663+5817448
diorisis.0526-003	grc	398	Flavius Josephus	Contra Apionem	Diorisis	82443223+397793
diorisis.0526-004	grc	2459	Flavius Josephus	De bello Judaico	Diorisis	82841130+2458973
diorisis.0526-002	grc	305	Flavius Josephus	Josephi vita	Diorisis	85300213+305251
diorisis.0057-010	grc	574	Galen	On the Natural Faculties	Diorisis	85605575+574156
diorisis.1389-001	grc	698	Harpocration	Lexicon in decem oratores Atticos	Diorisis	86179858+697945
diorisis.0016-001	grc	3495	Herodotus	Histories	Diorisis	86877903+3495032
diorisis.0020-003	grc	73	Hesiod	Shield of Heracles	Diorisis	90373041+72827
diorisis.0020-001	grc	147	Hesiod	Theogony	Diorisis	90445964+147147
diorisis.0020-002	grc	124	Hesiod	Works and Days	Diorisis	90593213+124410
diorisis.0627-012	grc	127	Hippocrates	Aphorisms	Diorisis	90717725+126949
diorisis.0627-002	grc	132	Hippocrates	De aere aquis et locis	Diorisis	90844789+132130
diorisis.0627-046	grc	24	Hippocrates	De alimento	Diorisis	90977023+23544
diorisis.0627-005	grc	100	Hippocrates	De diaeta in morbis acutis	Diorisis	91000686+100417
diorisis.0627-008	grc	40	Hippocrates	De officina medici	Diorisis	91101214+40071
diorisis.0627-011	grc	88	Hippocrates	Mochlicus or Instruments of Reduction	Diorisis	91141415+87698
diorisis.0627-006	grc	199	Hippocrates	Of the Epidemics	Diorisis	91229222+198618
diorisis.0627-001	grc	100	Hippocrates	On Ancient Medicine	Diorisis	91427952+100358
diorisis.0627-030	grc	29	Hippocrates	On Fistulae	Diorisis	91528414+29207
diorisis.0627-009	grc	195	Hippocrates	On Fractures	Diorisis	91557726+194960
diorisis.0627-029	grc	19	Hippocrates	On Hemorrhoids	Diorisis	91752793+18844
diorisis.0627-007	grc	79	Hippocrates	On Injuries of the Head	Diorisis	91771753+78978
diorisis.0627-004	grc	110	Hippocrates	On Regimen in Acute Diseases	Diorisis	91850852+109737
diorisis.0627-028	grc	60	Hippocrates	On Ulcers	Diorisis	92410232+60119
diorisis.0627-010	grc	367	Hippocrates	On the Articulations	Diorisis	91960702+367136
diorisis.0627-027	grc	82	Hippocrates	On the Sacred Disease	Diorisis	92327952+82178
diorisis.0627-051	grc	28	Hippocrates	Precepts	Diorisis	92470452+28449
diorisis.0627-003	grc	91	Hippocrates	The Book of Prognostics	Diorisis	92499017+90874
diorisis.0627-013	grc	7	Hippocrates	The Oath	Diorisis	92589992+6708
diorisis.0012-001	grc	2388	Homer	Iliad	Diorisis	92596792+2388019
diorisis.0012-002	grc	1854	Homer	Odyssey	Diorisis	94984905+1853908
diorisis.0013-001	grc	5	Hymns	Hymn 01 To Dionysus	Diorisis	96838919+5168
diorisis.0013-002	grc	74	Hymns	Hymn 02 To Demeter	Diorisis	96844192+73570
diorisis.0013-003	grc	82	Hymns	Hymn 03 To Apollo	Diorisis	96917866+81968
diorisis.0013-004	grc	89	Hymns	Hymn 04 To Hermes	Diorisis	96999938+89277
diorisis.0013-005	grc	45	Hymns	Hymn 05 To Aphrodite	Diorisis	97089322+45245
diorisis.0013-006	grc	5	Hymns	Hymn 06 To Aphrodite	Diorisis	97134674+4916
diorisis.0013-007	grc	11	Hymns	Hymn 07 To Dionysus	Diorisis	97139696+11322
diorisis.0013-008	grc	5	Hymns	Hymn 08 To Ares	Diorisis	97151120+4527
diorisis.0013-009	grc	3	Hymns	Hymn 09 To Artemis	Diorisis	97155752+3123
diorisis.0013-010	grc	3	Hymns	Hymn 10 To Aphrodite	Diorisis	97158982+2642
diorisis.0013-011	grc	2	Hymns	Hymn 11 To Athena	Diorisis	97161728+2485
diorisis.0013-012	grc	2	Hymns	Hymn 12 To Hera	Diorisis	97164315+2349
diorisis.0013-013	grc	2	Hymns	Hymn 13 To Demeter	Diorisis	97166769+2016
diorisis.0013-014	grc	3	Hymns	Hymn 14 to the Mother of the Gods	Diorisis	97168905+2677
diorisis.0013-015	grc	3	Hymns	Hymn 15 To Heracles the Lion-Hearted	Diorisis	97171705+3261
diorisis.0013-016	grc	3	Hymns	Hymn 16 To Asclepius	Diorisis	97175073+2512
diorisis.0013-017	grc	2	Hymns	Hymn 17 To the Dioscuri	Diorisis	97177695+2408
diorisis.0013-018	grc	4	Hymns	Hymn 18 To Hermes	Diorisis	97180207+3536
diorisis.0013-019	grc	10	Hymns	Hymn 19 to Pan	Diorisis	97183844+9559
diorisis.0013-020	grc	3	Hymns	Hymn 20 To Hephaestus	Diorisis	97193511+3030
diorisis.0013-021	grc	2	Hymns	Hymn 21 To Apollo	Diorisis	97196645+2464
diorisis.0013-022	grc	3	Hymns	Hymn 22 To Poseidon	Diorisis	97199215+2790
diorisis.0013-023	grc	2	Hymns	Hymn 23 to Zeus	Diorisis	97202107+2215
diorisis.0013-024	grc	2	Hymns	Hymn 24 To Hestia	Diorisis	97204426+2482
diorisis.0013-025	grc	3	Hymns	Hymn 25 To the Muses and Apollo	Diorisis	97207026+2793
diorisis.0013-026	grc	4	Hymns	Hymn 26 To Dionysus	Diorisis	97209925+3907
diorisis.0013-027	grc	5	Hymns	Hymn 27 To Artemis	Diorisis	97213937+5028
diorisis.0013-028	grc	5	Hymns	Hymn 28 To Athena	Diorisis	97219069+4537
diorisis.0013-029	grc	4	Hymns	Hymn 29 To Hestia	Diorisis	97223710+4061
diorisis.0013-030	grc	5	Hymns	Hymn 30 To Earth	Diorisis	97227874+4892
diorisis.0013-031	grc	5	Hymns	Hymn 31 To Helios	Diorisis	97232870+5017
diorisis.0013-032	grc	5	Hymns	Hymn 32 To Selene	Diorisis	97237991+4912
diorisis.0013-033	grc	5	Hymns	Hymn 33 To the Dioscuri	Diorisis	97243013+4685
diorisis.0030-003	grc	48	Hyperides	Against Athenogenes	Diorisis	97247808+47738
diorisis.0030-005	grc	44	Hyperides	Against Demosthenes	Diorisis	97295656+44158
diorisis.0030-002	grc	20	Hyperides	Against Philippides	Diorisis	97339924+20362
diorisis.0030-006	grc	42	Hyperides	Funeral Speech	Diorisis	97360391+42432
diorisis.0030-004	grc	52	Hyperides	In Defence of Euxenippus	Diorisis	97402938+52307
diorisis.0030-001	grc	30	Hyperides	In Defence of Lycophron	Diorisis	97455359+29699
diorisis.0017-012	grc	19	Isaeus	On Behalf of Euphiletus	Diorisis	97485169+19052
diorisis.0017-010	grc	38	Isaeus	On The Estate Of Aristarchus	Diorisis	97559297+37598
diorisis.0017-003	grc	81	Isaeus	On The Estate Of Pyrrhus	Diorisis	98041259+80671
diorisis.0017-007	grc	55	Isaeus	On The Estate of Apollodorus	Diorisis	97504337+54844
diorisis.0017-008	grc	62	Isaeus	On The Estate of Ciron	Diorisis	97641245+62026
diorisis.0017-001	grc	53	Isaeus	On The Estate of Cleonymus	Diorisis	97703385+52753
diorisis.0017-009	grc	44	Isaeus	On the Estate of Astyphilus	Diorisis	97597010+44125
diorisis.0017-005	grc	58	Isaeus	On the Estate of Dicaeogenes	Diorisis	97756254+58001
diorisis.0017-011	grc	68	Isaeus	On the Estate of Hagnias	Diorisis	97814367+67515
diorisis.0017-002	grc	52	Isaeus	On the Estate of Menecles	Diorisis	97881995+52457
diorisis.0017-004	grc	36	Isaeus	On the Estate of Nicostratus	Diorisis	97934568+35873
diorisis.0017-006	grc	71	Isaeus	On the Estate of Philoctemon	Diorisis	97970557+70590
diorisis.0010-006	grc	58	Isocrates	Aegineticus	Diorisis	98122032+58409
diorisis.0010-002	grc	72	Isocrates	Against Callimachus	Diorisis	98180551+72031
diorisis.0010-001	grc	23	Isocrates	Against Euthynus	Diorisis	98252689+22741
diorisis.0010-003	grc	24	Isocrates	Against Lochites	Diorisis	98275537+23986
diorisis.0010-008	grc	28	Isocrates	Against the Sophists	Diorisis	98299634+27889
diorisis.0010-019	grc	338	Isocrates	Antidosis	Diorisis	98327623+338285
diorisis.0010-016	grc	122	Isocrates	Archidamus	Diorisis	98666009+122358
diorisis.0010-018	grc	90	Isocrates	Areopagiticus	Diorisis	98788471+89777
diorisis.0010-010	grc	55	Isocrates	Busiris	Diorisis	98878346+54860
diorisis.0010-004	grc	58	Isocrates	Concerning the Team of Horses	Diorisis	98933326+58313
diorisis.0010-015	grc	89	Isocrates	Evagoras	Diorisis	98991738+89250
diorisis.0010-009	grc	75	Isocrates	Helen	Diorisis	99081084+74688
diorisis.0010-022	grc	13	Isocrates	Letter 1	Diorisis	99155871+13000
diorisis.0010-027	grc	27	Isocrates	Letter 2	Diorisis	99168970+27005
diorisis.0010-030	grc	10	Isocrates	Letter 3	Diorisis	99196074+10029
diorisis.0010-029	grc	18	Isocrates	Letter 4	Diorisis	99206202+17860
diorisis.0010-028	grc	7	Isocrates	Letter 5	Diorisis	99224161+7462
diorisis.0010-023	grc	19	Isocrates	Letter 6	Diorisis	99231722+18805
diorisis.0010-026	grc	17	Isocrates	Letter 7	Diorisis	99250626+17329
diorisis.0010-025	grc	15	Isocrates	Letter 8	Diorisis	99268054+14858
diorisis.0010-024	grc	25	Isocrates	Letter 9	Diorisis	99283011+24909
diorisis.0010-014	grc	72	Isocrates	Nicocles or the Cyprians	Diorisis	99308035+72015
diorisis.0010-017	grc	155	Isocrates	On the Peace	Diorisis	99380153+155342
diorisis.0010-021	grc	307	Isocrates	Panathenaicus	Diorisis	99535599+306955
diorisis.0010-011	grc	212	Isocrates	Panegyricus	Diorisis	99842656+211729
diorisis.0010-012	grc	65	Isocrates	Plataicus	Diorisis	100054485+64952
diorisis.0010-007	grc	58	Isocrates	To Demonicus	Diorisis	100119540+58245
diorisis.0010-013	grc	60	Isocrates	To Nicocles	Diorisis	100177887+59811
diorisis.0010-020	grc	172	Isocrates	To Philip	Diorisis	100237798+171988
diorisis.0010-005	grc	67	Isocrates	Trapeziticus	Diorisis	100409889+66506
diorisis.2003-004	grc	63	Julian the Emperor	A Consolation to Himself Upon the Departure of the Excellent Sallust	Diorisis	100476563+62600
diorisis.2003-017	grc	200	Julian the Emperor	Contra Galilaeos	Diorisis	100539279+199842
diorisis.2003-006	grc	68	Julian the Emperor	Epistula ad Themistium	Diorisis	100739243+68272
diorisis.2003-013	grc	538	Julian the Emperor	Epistulae	Diorisis	100807624+537522
diorisis.2003-011	grc	142	Julian the Emperor	Hymn to King Helios Dedicated to Sallus	Diorisis	101345285+142193
diorisis.2003-008	grc	109	Julian the Emperor	Hymn to the Mother of the Gods	Diorisis	101487608+109139
diorisis.2003-005	grc	95	Julian the Emperor	Letter to the Senate and the People of Athens	Diorisis	101596892+94502
diorisis.2003-012	grc	175	Julian the Emperor	Misopogon	Diorisis	101691503+174639
diorisis.2003-001	grc	232	Julian the Emperor	Panegyric in Honor of the Emperor Constantinus	Diorisis	101866288+232467
diorisis.2003-002	grc	140	Julian the Emperor	Panegyric on the Empress Eusebia	Diorisis	102098887+140156
diorisis.2003-010	grc	133	Julian the Emperor	The Caesars	Diorisis	102239154+132646
diorisis.2003-003	grc	264	Julian the Emperor	The Heroic Deeds of the Emperor Constantius, or on Kingship	Diorisis	102371959+264165
diorisis.2003-007	grc	174	Julian the Emperor	To the Cynic Heracleios	Diorisis	102636247+173814
diorisis.2003-009	grc	114	Julian the Emperor	To the Uneducated Cynics	Diorisis	102810185+113515
diorisis.0560-001	grc	258	Longinus	De Sublimitate	Diorisis	102923804+257871
diorisis.0561-001	grc	391	Longus	Daphnis et Chloe	Diorisis	103181779+390811
diorisis.0062-052	grc	95	Lucian	Abdicatus	Diorisis	103572687+94671
diorisis.0062-028	grc	77	Lucian	Adversus indoctum et libros multos ementem	Diorisis	103667488+76857
diorisis.0062-038	grc	143	Lucian	Alexander	Diorisis	103744442+142629
diorisis.0062-034	grc	129	Lucian	Anacharsis	Diorisis	103887169+129117
diorisis.0062-059	grc	44	Lucian	Apologia	Diorisis	104016382+44231
diorisis.0062-003	grc	23	Lucian	Bacchus	Diorisis	104060708+23195
diorisis.0062-026	grc	116	Lucian	Bis accusatus sive tribunalia	Diorisis	104084020+116194
diorisis.0062-013	grc	65	Lucian	Calumniae non temere credundum	Diorisis	104200332+64822
diorisis.0062-016	grc	80	Lucian	Cataplus	Diorisis	104265250+80046
diorisis.0062-023	grc	85	Lucian	Contemplantes	Diorisis	104345397+84749
diorisis.0062-009	grc	64	Lucian	De Domo	Diorisis	104469486+64153
diorisis.0062-041	grc	115	Lucian	De Syria dea	Diorisis	105101808+115402
diorisis.0062-048	grc	39	Lucian	De astrologia	Diorisis	104430247+39144
diorisis.0062-036	grc	38	Lucian	De luctu	Diorisis	104533735+38002
diorisis.0062-033	grc	145	Lucian	De mercede	Diorisis	104571835+145239
diorisis.0062-042	grc	88	Lucian	De morte Peregrini	Diorisis	104717180+87964
diorisis.0062-030	grc	119	Lucian	De parasito sive artem esse parasiticam	Diorisis	104805271+118971
diorisis.0062-027	grc	38	Lucian	De sacrificiis	Diorisis	104924344+37829
diorisis.0062-045	grc	139	Lucian	De saltatione	Diorisis	104962274+139434
diorisis.0062-032	grc	40	Lucian	Dearum judicium	Diorisis	105217313+40054
diorisis.0062-008	grc	64	Lucian	Demonax	Diorisis	105257462+63797
diorisis.0062-050	grc	39	Lucian	Deorum concilium	Diorisis	105321363+38650
diorisis.0062-067	grc	79	Lucian	Dialogi Marini	Diorisis	105509465+79178
diorisis.0062-068	grc	149	Lucian	Dialogi deorum	Diorisis	105360115+149248
diorisis.0062-069	grc	156	Lucian	Dialogi meretricii	Diorisis	105588749+155844
diorisis.0062-066	grc	221	Lucian	Dialogi mortuorum	Diorisis	105744698+220559
diorisis.0062-054	grc	21	Lucian	Dipsades	Diorisis	105965353+20859
diorisis.0062-005	grc	14	Lucian	Electrum	Diorisis	105986308+14365
diorisis.0062-047	grc	28	Lucian	Eunuchus	Diorisis	106000769+27759
diorisis.0062-043	grc	66	Lucian	Fugitivi	Diorisis	106028624+65532
diorisis.0062-019	grc	116	Lucian	Gallus	Diorisis	106094250+115801
diorisis.0062-060	grc	21	Lucian	Harmonides	Diorisis	106210149+20719
diorisis.0062-004	grc	18	Lucian	Hercules	Diorisis	106230964+17645
diorisis.0062-063	grc	271	Lucian	Hermotimus	Diorisis	106248707+271232
diorisis.0062-056	grc	21	Lucian	Herodotus	Diorisis	106520036+20549
diorisis.0062-061	grc	20	Lucian	Hesiod	Diorisis	106540679+20001
diorisis.0062-002	grc	21	Lucian	Hippias	Diorisis	106560775+21190
diorisis.0062-021	grc	107	Lucian	Icaromenippus	Diorisis	106582066+106839
diorisis.0062-039	grc	65	Lucian	Imagines	Diorisis	106689001+65329
diorisis.0062-014	grc	25	Lucian	Judicium vocalium	Diorisis	106754435+25125
diorisis.0062-017	grc	46	Lucian	Juppiter confuatus	Diorisis	106779666+46074
diorisis.0062-018	grc	134	Lucian	Juppiter trageodeus	Diorisis	106825847+133851
diorisis.0062-046	grc	59	Lucian	Lexiphanes	Diorisis	106959796+59015
diorisis.0062-011	grc	41	Lucian	Macrobii	Diorisis	107018907+40649
diorisis.0062-006	grc	25	Lucian	Muscae Encomium	Diorisis	107059659+24903
diorisis.0062-065	grc	110	Lucian	Navigium	Diorisis	107084658+110185
diorisis.0062-035	grc	69	Lucian	Necyomantia	Diorisis	107194942+68890
diorisis.0062-007	grc	83	Lucian	Nigrinus	Diorisis	107263928+82520
diorisis.0062-010	grc	20	Lucian	Patriae Encomium	Diorisis	107346552+19773
diorisis.0062-001	grc	60	Lucian	Phalaris	Diorisis	107366421+59597
diorisis.0062-031	grc	126	Lucian	Philopsuedes sive incredulus	Diorisis	107426134+126161
diorisis.0062-025	grc	128	Lucian	Piscator	Diorisis	107552391+128338
diorisis.0062-071	grc	11	Lucian	Podagra	Diorisis	107680824+10733
diorisis.0062-040	grc	71	Lucian	Pro imaginibus	Diorisis	107691659+71130
diorisis.0062-058	grc	33	Lucian	Pro lapsu inter salutandum	Diorisis	107762903+33498
diorisis.0062-020	grc	48	Lucian	Prometheus	Diorisis	107796499+48399
diorisis.0062-064	grc	21	Lucian	Prometheus es in verbis	Diorisis	107845009+21497
diorisis.0062-049	grc	80	Lucian	Pseudologista	Diorisis	107866607+80039
diorisis.0062-053	grc	153	Lucian	Quomodo historia conscribenda sit	Diorisis	107946767+153392
diorisis.0062-037	grc	73	Lucian	Rhetorum praeceptor	Diorisis	108100266+72705
diorisis.0062-055	grc	104	Lucian	Saturnalia	Diorisis	108173069+104159
diorisis.0062-062	grc	37	Lucian	Scytha	Diorisis	108277322+37178
diorisis.0062-070	grc	31	Lucian	Soleocista	Diorisis	108314598+31260
diorisis.0062-029	grc	39	Lucian	Somnium sive vita Luciani	Diorisis	108345971+38622
diorisis.0062-015	grc	97	Lucian	Symposium	Diorisis	108384690+97337
diorisis.0062-022	grc	124	Lucian	Timon	Diorisis	108482120+123857
diorisis.0062-044	grc	190	Lucian	Toxaris vel amicitia	Diorisis	108606085+190206
diorisis.0062-051	grc	57	Lucian	Tyrannicida	Diorisis	108796390+56749
diorisis.0062-012	grc	221	Lucian	Verae Historiae	Diorisis	108853242+221448
diorisis.0062-024	grc	69	Lucian	Vitarum auctio	Diorisis	109074792+68621
diorisis.0062-057	grc	33	Lucian	Zeuxis	Diorisis	109143507+33370
diorisis.0341-002	grc	177	Lycophron	Alexandra	Diorisis	109176977+177280
diorisis.0034-001	grc	214	Lycurgus	Against Leocrates	Diorisis	109354364+213599
diorisis.0540-008	grc	21	Lysias	Accusation of Calumny	Diorisis	109568072+20684
diorisis.0540-013	grc	91	Lysias	Against Agoratus	Diorisis	109588860+90987
diorisis.0540-014	grc	48	Lysias	Against Alcibiades 1	Diorisis	109679955+48032
diorisis.0540-015	grc	14	Lysias	Against Alcibiades 2	Diorisis	109728095+13574
diorisis.0540-006	grc	53	Lysias	Against Andocides	Diorisis	109741774+52597
diorisis.0540-032	grc	36	Lysias	Against Diogeiton	Diorisis	109794476+35807
diorisis.0540-027	grc	16	Lysias	Against Epicrates and his Fellow-envoys	Diorisis	109830410+16172
diorisis.0540-012	grc	96	Lysias	Against Eratosthenes	Diorisis	109846690+95950
diorisis.0540-028	grc	19	Lysias	Against Ergocles	Diorisis	109942744+19378
diorisis.0540-030	grc	38	Lysias	Against Nicomachus	Diorisis	109962228+38106
diorisis.0540-023	grc	16	Lysias	Against Pancleon	Diorisis	110000438+16178
diorisis.0540-029	grc	15	Lysias	Against Philocrates	Diorisis	110016723+14791
diorisis.0540-031	grc	36	Lysias	Against Philon	Diorisis	110031616+36357
diorisis.0540-003	grc	44	Lysias	Against Simon	Diorisis	110068074+43779
diorisis.0540-022	grc	24	Lysias	Against The Corn-Dealers	Diorisis	110111965+23743
diorisis.0540-034	grc	13	Lysias	Against The Subversion of the Ancestral Constitution	Diorisis	110135848+13292
diorisis.0540-010	grc	30	Lysias	Against Theomnestus 1	Diorisis	110149249+30404
diorisis.0540-011	grc	12	Lysias	Against Theomnestus 2	Diorisis	110179762+12307
diorisis.0540-021	grc	27	Lysias	Defense Against A Charge Of Taking Bribes	Diorisis	110232667+26718
diorisis.0540-025	grc	40	Lysias	Defense Against a Charge of Subverting the Democracy	Diorisis	110192209+40329
diorisis.0540-007	grc	41	Lysias	Defense in the Matter of the Olive Stump	Diorisis	110259513+41219
diorisis.0540-005	grc	7	Lysias	For Callias	Diorisis	110300831+7361
diorisis.0540-020	grc	37	Lysias	For Polystratus	Diorisis	110308295+37182
diorisis.0540-009	grc	19	Lysias	For The Soldier	Diorisis	110345580+19051
diorisis.0540-002	grc	79	Lysias	Funeral Oration	Diorisis	110364734+78655
diorisis.0540-016	grc	25	Lysias	In Defense of Mantitheus	Diorisis	110443501+24604
diorisis.0540-033	grc	10	Lysias	Olympic Oration	Diorisis	110468208+10490
diorisis.0540-004	grc	20	Lysias	On A Wound By Premeditation	Diorisis	110478813+20044
diorisis.0540-017	grc	13	Lysias	On The Property Of Eraton	Diorisis	110638527+13209
diorisis.0540-024	grc	29	Lysias	On The Refusal Of A Pension	Diorisis	110651851+28588
diorisis.0540-018	grc	28	Lysias	On the Confiscation of the Property Of The Brother Of Nicias	Diorisis	110499005+28249
diorisis.0540-001	grc	47	Lysias	On the Murder of Eratosthenes	Diorisis	110527371+47120
diorisis.0540-019	grc	64	Lysias	On the Property of Aristophanes	Diorisis	110574610+63804
diorisis.0540-026	grc	28	Lysias	On the Scrutiny of Evandros	Diorisis	110680554+28019
diorisis.0562-001	grc	565	Marcus Aurelius	Ad se ipsum	Diorisis	110708681+565201
diorisis.0035-003	grc	20	Moschus	Epitaphius Bios	Diorisis	111273986+20013
diorisis.0035-001	grc	7	Moschus	Eros Drapeta	Diorisis	111294100+6661
diorisis.0035-002	grc	27	Moschus	Europa	Diorisis	111300856+26536
diorisis.0035-004	grc	22	Moschus	Megara	Diorisis	111327487+21717
diorisis.0031-007	grc	119	New Testament	1 Corinthians	Diorisis	111349312+119048
diorisis.0031-023	grc	32	New Testament	1 John	Diorisis	111468461+32156
diorisis.0031-021	grc	36	New Testament	1 Peter	Diorisis	111500719+36129
diorisis.0031-013	grc	28	New Testament	1 Thessalonians	Diorisis	111536958+28251
diorisis.0031-015	grc	35	New Testament	1 Timothy	Diorisis	111565313+34719
diorisis.0031-008	grc	82	New Testament	2 Corinthians	Diorisis	111600140+81546
diorisis.0031-024	grc	6	New Testament	2 John	Diorisis	111681787+6358
diorisis.0031-022	grc	24	New Testament	2 Peter	Diorisis	111688247+23895
diorisis.0031-014	grc	17	New Testament	2 Thessalonians	Diorisis	111712252+16816
diorisis.0031-016	grc	26	New Testament	2 Timothy	Diorisis	111729172+26318
diorisis.0031-025	grc	6	New Testament	3 John	Diorisis	111755591+6380
diorisis.0031-005	grc	343	New Testament	Acts	Diorisis	111762070+342865
diorisis.0031-012	grc	30	New Testament	Colossians	Diorisis	112105040+30117
diorisis.0031-010	grc	45	New Testament	Ephesians	Diorisis	112135261+45104
diorisis.0031-009	grc	43	New Testament	Galatians	Diorisis	112180469+42925
diorisis.0031-019	grc	99	New Testament	Hebrews	Diorisis	112223496+99158
diorisis.0031-020	grc	35	New Testament	James	Diorisis	112322754+35156
diorisis.0031-004	grc	251	New Testament	John	Diorisis	112358009+251409
diorisis.0031-026	grc	11	New Testament	Jude	Diorisis	112609517+11495
diorisis.0031-003	grc	351	New Testament	Luke	Diorisis	112621111+350893
diorisis.0031-002	grc	199	New Testament	Mark	Diorisis	112972103+199244
diorisis.0031-001	grc	316	New Testament	Matthew	Diorisis	113171449+315685
diorisis.0031-018	grc	8	New Testament	Philemon	Diorisis	113487237+8089
diorisis.0031-011	grc	32	New Testament	Philippians	Diorisis	113495432+32028
diorisis.0031-027	grc	168	New Testament	Revelation	Diorisis	113527565+167712
diorisis.0031-006	grc	124	New Testament	Romans	Diorisis	113695378+123506
diorisis.0031-017	grc	16	New Testament	Titus	Diorisis	113818984+15565
diorisis.2045-001	grc	2903	Nonnus	Dionysiaca	Diorisis	113834647+2903322
diorisis.0648-001	grc	229	Onasander	Strategicus	Diorisis	116738071+229188
diorisis.0023-001	grc	499	Oppian	Halieutica	Diorisis	116967357+498654
diorisis.0024-001	grc	302	Oppian of Apamaea	Cynegetica	Diorisis	117466120+302223
diorisis.0655-001	grc	130	Parthenius of Nicaea	Narrationes Amatoriae	Diorisis	117768466+129874
diorisis.0525-001	grc	4069	Pausanias	Description of Greece	Diorisis	117898452+4069467
diorisis.1600-001	grc	442	Philostratus of Lemnos	Imagines	Diorisis	121968031+442402
diorisis.0638-007	grc	149	Philostratus the Athenian	De Gymnastica	Diorisis	122410553+148583
diorisis.0638-006	grc	150	Philostratus the Athenian	Epistulae et dialexeis	Diorisis	122559265+150279
diorisis.0638-004	grc	426	Philostratus the Athenian	Heroicus	Diorisis	122709659+425510
diorisis.0638-005	grc	22	Philostratus the Athenian	Nero	Diorisis	123135280+21906
diorisis.0638-001	grc	1640	Philostratus the Athenian	Vita Apollonii	Diorisis	123157307+1640272
diorisis.0638-003	grc	571	Philostratus the Athenian	Vitae Sophistarum	Diorisis	124797703+570725
diorisis.0652-001	grc	142	Philostratus the Younger	Imagines	Diorisis	125368542+142163
diorisis.0033-004	grc	71	Pindar	Isthmians	Diorisis	125510802+71237
diorisis.0033-003	grc	119	Pindar	Nemeans	Diorisis	125582134+119467
diorisis.0033-001	grc	142	Pindar	Olympians	Diorisis	125701698+141978
diorisis.0033-002	grc	179	Pindar	Pythians	Diorisis	125843772+178893
diorisis.0059-013	grc	179	Plato	Alcibiades 1	Diorisis	126022764+178595
diorisis.0059-014	grc	79	Plato	Alcibiades 2	Diorisis	126201458+78925
diorisis.0059-002	grc	161	Plato	Apology	Diorisis	126280477+160505
diorisis.0059-018	grc	145	Plato	Charmides	Diorisis	126441078+144506
diorisis.0059-029	grc	31	Plato	Cleitophon	Diorisis	126585681+31101
diorisis.0059-005	grc	312	Plato	Cratylus	Diorisis	126616877+311729
diorisis.0059-032	grc	96	Plato	Critias	Diorisis	126928700+96123
diorisis.0059-003	grc	77	Plato	Crito	Diorisis	127024915+77382
diorisis.0059-035	grc	120	Plato	Epinomis	Diorisis	127102392+119692
diorisis.0059-036	grc	329	Plato	Epistles	Diorisis	127222179+329035
diorisis.0059-021	grc	219	Plato	Euthydemus	Diorisis	127551311+218570
diorisis.0059-001	grc	89	Plato	Euthyphro	Diorisis	127769977+89276
diorisis.0059-023	grc	463	Plato	Gorgias	Diorisis	127859347+462742
diorisis.0059-015	grc	40	Plato	Hipparchus	Diorisis	128322186+40366
diorisis.0059-025	grc	146	Plato	Hippias Major	Diorisis	128362652+145896
diorisis.0059-026	grc	77	Plato	Hippias Minor	Diorisis	128508648+77446
diorisis.0059-027	grc	70	Plato	Ion	Diorisis	128586184+69800
diorisis.0059-019	grc	138	Plato	Laches	Diorisis	128656077+138010
diorisis.0059-034	grc	1952	Plato	Laws	Diorisis	128794178+1951707
diorisis.0059-016	grc	43	Plato	Lovers	Diorisis	130745978+43199
diorisis.0059-020	grc	121	Plato	Lysis	Diorisis	130789269+121300
diorisis.0059-028	grc	93	Plato	Menexenus	Diorisis	130910665+92765
diorisis.0059-024	grc	167	Plato	Meno	Diorisis	131003521+167205
diorisis.0059-033	grc	50	Plato	Minos	Diorisis	131170818+49787
diorisis.0059-009	grc	222	Plato	Parmenides	Diorisis	131220702+222047
diorisis.0059-004	grc	381	Plato	Phaedo	Diorisis	131442842+381317
diorisis.0059-012	grc	321	Plato	Phaedrus	Diorisis	131824254+321424
diorisis.0059-010	grc	323	Plato	Philebus	Diorisis	132145773+322844
diorisis.0059-022	grc	314	Plato	Protagoras	Diorisis	132468714+313877
diorisis.0059-030	grc	1639	Plato	Republic	Diorisis	132782686+1639062
diorisis.0059-007	grc	292	Plato	Sophist	Diorisis	134421842+291850
diorisis.0059-008	grc	322	Plato	Statesman	Diorisis	134713788+322019
diorisis.0059-011	grc	320	Plato	Symposium	Diorisis	135035903+320039
diorisis.0059-006	grc	410	Plato	Theaetetus	Diorisis	135356039+410298
diorisis.0059-017	grc	63	Plato	Theages	Diorisis	135766431+62731
diorisis.0059-031	grc	444	Plato	Timaeus	Diorisis	135829256+444465
diorisis.2000-001	grc	3476	Plotinus	Enneads	Diorisis	136273818+3476097
diorisis.0007-116	grc	34	Plutarch	Ad principem ineruditum	Diorisis	139750028+34470
diorisis.0007-140	grc	192	Plutarch	Adversus Colotem	Diorisis	139784604+191758
diorisis.0007-019	grc	205	Plutarch	Aemilius Paulus	Diorisis	139976467+204941
diorisis.0007-044	grc	219	Plutarch	Agesilaus	Diorisis	140181507+219429
diorisis.0007-051a	grc	92	Plutarch	Agis	Diorisis	140401031+92247
diorisis.0007-015	grc	207	Plutarch	Alcibiades	Diorisis	140493378+207495
diorisis.0007-047	grc	411	Plutarch	Alexander	Diorisis	140700972+410576
diorisis.0007-114	grc	38	Plutarch	Amatoriae narrationes	Diorisis	141111659+37721
diorisis.0007-113	grc	225	Plutarch	Amatorius	Diorisis	141149479+225132
diorisis.0007-141	grc	27	Plutarch	An Recte Dictum Sit Latenter Esse Vivendum	Diorisis	141374743+27478
diorisis.0007-117	grc	144	Plutarch	An seni respublica gerenda sit	Diorisis	141402341+143525
diorisis.0007-093	grc	15	Plutarch	An virtus doceri possit	Diorisis	141545979+14925
diorisis.0007-099	grc	20	Plutarch	An vitiositas ad infelicitatem sufficia	Diorisis	141561033+20489
diorisis.0007-100	grc	20	Plutarch	Animine an corporis affectiones sint peiores	Diorisis	141581656+19566
diorisis.0007-058	grc	375	Plutarch	Antony	Diorisis	141601318+374908
diorisis.0007-082	grc	274	Plutarch	Apophthegmata Laconica	Diorisis	141976338+274310
diorisis.0007-128	grc	33	Plutarch	Aquane an ignis sit utilior	Diorisis	142250765+32589
diorisis.0007-063	grc	242	Plutarch	Aratus	Diorisis	142283450+242378
diorisis.0007-024	grc	167	Plutarch	Aristides	Diorisis	142525927+167000
diorisis.0007-064	grc	149	Plutarch	Artaxerxes	Diorisis	142693027+149110
diorisis.0007-130	grc	71	Plutarch	Bruta animalia ratione uti	Diorisis	142842253+70960
diorisis.0007-061	grc	242	Plutarch	Brutus	Diorisis	142913309+241913
diorisis.0007-048	grc	327	Plutarch	Caesar	Diorisis	143155318+326642
diorisis.0007-052b	grc	85	Plutarch	Caius Gracchus	Diorisis	143482065+84558
diorisis.0007-016	grc	190	Plutarch	Caius Marcius Coriolanus	Diorisis	143566737+190492
diorisis.0007-031	grc	260	Plutarch	Caius Marius	Diorisis	143757331+259649
diorisis.0007-011	grc	222	Plutarch	Camillus	Diorisis	144017078+222304
diorisis.0007-050	grc	334	Plutarch	Cato the Younger	Diorisis	144239488+333804
diorisis.0007-055	grc	238	Plutarch	Cicero	Diorisis	144573388+238091
diorisis.0007-035	grc	123	Plutarch	Cimon	Diorisis	144811574+123207
diorisis.0007-051b	grc	183	Plutarch	Cleomenes	Diorisis	144934881+182937
diorisis.0007-122	grc	17	Plutarch	Comparationis Aristophanis et Menandri compendium	Diorisis	145117957+16944
diorisis.0007-046	grc	25	Plutarch	Comparison of Agesilaus and Pompey	Diorisis	145135025+24612
diorisis.0007-053	grc	22	Plutarch	Comparison of Agis and Cleomenes and the Gracchi	Diorisis	145159775+22332
diorisis.0007-017	grc	24	Plutarch	Comparison of Alcibiades and Coriolanus	Diorisis	145182236+23587
diorisis.0007-026	grc	32	Plutarch	Comparison of Aristides with Marcus Cato	Diorisis	145205953+31856
diorisis.0007-059	grc	20	Plutarch	Comparison of Demetrius and Antony	Diorisis	145237933+20018
diorisis.0007-056	grc	22	Plutarch	Comparison of Demosthenes with Cicero	Diorisis	145258078+21692
diorisis.0007-062	grc	21	Plutarch	Comparison of Dion and Brutus	Diorisis	145279889+20597
diorisis.0007-037	grc	22	Plutarch	Comparison of Lucullus and Cimon	Diorisis	145300608+21895
diorisis.0007-006	grc	34	Plutarch	Comparison of Lycurgus and Numa	Diorisis	145322624+34467
diorisis.0007-034	grc	28	Plutarch	Comparison of Lysander and Sulla	Diorisis	145357213+27729
diorisis.0007-040	grc	27	Plutarch	Comparison of Nicias and Crassus	Diorisis	145385064+27196
diorisis.0007-023	grc	18	Plutarch	Comparison of Pelopidas and Marcellus	Diorisis	145412387+18415
diorisis.0007-014	grc	17	Plutarch	Comparison of Pericles and Fabius Maximus	Diorisis	145430933+16909
diorisis.0007-029	grc	13	Plutarch	Comparison of Philopoemen and Titus	Diorisis	145447967+13024
diorisis.0007-043	grc	10	Plutarch	Comparison of Sertorius and Eumenes	Diorisis	145461116+9589
diorisis.0007-009	grc	21	Plutarch	Comparison of Solon and Publicola	Diorisis	145470828+21040
diorisis.0007-003	grc	26	Plutarch	Comparison of Theseus and Romulus	Diorisis	145491991+25889
diorisis.0007-020	grc	12	Plutarch	Comparison of Timoleon and Aemilius	Diorisis	145518005+12039
diorisis.0007-137	grc	12	Plutarch	Compendium Argumenti Stoicos absurdiora poetis dicere	Diorisis	145530187+11936
diorisis.0007-135	grc	23	Plutarch	Compendium libri de animae procreatione in Timaeo	Diorisis	145542262+23262
diorisis.0007-078	grc	76	Plutarch	Conjugalia Praecepta	Diorisis	145565634+75984
diorisis.0007-076	grc	185	Plutarch	Consolatio ad Apollonium	Diorisis	145641732+184992
diorisis.0007-111	grc	41	Plutarch	Consolatio ad uxorem	Diorisis	145826834+40802
diorisis.0007-039	grc	210	Plutarch	Crassus	Diorisis	145867733+209638
diorisis.0007-087	grc	180	Plutarch	De Alexandri magni fortuna aut virtute	Diorisis	146077499+180051
diorisis.0007-090	grc	96	Plutarch	De E apud Delphos	Diorisis	147338303+95672
diorisis.0007-123	grc	186	Plutarch	De Herodoti malignitate	Diorisis	148563434+186101
diorisis.0007-089	grc	311	Plutarch	De Iside et Osiride	Diorisis	148770861+311411
diorisis.0007-091	grc	148	Plutarch	De Pythiae oraculis	Diorisis	149302446+147548
diorisis.0007-069	grc	104	Plutarch	De Recta Ratione Audiendi	Diorisis	149450109+103749
diorisis.0007-106	grc	82	Plutarch	De Se Ipsum Citra Invidiam Laudando	Diorisis	149553983+82423
diorisis.0007-136	grc	218	Plutarch	De Stoicorum repugnantiis	Diorisis	150078868+218069
diorisis.0007-073	grc	40	Plutarch	De amicorum multitudine	Diorisis	146257663+39823
diorisis.0007-098	grc	46	Plutarch	De amore prolis	Diorisis	146297591+46476
diorisis.0007-134	grc	167	Plutarch	De animae procreatione in Timaeo	Diorisis	146344189+167081
diorisis.0007-072	grc	64	Plutarch	De capienda ex inimicis utilitate	Diorisis	146511393+64311
diorisis.0007-095	grc	114	Plutarch	De cohibenda ira	Diorisis	146575810+113768
diorisis.0007-138	grc	252	Plutarch	De communibus notitiis adversus Stoicos	Diorisis	146689707+251555
diorisis.0007-103	grc	48	Plutarch	De cupiditate divitiarum	Diorisis	146941376+48437
diorisis.0007-102	grc	78	Plutarch	De curiositate	Diorisis	146989917+78247
diorisis.0007-092	grc	270	Plutarch	De defectu oraculorum	Diorisis	147068275+269921
diorisis.0007-131	grc	35	Plutarch	De esu carnium I	Diorisis	147434081+35177
diorisis.0007-132	grc	28	Plutarch	De esu carnium II	Diorisis	147469365+27636
diorisis.0007-110	grc	85	Plutarch	De exilio	Diorisis	147497100+85005
diorisis.0007-126	grc	247	Plutarch	De faciae quae in orbe lunae apparet	Diorisis	147582231+247199
diorisis.0007-108	grc	61	Plutarch	De fato	Diorisis	147829527+61160
diorisis.0007-074	grc	27	Plutarch	De fortuna	Diorisis	147890787+27272
diorisis.0007-086	grc	95	Plutarch	De fortuna Romanorum	Diorisis	147918169+95303
diorisis.0007-097	grc	136	Plutarch	De fraterno amore	Diorisis	148013579+136150
diorisis.0007-101	grc	122	Plutarch	De garrulitate	Diorisis	148149833+121543
diorisis.0007-109	grc	234	Plutarch	De genio Socratis	Diorisis	148271483+234392
diorisis.0007-088	grc	57	Plutarch	De gloria Atheniensium	Diorisis	148505987+57334
diorisis.0007-105	grc	21	Plutarch	De invidia et odio	Diorisis	148749643+21109
diorisis.0007-067	grc	124	Plutarch	De liberis educandis	Diorisis	149082382+124082
diorisis.0007-127	grc	96	Plutarch	De primo frigido	Diorisis	149206570+95767
diorisis.0007-107	grc	195	Plutarch	De sera numinis vindicta	Diorisis	149636520+195047
diorisis.0007-129	grc	247	Plutarch	De sollertia animalium	Diorisis	149831679+247074
diorisis.0007-080	grc	71	Plutarch	De superstitione	Diorisis	150297043+71122
diorisis.0007-096	grc	126	Plutarch	De tranquilitate animi	Diorisis	150368277+126217
diorisis.0007-077	grc	142	Plutarch	De tuenda sanitate praecepta	Diorisis	150494612+141692
diorisis.0007-119	grc	13	Plutarch	De unius in republica dominatione	Diorisis	150636427+13236
diorisis.0007-075	grc	16	Plutarch	De virtute et vitio	Diorisis	150649772+16090
diorisis.0007-094	grc	112	Plutarch	De virtute morali	Diorisis	150665969+112223
diorisis.0007-120	grc	44	Plutarch	De vitando aere alieno	Diorisis	150778304+43538
diorisis.0007-104	grc	77	Plutarch	De vitioso pudore	Diorisis	150821949+77425
diorisis.0007-057	grc	254	Plutarch	Demetrius	Diorisis	150899473+253914
diorisis.0007-054	grc	141	Plutarch	Demosthenes	Diorisis	151153488+141287
diorisis.0007-060	grc	238	Plutarch	Dion	Diorisis	151294869+238482
diorisis.0007-041	grc	114	Plutarch	Eumenes	Diorisis	151533448+113761
diorisis.0007-013	grc	157	Plutarch	Fabius Maximus	Diorisis	151647313+157416
diorisis.0007-065	grc	127	Plutarch	Galba	Diorisis	151804824+126857
diorisis.0007-082a	grc	35	Plutarch	Instituta Laconica	Diorisis	151931790+35271
diorisis.0007-082b	grc	24	Plutarch	Lacaenarum Apophthegmata	Diorisis	151967176+23720
diorisis.0007-036	grc	274	Plutarch	Lucullus	Diorisis	151990994+274391
diorisis.0007-004	grc	193	Plutarch	Lycurgus	Diorisis	152265483+192704
diorisis.0007-032	grc	168	Plutarch	Lysander	Diorisis	152458285+168117
diorisis.0007-022	grc	174	Plutarch	Marcellus	Diorisis	152626501+173639
diorisis.0007-025	grc	165	Plutarch	Marcus Cato	Diorisis	152800241+165163
diorisis.0007-115	grc	33	Plutarch	Maxime cum principbus philosopho esse diserendum	Diorisis	152965542+33462
diorisis.0007-083	grc	190	Plutarch	Mulierum virtutes	Diorisis	152999111+189848
diorisis.0007-038	grc	186	Plutarch	Nicias	Diorisis	153189055+186371
diorisis.0007-139	grc	196	Plutarch	Non posse suaviter vivi secundum Epicurum	Diorisis	153375557+195773
diorisis.0007-005	grc	152	Plutarch	Numa	Diorisis	153571424+152061
diorisis.0007-066	grc	86	Plutarch	Otho	Diorisis	153723579+85577
diorisis.0007-085	grc	90	Plutarch	Parallela minora	Diorisis	153809262+89696
diorisis.0007-021	grc	194	Plutarch	Pelopidas	Diorisis	153899057+193548
diorisis.0007-012	grc	206	Plutarch	Pericles	Diorisis	154092703+205643
diorisis.0007-027	grc	118	Plutarch	Philopoemen	Diorisis	154298447+118281
diorisis.0007-049	grc	168	Plutarch	Phocion	Diorisis	154416825+167870
diorisis.0007-133	grc	117	Plutarch	Platonicae quaestiones	Diorisis	154584807+117059
diorisis.0007-045	grc	412	Plutarch	Pompey	Diorisis	154701962+411536
diorisis.0007-118	grc	258	Plutarch	Praecepta gerendae reipublicae	Diorisis	155113618+258110
diorisis.0007-008	grc	118	Plutarch	Publicola	Diorisis	155371827+118110
diorisis.0007-030	grc	222	Plutarch	Pyrrhus	Diorisis	155490034+222086
diorisis.0007-112	grc	1221	Plutarch	Quaestiones Convivales	Diorisis	155712232+1220505
diorisis.0007-084b	grc	119	Plutarch	Quaestiones Graecae	Diorisis	156932847+119090
diorisis.0007-125	grc	80	Plutarch	Quaestiones Naturales	Diorisis	157052048+79625
diorisis.0007-084a	grc	258	Plutarch	Quaestiones Romanae	Diorisis	157131783+257919
diorisis.0007-068	grc	207	Plutarch	Quomodo adolescens poetas audire debeat	Diorisis	157389831+206624
diorisis.0007-070	grc	244	Plutarch	Quomodo adulator ab amico internoscatur	Diorisis	157596584+243640
diorisis.0007-071	grc	105	Plutarch	Quomodo quis suos in virtute sentiat profectus	Diorisis	157840360+105187
diorisis.0007-081	grc	326	Plutarch	Regum et imperatorum apophthegmata	Diorisis	157945671+325734
diorisis.0007-002	grc	183	Plutarch	Romulus	Diorisis	158271502+183111
diorisis.0007-079	grc	179	Plutarch	Septem sapientium convivium	Diorisis	158454730+178920
diorisis.0007-042	grc	137	Plutarch	Sertorius	Diorisis	158633749+137265
diorisis.0007-007	grc	172	Plutarch	Solon	Diorisis	158771109+172387
diorisis.0007-033	grc	237	Plutarch	Sulla	Diorisis	158943591+236894
diorisis.0007-010	grc	164	Plutarch	Themistocles	Diorisis	159180587+163859
diorisis.0007-001	grc	151	Plutarch	Theseus	Diorisis	159344543+150528
diorisis.0007-052a	grc	101	Plutarch	Tiberius Gracchus	Diorisis	159495179+101314
diorisis.0007-018	grc	187	Plutarch	Timoleon	Diorisis	159596591+186791
diorisis.0007-028	grc	122	Plutarch	Titus Flamininus	Diorisis	159783488+121626
diorisis.0007-121	grc	181	Plutarch	Vitae decem oratorum	Diorisis	159905224+181481
diorisis.0543-001	grc	5878	Polybius	Histories	Diorisis	160086804+5877555
diorisis.0548-001	grc	530	Pseudo Apollodorus	Library	Diorisis	165964466+529503
diorisis.0284-056	grc	422	Pseudo-Aristides	Ars Rhetorica	Diorisis	166494080+421817
diorisis.0094-002	grc	144	Pseudo-Plutarch	De musica	Diorisis	166916003+143863
diorisis.0094-003	grc	277	Pseudo-Plutarch	Placita Philosophorum	Diorisis	167059984+276569
diorisis.2046-001	grc	1309	Quintus Smyrnaeus	Fall of Troy	Diorisis	167336664+1308708
diorisis.0527-040	grc	9	Septuaginta	Abdias	Diorisis	168645471+9495
diorisis.0527-045	grc	17	Septuaginta	Aggaeus	Diorisis	168655066+16775
diorisis.0527-037	grc	56	Septuaginta	Amos	Diorisis	168671938+55820
diorisis.0527-050	grc	44	Septuaginta	Baruch	Diorisis	168727857+44005
diorisis.0527-058	grc	16	Septuaginta	Bel et Draco (LXX)	Diorisis	168771973+15789
diorisis.0527-031	grc	37	Septuaginta	Canticum	Diorisis	168787863+37371
diorisis.0527-056	grc	174	Septuaginta	Daniel (LXX)	Diorisis	168825339+173663
diorisis.0527-005	grc	368	Septuaginta	Deuteronomium	Diorisis	168999108+367554
diorisis.0527-030	grc	75	Septuaginta	Ecclesiastes	Diorisis	169366767+74944
diorisis.0527-052	grc	25	Septuaginta	Epistula Jeremiae	Diorisis	169441821+24640
diorisis.0527-017	grc	144	Septuaginta	Esdras I	Diorisis	169466562+144092
diorisis.0527-018	grc	194	Septuaginta	Esdras II	Diorisis	169610756+194152
diorisis.0527-019	grc	100	Septuaginta	Esther	Diorisis	169805007+99903
diorisis.0527-002	grc	378	Septuaginta	Exodus	Diorisis	169905009+377848
diorisis.0527-053	grc	448	Septuaginta	Ezechiel	Diorisis	170282958+447702
diorisis.0527-001	grc	475	Septuaginta	Genesis	Diorisis	170730760+474727
diorisis.0527-043	grc	22	Septuaginta	Habacuc	Diorisis	171205587+22217
diorisis.0527-048	grc	474	Septuaginta	Isaias	Diorisis	171227903+473914
diorisis.0527-049	grc	482	Septuaginta	Jeremias	Diorisis	171701918+482341
diorisis.0527-032	grc	257	Septuaginta	Job	Diorisis	172184355+257487
diorisis.0527-039	grc	29	Septuaginta	Joel	Diorisis	172441939+29218
diorisis.0527-041	grc	19	Septuaginta	Jonas	Diorisis	172471255+19019
diorisis.0527-007	grc	213	Septuaginta	Josue (cod. Vat.)	Diorisis	172490384+213219
diorisis.0527-008	grc	234	Septuaginta	Judices (cod. Al.)	Diorisis	172703714+234198
diorisis.0527-020	grc	154	Septuaginta	Judith	Diorisis	172938011+154351
diorisis.0527-051	grc	45	Septuaginta	Lamentationes	Diorisis	173092468+45188
diorisis.0527-003	grc	268	Septuaginta	Leviticus	Diorisis	173137758+268195
diorisis.0527-023	grc	304	Septuaginta	Machabaeorum I	Diorisis	173406060+304139
diorisis.0527-024	grc	231	Septuaginta	Machabaeorum II	Diorisis	173710307+231097
diorisis.0527-026	grc	150	Septuaginta	Machabaeorum IV	Diorisis	173941512+150260
diorisis.0527-025	grc	104	Septuaginta	Machabaeourum III	Diorisis	174091882+103894
diorisis.0527-047	grc	25	Septuaginta	Malachias	Diorisis	174195878+25037
diorisis.0527-038	grc	43	Septuaginta	Michaeas	Diorisis	174221016+43160
diorisis.0527-042	grc	19	Septuaginta	Nahum	Diorisis	174264274+18801
diorisis.0527-004	grc	340	Septuaginta	Numeri	Diorisis	174283174+340365
diorisis.0527-028	grc	71	Septuaginta	Odae	Diorisis	174623636+71329
diorisis.0527-036	grc	71	Septuaginta	Osee	Diorisis	174695062+70683
diorisis.0527-015	grc	210	Septuaginta	Paralipomenon I	Diorisis	174765853+210400
diorisis.0527-016	grc	322	Septuaginta	Paralipomenon II	Diorisis	174976362+322481
diorisis.0527-029	grc	222	Septuaginta	Proverbia	Diorisis	175298945+221596
diorisis.0527-027	grc	598	Septuaginta	Psalmi	Diorisis	175520640+597706
diorisis.0527-035	grc	85	Septuaginta	Psalmi Salomonis	Diorisis	176118455+84669
diorisis.0527-011	grc	307	Septuaginta	Regnorum I	Diorisis	176203227+307498
diorisis.0527-012	grc	266	Septuaginta	Regnorum II	Diorisis	176510829+265535
diorisis.0527-013	grc	311	Septuaginta	Regnorum III	Diorisis	176776469+310541
diorisis.0527-014	grc	279	Septuaginta	Regnorum IV	Diorisis	177087114+279077
diorisis.0527-010	grc	33	Septuaginta	Ruth	Diorisis	177366288+32714
diorisis.0527-033	grc	140	Septuaginta	Sapientia Salomonis	Diorisis	177399114+139852
diorisis.0527-034	grc	344	Septuaginta	Siracides	Diorisis	177539068+343815
diorisis.0527-044	grc	23	Septuaginta	Sophonias	Diorisis	177882985+22640
diorisis.0527-054	grc	16	Septuaginta	Susanna (LXX)	Diorisis	177905731+16081
diorisis.0527-021	grc	94	Septuaginta	Tobias (cod. Vat. et Alex.)	Diorisis	177921932+93987
diorisis.0527-046	grc	81	Septuaginta	Zacharias	Diorisis	178016021+81418
diorisis.0011-003	grc	176	Sophocles	Ajax	Diorisis	178097534+175887
diorisis.0011-002	grc	163	Sophocles	Antigone	Diorisis	178273520+163286
diorisis.0011-005	grc	188	Sophocles	Electra	Diorisis	178436904+188388
diorisis.0011-008	grc	41	Sophocles	Ichneutae	Diorisis	178625392+41414
diorisis.0011-004	grc	198	Sophocles	Oedipus Tyrannus	Diorisis	178891258+198149
diorisis.0011-007	grc	224	Sophocles	Oedipus at Colonus	Diorisis	178666915+224236
diorisis.0011-006	grc	189	Sophocles	Philoctetes	Diorisis	179089509+189151
diorisis.0011-001	grc	162	Sophocles	Trachiniae	Diorisis	179278761+162044
diorisis.0099-001	grc	5250	Strabo	Geography	Diorisis	179440902+5250060
diorisis.0005-002	grc	40	Theocritus	Epigrams	Diorisis	184691062+40057
diorisis.0005-001	grc	402	Theocritus	Idylls	Diorisis	184731217+402343
diorisis.0093-009	grc	131	Theophrastus	Characters	Diorisis	185133664+131079
diorisis.0003-001	grc	2878	Thucydides	History	Diorisis	185264842+2878332
diorisis.0647-001	grc	100	Triphiodorus	The Taking of Ilios	Diorisis	188143287+99874
diorisis.0032-009	grc	144	Xenophon	Agesilaus	Diorisis	188243260+144379
diorisis.0032-006	grc	1060	Xenophon	Anabasis	Diorisis	188387737+1059900
diorisis.0032-005	grc	41	Xenophon	Apology	Diorisis	189447734+40687
diorisis.0032-010	grc	95	Xenophon	Constitution of the Lacedaemonians	Diorisis	189488545+94875
diorisis.0032-007	grc	1463	Xenophon	Cyropaedia	Diorisis	189583520+1463283
diorisis.0032-003	grc	321	Xenophon	Economics	Diorisis	191046902+320926
diorisis.0032-001	grc	1251	Xenophon	Hellenica	Diorisis	191367927+1251023
diorisis.0032-008	grc	113	Xenophon	Hiero	Diorisis	192619045+112935
diorisis.0032-002	grc	648	Xenophon	Memorabilia	Diorisis	192732081+648358
diorisis.0032-014	grc	169	Xenophon	On Hunting	Diorisis	193380539+168796
diorisis.0032-013	grc	128	Xenophon	On the Art of Horsemanship	Diorisis	193549451+127759
diorisis.0032-012	grc	110	Xenophon	On the Cavalry Commander	Diorisis	193677324+109686
diorisis.0032-004	grc	183	Xenophon	Symposium	Diorisis	193787109+182631
diorisis.0032-011	grc	74	Xenophon	Ways and Means	Diorisis	193969844+74388
diorisis.0641-001	grc	313	Xenophon of Ephesus	Ephesiaca	Diorisis	194044342+312890
''';
