// Made by tool/generate_works.py. Do not change by hand.

const rows = r'''
edcs.achaia	la	2998		Inscriptions of Achaia	EDCS, 2034 inscriptions	1+2997594
edcs.aegyptus	la	1451		Inscriptions of Aegyptus	EDCS, 1077 inscriptions	2997595+1451178
edcs.aemilia	la	4325		Inscriptions of Aemilia / Regio VIII	EDCS, 4668 inscriptions	4448773+4324942
edcs.africa-proconsularis	la	29560		Inscriptions of Africa proconsularis	EDCS, 33713 inscriptions	8773715+29560102
edcs.alpes-cottiae	la	477		Inscriptions of Alpes Cottiae	EDCS, 505 inscriptions	38333817+477179
edcs.alpes-graiae	la	163		Inscriptions of Alpes Graiae	EDCS, 200 inscriptions	38810996+162870
edcs.alpes-maritimae	la	589		Inscriptions of Alpes Maritimae	EDCS, 581 inscriptions	38973866+589183
edcs.alpes-poeninae	la	270		Inscriptions of Alpes Poeninae	EDCS, 253 inscriptions	39563049+270344
edcs.apulia-et-calabria	la	6488		Inscriptions of Apulia et Calabria / Regio II	EDCS, 6572 inscriptions	39833393+6487754
edcs.aquitani-c-a	la	9882		Inscriptions of Aquitani(c)a	EDCS, 17050 inscriptions	46321147+9882439
edcs.arabia	la	1218		Inscriptions of Arabia	EDCS, 1120 inscriptions	56203586+1217869
edcs.armenia	la	8		Inscriptions of Armenia	EDCS, 5 inscriptions	57421455+8243
edcs.asia	la	4961		Inscriptions of Asia	EDCS, 2173 inscriptions	57429698+4961465
edcs.baetica	la	7443		Inscriptions of Baetica	EDCS, 7334 inscriptions	62391163+7443091
edcs.barbaricum	la	513		Inscriptions of Barbaricum	EDCS, 804 inscriptions	69834254+512710
edcs.belgica	la	11135		Inscriptions of Belgica	EDCS, 19362 inscriptions	70346964+11134712
edcs.belgica-germania-inferior	la	309		Inscriptions of Belgica, Germania inferior	EDCS, 487 inscriptions	81481676+309190
edcs.belgica-germania-inferior-2	la	309		Inscriptions of Belgica, Germania inferior	EDCS, 487 inscriptions	143227737+309190
edcs.belgica-germania-superior	la	2264		Inscriptions of Belgica, Germania superior	EDCS, 3457 inscriptions	81790866+2264271
edcs.belgica-germania-superior-2	la	2264		Inscriptions of Belgica, Germania superior	EDCS, 3457 inscriptions	151340255+2264271
edcs.britannia	la	12393		Inscriptions of Britannia	EDCS, 19192 inscriptions	84055137+12393223
edcs.bruttium-et-lucania	la	2927		Inscriptions of Bruttium et Lucania / Regio III	EDCS, 2406 inscriptions	96448360+2926628
edcs.cappadocia	la	625		Inscriptions of Cappadocia	EDCS, 523 inscriptions	99374988+624613
edcs.cilicia	la	260		Inscriptions of Cilicia	EDCS, 179 inscriptions	99999601+259846
edcs.corsica	la	198		Inscriptions of Corsica	EDCS, 232 inscriptions	100259447+197552
edcs.creta-et-cyrenaica	la	654		Inscriptions of Creta et Cyrenaica	EDCS, 349 inscriptions	100456999+653999
edcs.cyprus	la	148		Inscriptions of Cyprus	EDCS, 114 inscriptions	101110998+147911
edcs.dacia	la	6809		Inscriptions of Dacia	EDCS, 7501 inscriptions	101258909+6808827
edcs.dalmatia	la	9453		Inscriptions of Dalmatia	EDCS, 10144 inscriptions	108067736+9453442
edcs.etruria	la	8857		Inscriptions of Etruria / Regio VII	EDCS, 11050 inscriptions	117521178+8856792
edcs.galatia	la	1468		Inscriptions of Galatia	EDCS, 933 inscriptions	126377970+1467912
edcs.gallia-narbonensis	la	15382		Inscriptions of Gallia Narbonensis	EDCS, 22693 inscriptions	127845882+15381855
edcs.germania-inferior	la	7803		Inscriptions of Germania inferior	EDCS, 11638 inscriptions	143536927+7803328
edcs.germania-superior	la	14694		Inscriptions of Germania superior	EDCS, 21609 inscriptions	153604526+14693672
edcs.hispania-citerior	la	17853		Inscriptions of Hispania citerior	EDCS, 23161 inscriptions	168298198+17852807
edcs.italia	la	77		Inscriptions of Italia	EDCS, 88 inscriptions	186151005+76643
edcs.latium-et-campania	la	40008		Inscriptions of Latium et Campania / Regio I	EDCS, 45162 inscriptions	186227648+40008077
edcs.liguria	la	1814		Inscriptions of Liguria / Regio IX	EDCS, 1821 inscriptions	226235725+1814159
edcs.lugudunensis	la	9465		Inscriptions of Lugudunensis	EDCS, 15036 inscriptions	228049884+9465277
edcs.lusitania	la	6898		Inscriptions of Lusitania	EDCS, 8118 inscriptions	237515161+6897971
edcs.lycia-et-pamphylia	la	646		Inscriptions of Lycia et Pamphylia	EDCS, 361 inscriptions	244413132+645753
edcs.macedonia	la	2896		Inscriptions of Macedonia	EDCS, 2168 inscriptions	245058885+2896107
edcs.mauretania-caesariensis	la	5661		Inscriptions of Mauretania Caesariensis	EDCS, 5544 inscriptions	247954992+5660611
edcs.mauretania-tingitana	la	1205		Inscriptions of Mauretania Tingitana	EDCS, 1237 inscriptions	253615603+1205490
edcs.mesopotamia	la	28		Inscriptions of Mesopotamia	EDCS, 13 inscriptions	254821093+28092
edcs.moesia-inferior	la	6163		Inscriptions of Moesia inferior	EDCS, 4713 inscriptions	254849185+6163304
edcs.moesia-inferior-moesia-superior	la	5		Inscriptions of Moesia inferior, Moesia superior	EDCS, 2 inscriptions	261012489+5046
edcs.moesia-superior	la	2252		Inscriptions of Moesia superior	EDCS, 1844 inscriptions	261017535+2252149
edcs.noricum	la	4346		Inscriptions of Noricum	EDCS, 4453 inscriptions	263269684+4346193
edcs.numidia	la	15503		Inscriptions of Numidia	EDCS, 17232 inscriptions	267615877+15503388
edcs.palaestina	la	653		Inscriptions of Palaestina	EDCS, 801 inscriptions	283119265+652613
edcs.pannonia-inferior	la	4824		Inscriptions of Pannonia inferior	EDCS, 4376 inscriptions	283771878+4823903
edcs.pannonia-inferior-pannonia-superior	la	19		Inscriptions of Pannonia inferior, Pannonia superior	EDCS, 20 inscriptions	288595781+19158
edcs.pannonia-superior	la	7316		Inscriptions of Pannonia superior	EDCS, 7237 inscriptions	288614939+7315898
edcs.picenum	la	2379		Inscriptions of Picenum / Regio V	EDCS, 2491 inscriptions	295930837+2379252
edcs.pontus-et-bithynia	la	953		Inscriptions of Pontus et Bithynia	EDCS, 546 inscriptions	298310089+953173
edcs.provincia-incerta	la	7144		Inscriptions of Provincia incerta	EDCS, 7455 inscriptions	299263262+7143805
edcs.raetia	la	2619		Inscriptions of Raetia	EDCS, 3262 inscriptions	306407067+2618753
edcs.regnum-bospori	la	168		Inscriptions of Regnum Bospori	EDCS, 146 inscriptions	309025820+168010
edcs.roma	la	112358		Inscriptions of Roma	EDCS, 121470 inscriptions	309193830+112358252
edcs.samnium	la	7049		Inscriptions of Samnium / Regio IV	EDCS, 6683 inscriptions	421552082+7049190
edcs.sardinia	la	2783		Inscriptions of Sardinia	EDCS, 2879 inscriptions	428601272+2783477
edcs.sicilia	la	5903		Inscriptions of Sicilia	EDCS, 6110 inscriptions	431384749+5902833
edcs.syria	la	1859		Inscriptions of Syria	EDCS, 1626 inscriptions	437287582+1859097
edcs.thracia	la	1442		Inscriptions of Thracia	EDCS, 695 inscriptions	439146679+1441580
edcs.transpadana	la	4872		Inscriptions of Transpadana / Regio XI	EDCS, 4776 inscriptions	440588259+4872443
edcs.umbria	la	5323		Inscriptions of Umbria / Regio VI	EDCS, 5479 inscriptions	445460702+5323468
edcs.venetia-et-histria	la	14739		Inscriptions of Venetia et Histria / Regio X	EDCS, 16355 inscriptions	450784170+14739488
''';
