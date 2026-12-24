// Made by tool/generate_works.py. Do not change by hand.

const rows = r'''
syriac.1	syc	42	Aphrahat	Demonstration 1: On Faith	The Demonstrations, Digital Syriac Corpus	1
syriac.2	syc	48	Aphrahat	Demonstration 2: On Love	The Demonstrations, Digital Syriac Corpus	2
syriac.3	syc	39	Aphrahat	Demonstration 3: On Fasting	The Demonstrations, Digital Syriac Corpus	3
syriac.4	syc	46	Aphrahat	Demonstration 4: On Prayer	The Demonstrations, Digital Syriac Corpus	4
syriac.5	syc	55	Aphrahat	Demonstration 5: On Wars	The Demonstrations, Digital Syriac Corpus	5
syriac.6	syc	67	Aphrahat	Demonstration 6: On the Bnay Qyama	The Demonstrations, Digital Syriac Corpus	6
syriac.7	syc	47	Aphrahat	Demonstration 7: On Penitents	The Demonstrations, Digital Syriac Corpus	7
syriac.8	syc	46	Aphrahat	Demonstration 8: On the Resurrection of the Dead	The Demonstrations, Digital Syriac Corpus	8
syriac.9	syc	36	Aphrahat	Demonstration 9: On Humility	The Demonstrations, Digital Syriac Corpus	9
syriac.10	syc	26	Aphrahat	Demonstration 10: On Shepherds	The Demonstrations, Digital Syriac Corpus	10
syriac.11	syc	38	Aphrahat	Demonstration 11: On Circumcision	The Demonstrations, Digital Syriac Corpus	11
syriac.12	syc	36	Aphrahat	Demonstration 12: On Passover	The Demonstrations, Digital Syriac Corpus	12
syriac.13	syc	34	Aphrahat	Demonstration 13: On the Sabbath	The Demonstrations, Digital Syriac Corpus	13
syriac.14	syc	130	Aphrahat	Demonstration 14: A Petition	The Demonstrations, Digital Syriac Corpus	14
syriac.15	syc	34	Aphrahat	Demonstration 15: On the Distinction between Foods	The Demonstrations, Digital Syriac Corpus	15
syriac.16	syc	28	Aphrahat	Demonstration 16: On the Peoples, who have replaced the People	The Demonstrations, Digital Syriac Corpus	16
syriac.17	syc	31	Aphrahat	Demonstration 17: On the Messiah, that he is the Son of God	The Demonstrations, Digital Syriac Corpus	17
syriac.18	syc	29	Aphrahat	Demonstration 18: Against the Jews, On Virginity and Holiness	The Demonstrations, Digital Syriac Corpus	18
syriac.19	syc	45	Aphrahat	Demonstration 19: A Letter against the Jews, because they say that they will be gathered together	The Demonstrations, Digital Syriac Corpus	19
syriac.20	syc	38	Aphrahat	Demonstration 20: On Care for the Poor	The Demonstrations, Digital Syriac Corpus	20
syriac.21	syc	54	Aphrahat	Demonstration 21: On Persecution	The Demonstrations, Digital Syriac Corpus	21
syriac.22	syc	56	Aphrahat	Demonstration 22: On Death and the Last Times	The Demonstrations, Digital Syriac Corpus	22
syriac.23	syc	128	Aphrahat	Demonstration 23: On the Grapecluster	The Demonstrations, Digital Syriac Corpus	23
syriac.24	syc	9	Aphrahat	Prefatory Letter	The Demonstrations, Digital Syriac Corpus	24
syriac.26	syc	59	Jacob of Serugh	On Joseph (Memra 1)	Memre on Joseph, Digital Syriac Corpus	26
syriac.27	syc	120	Narsai	On the Divine Revelations to Abraham	The Homilies of Mar Narsai, Digital Syriac Corpus	27
syriac.28	syc	126	Narsai	On the Divine Revelations to the Patriarchs and the Prophets	The Homilies of Mar Narsai, Digital Syriac Corpus	28
syriac.29	syc	54	Narsai	On the Revelations to Abraham	The Homilies of Mar Narsai, Digital Syriac Corpus	29
syriac.30	syc	69	Narsai	On the Birth of Our Lord	The Homilies of Mar Narsai, Digital Syriac Corpus	30
syriac.31	syc	76	Narsai	On the Virgin Mary	The Homilies of Mar Narsai, Digital Syriac Corpus	31
syriac.32	syc	72	Narsai	On Epiphany	The Homilies of Mar Narsai, Digital Syriac Corpus	32
syriac.33	syc	77	Narsai	On John the Baptist	The Homilies of Mar Narsai, Digital Syriac Corpus	33
syriac.34	syc	95	Narsai	On Peter and Paul	The Homilies of Mar Narsai, Digital Syriac Corpus	34
syriac.35	syc	59	Narsai	On the Four Evangelists	The Homilies of Mar Narsai, Digital Syriac Corpus	35
syriac.36	syc	45	Narsai	On Stephen	The Homilies of Mar Narsai, Digital Syriac Corpus	36
syriac.37	syc	104	Narsai	On the Three Doctors	The Homilies of Mar Narsai, Digital Syriac Corpus	37
syriac.38	syc	82	Narsai	On the Iniquity of the World	The Homilies of Mar Narsai, Digital Syriac Corpus	38
syriac.39	syc	76	Narsai	On Supplication	The Homilies of Mar Narsai, Digital Syriac Corpus	39
syriac.40	syc	71	Narsai	On Jonah	The Homilies of Mar Narsai, Digital Syriac Corpus	40
syriac.41	syc	96	Narsai	On Reproof	The Homilies of Mar Narsai, Digital Syriac Corpus	41
syriac.42	syc	58	Narsai	On Human Nature	The Homilies of Mar Narsai, Digital Syriac Corpus	42
syriac.43	syc	42	Narsai	For Any Saints Day	The Homilies of Mar Narsai, Digital Syriac Corpus	43
syriac.44	syc	70	Narsai	On the Departed and the Resurrection	The Homilies of Mar Narsai, Digital Syriac Corpus	44
syriac.45	syc	66	Narsai	On Works	The Homilies of Mar Narsai, Digital Syriac Corpus	45
syriac.46	syc	63	Narsai	On Lent I	The Homilies of Mar Narsai, Digital Syriac Corpus	46
syriac.47	syc	73	Narsai	On the Temptation of Christ	The Homilies of Mar Narsai, Digital Syriac Corpus	47
syriac.48	syc	76	Narsai	On the Temptation of Christ	The Homilies of Mar Narsai, Digital Syriac Corpus	48
syriac.49	syc	63	Narsai	On Lent III	The Homilies of Mar Narsai, Digital Syriac Corpus	49
syriac.50	syc	68	Narsai	On Lent IV	The Homilies of Mar Narsai, Digital Syriac Corpus	50
syriac.51	syc	64	Narsai	On Reproof	The Homilies of Mar Narsai, Digital Syriac Corpus	51
syriac.52	syc	112	Narsai	On Lent V	The Homilies of Mar Narsai, Digital Syriac Corpus	52
syriac.53	syc	60	Narsai	On the Parable of the Ten Virgins	The Homilies of Mar Narsai, Digital Syriac Corpus	53
syriac.54	syc	66	Narsai	On the Raising of Lazarus	The Homilies of Mar Narsai, Digital Syriac Corpus	54
syriac.55	syc	41	Narsai	On Palm Sunday	The Homilies of Mar Narsai, Digital Syriac Corpus	55
syriac.56	syc	52	Narsai	On Palm Sunday	The Homilies of Mar Narsai, Digital Syriac Corpus	56
syriac.57	syc	65		Text 57	Chronicle of Edessa - ܬܫ̈ܥܝܬܐ ܕܣܘܥܪ̈ܢܐ, Digital Syriac Corpus	57
syriac.58	syc	64	Narsai	Against the Jews	The Homilies of Mar Narsai, Digital Syriac Corpus	58
syriac.59	syc	55	Narsai	On the Canaanite Woman	The Homilies of Mar Narsai, Digital Syriac Corpus	59
syriac.60	syc	60	Narsai	On the Prodigal Son	The Homilies of Mar Narsai, Digital Syriac Corpus	60
syriac.61	syc	78	Narsai	On Holy Week	The Homilies of Mar Narsai, Digital Syriac Corpus	61
syriac.62	syc	123	Narsai	On the Mysteries	The Homilies of Mar Narsai, Digital Syriac Corpus	62
syriac.63	syc	72	Narsai	On the Passion	The Homilies of Mar Narsai, Digital Syriac Corpus	63
syriac.64	syc	62	Narsai	On the Repentant Thief	The Homilies of Mar Narsai, Digital Syriac Corpus	64
syriac.65	syc	72	Narsai	On Mysteries and Baptism	The Homilies of Mar Narsai, Digital Syriac Corpus	65
syriac.66	syc	59	Narsai	On Baptism	The Homilies of Mar Narsai, Digital Syriac Corpus	66
syriac.67	syc	55	Narsai	On the Resurrection	The Homilies of Mar Narsai, Digital Syriac Corpus	67
syriac.68	syc	83	Narsai	On the Confessors	The Homilies of Mar Narsai, Digital Syriac Corpus	68
syriac.69	syc	48	Narsai	On the Martyrs	The Homilies of Mar Narsai, Digital Syriac Corpus	69
syriac.70	syc	29	Narsai	On the Martyrs	The Homilies of Mar Narsai, Digital Syriac Corpus	70
syriac.71	syc	80	Narsai	On the New Creation	The Homilies of Mar Narsai, Digital Syriac Corpus	71
syriac.72	syc	53	Narsai	On the Ascension	The Homilies of Mar Narsai, Digital Syriac Corpus	72
syriac.73	syc	60	Narsai	On Pentecost	The Homilies of Mar Narsai, Digital Syriac Corpus	73
syriac.74	syc	65	Narsai	On the Workers in the Vineyard	The Homilies of Mar Narsai, Digital Syriac Corpus	74
syriac.75	syc	74	Narsai	On the Rich Man and Lazarus	The Homilies of Mar Narsai, Digital Syriac Corpus	75
syriac.76	syc	80	Narsai	On Creation of Adam and Eve	The Homilies of Mar Narsai, Digital Syriac Corpus	76
syriac.77	syc	56	Narsai	On Humility	The Homilies of Mar Narsai, Digital Syriac Corpus	77
syriac.78	syc	91	Narsai	On the Antichrist	The Homilies of Mar Narsai, Digital Syriac Corpus	78
syriac.79	syc	122	Narsai	On the Second Coming	The Homilies of Mar Narsai, Digital Syriac Corpus	79
syriac.80	syc	60	Narsai	On the Wheat and the Tares	The Homilies of Mar Narsai, Digital Syriac Corpus	80
syriac.81	syc	81	Narsai	On the Finding of the Holy Cross	The Homilies of Mar Narsai, Digital Syriac Corpus	81
syriac.82	syc	51	Narsai	On the Bronze Serpent	The Homilies of Mar Narsai, Digital Syriac Corpus	82
syriac.83	syc	64	Narsai	On the Incarnation of Christ	The Homilies of Mar Narsai, Digital Syriac Corpus	83
syriac.84	syc	50	Narsai	On the Tabernacle	The Homilies of Mar Narsai, Digital Syriac Corpus	84
syriac.85	syc	63	Narsai	On Isaiah's Vision	The Homilies of Mar Narsai, Digital Syriac Corpus	85
syriac.86	syc	58	Narsai	On the Church and the Priesthood	The Homilies of Mar Narsai, Digital Syriac Corpus	86
syriac.87	syc	54	Narsai	On the Dedication of the Church	The Homilies of Mar Narsai, Digital Syriac Corpus	87
syriac.88	syc	60	Narsai	On Creation II	The Homilies of Mar Narsai, Digital Syriac Corpus	88
syriac.89	syc	72	Narsai	On Creation III	The Homilies of Mar Narsai, Digital Syriac Corpus	89
syriac.90	syc	66	Narsai	On Creation I	The Homilies of Mar Narsai, Digital Syriac Corpus	90
syriac.91	syc	73	Narsai	On Creation V	The Homilies of Mar Narsai, Digital Syriac Corpus	91
syriac.92	syc	74	Narsai	On Creation VI	The Homilies of Mar Narsai, Digital Syriac Corpus	92
syriac.93	syc	77	Narsai	On the Soul	The Homilies of Mar Narsai, Digital Syriac Corpus	93
syriac.94	syc	55	Narsai	On the Blessing of Noah	The Homilies of Mar Narsai, Digital Syriac Corpus	94
syriac.95	syc	63	Narsai	On the Tower of Babel	The Homilies of Mar Narsai, Digital Syriac Corpus	95
syriac.96	syc	53	Narsai	On Job	The Homilies of Mar Narsai, Digital Syriac Corpus	96
syriac.97	syc	109	Narsai	On Joseph	The Homilies of Mar Narsai, Digital Syriac Corpus	97
syriac.98	syc	82	Narsai	On the Flood	The Homilies of Mar Narsai, Digital Syriac Corpus	98
syriac.99	syc	70	Narsai	On the Miracles of Moses	The Homilies of Mar Narsai, Digital Syriac Corpus	99
syriac.100	syc	295	Matthew the Evangelist	Gospel of Matthew	The Four Gospels (Peshitta Version), Digital Syriac Corpus	100
syriac.101	syc	57	Narsai	On Samson	The Homilies of Mar Narsai, Digital Syriac Corpus	101
syriac.102	syc	68	Narsai	On David and Saul	The Homilies of Mar Narsai, Digital Syriac Corpus	102
syriac.103	syc	49	Narsai	On Solomon	The Homilies of Mar Narsai, Digital Syriac Corpus	103
syriac.104	syc	69	Narsai	On Enoch and Elijah	The Homilies of Mar Narsai, Digital Syriac Corpus	104
syriac.105	syc	67	Narsai	On the Three Children	The Homilies of Mar Narsai, Digital Syriac Corpus	105
syriac.106	syc	58	Narsai	On Reproof of the Clergy	The Homilies of Mar Narsai, Digital Syriac Corpus	106
syriac.107	syc	64	Narsai	On Reproof	The Homilies of Mar Narsai, Digital Syriac Corpus	107
syriac.108	syc	63	Narsai	On th Reproof of Women	The Homilies of Mar Narsai, Digital Syriac Corpus	108
syriac.109	syc	52	Narsai	On John 1:14	The Homilies of Mar Narsai, Digital Syriac Corpus	109
syriac.110	syc	49	Jacob of Serugh	On Joseph (Memra 2)	Memre on Joseph, Digital Syriac Corpus	110
syriac.111	syc	49	Jacob of Serugh	On Joseph (Memra 3)	Memre on Joseph, Digital Syriac Corpus	111
syriac.112	syc	51	Jacob of Serugh	On Joseph (Memra 4)	Memre on Joseph, Digital Syriac Corpus	112
syriac.113	syc	49	Jacob of Serugh	On Joseph (Memra 5)	Memre on Joseph, Digital Syriac Corpus	113
syriac.114	syc	49	Jacob of Serugh	On Joseph (Memra 6)	Memre on Joseph, Digital Syriac Corpus	114
syriac.115	syc	43	Jacob of Serugh	On Joseph (Memra 7)	Memre on Joseph, Digital Syriac Corpus	115
syriac.116	syc	22	Jacob of Serugh	On Joseph (Memra 8)	Memre on Joseph, Digital Syriac Corpus	116
syriac.117	syc	114	Jacob of Serugh	On Joseph (Memra 9)	Memre on Joseph, Digital Syriac Corpus	117
syriac.118	syc	57	Jacob of Serugh	On Joseph (Memra 10)	Memre on Joseph, Digital Syriac Corpus	118
syriac.119	syc	196	Mark the Evangelist	Gospel of Mark	The Four Gospels (Peshitta Version), Digital Syriac Corpus	119
syriac.120	syc	332	Luke the Evangelist	Gospel of Luke	The Four Gospels (Peshitta Version), Digital Syriac Corpus	120
syriac.121	syc	258	John the Evangelist	Gospel of John	The Four Gospels (Peshitta Version), Digital Syriac Corpus	121
syriac.122	syc	336	Luke the Evangelist	Acts of the Apostles	Acts and the Catholic Epistles (Peshitta Version), Digital Syriac Corpus	122
syriac.123	syc	136	Paul the Apostle	Romans (Peshitta Version)	Epistles of Paul (Peshitta Version), Digital Syriac Corpus	123
syriac.124	syc	135	Paul the Apostle	1 Corinthians (Peshitta Version)	Epistles of Paul (Peshitta Version), Digital Syriac Corpus	124
syriac.126	syc	90	Paul the Apostle	2 Corinthians (Peshitta Version)	Epistles of Paul (Peshitta Version), Digital Syriac Corpus	126
syriac.127	syc	50	Paul the Apostle	Galatians (Peshitta Version)	Epistles of Paul (Peshitta Version), Digital Syriac Corpus	127
syriac.128	syc	50	Paul the Apostle	Ephesians (Peshitta Version)	Epistles of Paul (Peshitta Version), Digital Syriac Corpus	128
syriac.129	syc	38	Paul the Apostle	Philippians (Peshitta Version)	Epistles of Paul (Peshitta Version), Digital Syriac Corpus	129
syriac.130	syc	35	Paul the Apostle	Colossians (Peshitta Version)	Epistles of Paul (Peshitta Version), Digital Syriac Corpus	130
syriac.131	syc	34	Paul the Apostle	1 Thessalonians (Peshitta Version)	Epistles of Paul (Peshitta Version), Digital Syriac Corpus	131
syriac.132	syc	22	Paul the Apostle	2 Thessalonians (Peshitta Version)	Epistles of Paul (Peshitta Version), Digital Syriac Corpus	132
syriac.133	syc	43	Paul the Apostle	1 Timothy (Peshitta Version)	Epistles of Paul (Peshitta Version), Digital Syriac Corpus	133
syriac.134	syc	32	Paul the Apostle	2 Timothy (Peshitta Version)	Epistles of Paul (Peshitta Version), Digital Syriac Corpus	134
syriac.135	syc	23	Paul the Apostle	Titus (Peshitta Version)	Epistles of Paul (Peshitta Version), Digital Syriac Corpus	135
syriac.136	syc	14	Paul the Apostle	Philemon (Peshitta Version)	Epistles of Paul (Peshitta Version), Digital Syriac Corpus	136
syriac.137	syc	102		Hebrews (Peshitta Version)	Epistles of Paul (Peshitta Version), Digital Syriac Corpus	137
syriac.138	syc	40	James the Apostle	James (Peshitta Version)	Catholic Epistles (Peshitta Version), Digital Syriac Corpus	138
syriac.139	syc	43	Peter the Apostle	1 Peter (Peshitta Version)	Catholic Epistles (Peshitta Version), Digital Syriac Corpus	139
syriac.140	syc	31	Peter the Apostle	2 Peter (Peshitta Version)	The remaining Apostolic Epistles (Peshitta Version), Digital Syriac Corpus	140
syriac.141	syc	40	John the Apostle	1 John (Peshitta Version)	Catholic Epistles (Peshitta Version), Digital Syriac Corpus	141
syriac.142	syc	12	John the Apostle	2 John (Peshitta Version)	The remaining Apostolic Epistles (Peshitta Version), Digital Syriac Corpus	142
syriac.143	syc	12	John the Apostle	3 John (Peshitta Version)	The remaining Apostolic Epistles (Peshitta Version), Digital Syriac Corpus	143
syriac.144	syc	17	Jude the Apostle	Jude (Peshitta Version)	The Apostolic Epistles (Peshitta Version), Digital Syriac Corpus	144
syriac.145	syc	147	John the Apostle	Revelation (Peshitta Version)	The Peshitta New Testament, Digital Syriac Corpus	145
syriac.146	syc	10		Odes of Solomon: Ode 3	The Odes of Solomon, Digital Syriac Corpus	146
syriac.147	syc	11		Odes of Solomon: Ode 4	The Odes of Solomon, Digital Syriac Corpus	147
syriac.148	syc	10		Odes of Solomon: Ode 5	The Odes of Solomon, Digital Syriac Corpus	148
syriac.149	syc	12		Odes of Solomon: Ode 6	The Odes of Solomon, Digital Syriac Corpus	149
syriac.150	syc	14		Odes of Solomon: Ode 7	The Odes of Solomon, Digital Syriac Corpus	150
syriac.151	syc	13		Odes of Solomon: Ode 8	The Odes of Solomon, Digital Syriac Corpus	151
syriac.152	syc	10		Odes of Solomon: Ode 9	The Odes of Solomon, Digital Syriac Corpus	152
syriac.153	syc	9		Odes of Solomon: Ode 10	The Odes of Solomon, Digital Syriac Corpus	153
syriac.154	syc	13		Odes of Solomon: Ode 11	The Odes of Solomon, Digital Syriac Corpus	154
syriac.155	syc	11		Odes of Solomon: Ode 12	The Odes of Solomon, Digital Syriac Corpus	155
syriac.156	syc	8		Odes of Solomon: Ode 13	The Odes of Solomon, Digital Syriac Corpus	156
syriac.157	syc	9		Odes of Solomon: Ode 14	The Odes of Solomon, Digital Syriac Corpus	157
syriac.158	syc	10		Odes of Solomon: Ode 15	The Odes of Solomon, Digital Syriac Corpus	158
syriac.159	syc	12		Odes of Solomon: Ode 16	The Odes of Solomon, Digital Syriac Corpus	159
syriac.160	syc	11		Odes of Solomon: Ode 17	The Odes of Solomon, Digital Syriac Corpus	160
syriac.161	syc	11		Odes of Solomon: Ode 18	The Odes of Solomon, Digital Syriac Corpus	161
syriac.162	syc	10		Odes of Solomon: Ode 19	The Odes of Solomon, Digital Syriac Corpus	162
syriac.163	syc	10		Odes of Solomon: Ode 20	The Odes of Solomon, Digital Syriac Corpus	163
syriac.164	syc	9		Odes of Solomon: Ode 21	The Odes of Solomon, Digital Syriac Corpus	164
syriac.165	syc	10		Odes of Solomon: Ode 22	The Odes of Solomon, Digital Syriac Corpus	165
syriac.166	syc	13		Odes of Solomon: Ode 23	The Odes of Solomon, Digital Syriac Corpus	166
syriac.167	syc	11		Odes of Solomon: Ode 24	The Odes of Solomon, Digital Syriac Corpus	167
syriac.168	syc	10		Odes of Solomon: Ode 25	The Odes of Solomon, Digital Syriac Corpus	168
syriac.169	syc	10		Odes of Solomon: Ode 26	The Odes of Solomon, Digital Syriac Corpus	169
syriac.170	syc	7		Odes of Solomon: Ode 27	The Odes of Solomon, Digital Syriac Corpus	170
syriac.171	syc	13		Odes of Solomon: Ode 28	The Odes of Solomon, Digital Syriac Corpus	171
syriac.172	syc	10		Odes of Solomon: Ode 29	The Odes of Solomon, Digital Syriac Corpus	172
syriac.173	syc	9		Odes of Solomon: Ode 30	The Odes of Solomon, Digital Syriac Corpus	173
syriac.174	syc	11		Odes of Solomon: Ode 31	The Odes of Solomon, Digital Syriac Corpus	174
syriac.175	syc	8		Odes of Solomon: Ode 32	The Odes of Solomon, Digital Syriac Corpus	175
syriac.176	syc	11		Odes of Solomon: Ode 33	The Odes of Solomon, Digital Syriac Corpus	176
syriac.177	syc	8		Odes of Solomon: Ode 34	The Odes of Solomon, Digital Syriac Corpus	177
syriac.178	syc	9		Odes of Solomon: Ode 35	The Odes of Solomon, Digital Syriac Corpus	178
syriac.179	syc	9		Odes of Solomon: Ode 36	The Odes of Solomon, Digital Syriac Corpus	179
syriac.180	syc	8		Odes of Solomon: Ode 37	The Odes of Solomon, Digital Syriac Corpus	180
syriac.181	syc	13		Odes of Solomon: Ode 38	The Odes of Solomon, Digital Syriac Corpus	181
syriac.182	syc	11		Odes of Solomon: Ode 39	The Odes of Solomon, Digital Syriac Corpus	182
syriac.183	syc	9		Odes of Solomon: Ode 40	The Odes of Solomon, Digital Syriac Corpus	183
syriac.184	syc	11		Odes of Solomon: Ode 41	The Odes of Solomon, Digital Syriac Corpus	184
syriac.185	syc	13		Odes of Solomon: Ode 42	The Odes of Solomon, Digital Syriac Corpus	185
syriac.186	syc	79	Bardaisan	Book of the Laws of the Countries: Dialogue on Fate of Bardaisan of Edessa	Book of the Laws of the Countries - ܟܬܒܐ ܕܢܡ̈ܘܣܐ ܕܐܬܪ̈ܘܬܐ, Digital Syriac Corpus	186
syriac.187	syc	188	Abraham of Nathpar	On the Solitaries	Digital Syriac Corpus	187
syriac.188	syc	22		Memra 1	The Book of Steps, Digital Syriac Corpus	188
syriac.189	syc	27		Memra 2: About Those Who Want to Become Perfect	The Book of Steps, Digital Syriac Corpus	189
syriac.190	syc	49		Memra 3: The Physical And the Spiritual Ministry	The Book of Steps, Digital Syriac Corpus	190
syriac.191	syc	23		Memra 4: On the Vegetables for the Sick	The Book of Steps, Digital Syriac Corpus	191
syriac.192	syc	48		Memra 5: On the Milk of the Children	The Book of Steps, Digital Syriac Corpus	192
syriac.193	syc	13		Memra 6: On Those Who Are Made Perfect and Continue to Grow	The Book of Steps, Digital Syriac Corpus	193
syriac.194	syc	53		Memra 7: On the Commandments of the Upright	The Book of Steps, Digital Syriac Corpus	194
syriac.195	syc	19		Memra 8: On One Who Gives All He Has to Feed the Poor	The Book of Steps, Digital Syriac Corpus	195
syriac.196	syc	59		Memra 9: On Uprightness and the Love of the Upright and the Prophets	The Book of Steps, Digital Syriac Corpus	196
syriac.197	syc	30		Memra 10	The Book of Steps, Digital Syriac Corpus	197
syriac.198	syc	21		Memra 11	The Book of Steps, Digital Syriac Corpus	198
syriac.199	syc	30		Memra 12: On the Hidden and Public Ministry of the Church	The Book of Steps, Digital Syriac Corpus	199
syriac.200	syc	27		Memra 13: By the Same Author on the Ways of the Upright	The Book of Steps, Digital Syriac Corpus	200
syriac.201	syc	18		Memra 14: On the Upright and the Perfect	The Book of Steps, Digital Syriac Corpus	201
syriac.202	syc	63		Memra 15: On Adam's Marital Desire	The Book of Steps, Digital Syriac Corpus	202
syriac.203	syc	35		Memra 16: On How a Person May Surpass the Major Commandments	The Book of Steps, Digital Syriac Corpus	203
syriac.204	syc	25		Memra 17: On the Sufferings of Our Lord Who Became Through Them an Example for Us	The Book of Steps, Digital Syriac Corpus	204
syriac.205	syc	21		Memra 18: On the Tears of Prayer	The Book of Steps, Digital Syriac Corpus	205
syriac.206	syc	95		Memra 19: On the Discernment of the Way of Perfection	The Book of Steps, Digital Syriac Corpus	206
syriac.207	syc	62		Memra 20: On the Difficult Steps that are on the Road of the City of Our Lord	The Book of Steps, Digital Syriac Corpus	207
syriac.208	syc	65		Memra 21: On the Tree of Adam	The Book of Steps, Digital Syriac Corpus	208
syriac.209	syc	69		Memra 22: On the Judgments That Do Not Save Those Who Observe Them	The Book of Steps, Digital Syriac Corpus	209
syriac.210	syc	31		Memra 23: On Satan and Pharoah and the Israelites	The Book of Steps, Digital Syriac Corpus	210
syriac.211	syc	28		Memra 24: On Repentance	The Book of Steps, Digital Syriac Corpus	211
syriac.212	syc	32		Memra 25: On the Voice of God and of Satan	The Book of Steps, Digital Syriac Corpus	212
syriac.213	syc	17		Memra 26: On the Second Law That the Lord Established From Adam	The Book of Steps, Digital Syriac Corpus	213
syriac.214	syc	24		Memra 27: About the History of the Thief Who is Saved	The Book of Steps, Digital Syriac Corpus	214
syriac.215	syc	29		Memra 28: On the Fact That the Human Soul is Not Identical With the Blood	The Book of Steps, Digital Syriac Corpus	215
syriac.216	syc	59		Memra 29: On the Discipline of the Body	The Book of Steps, Digital Syriac Corpus	216
syriac.217	syc	83		Memra 30: On the Commandments of Faith and the Love of the Solitaries	The Book of Steps, Digital Syriac Corpus	217
syriac.218	syc	16		Book of Steps Preface	The Book of Steps, Digital Syriac Corpus	218
syriac.219	syc	161	(Ps.-)Clement of Rome	Pseudo-Clementine Recognitions: Recognition 1	The Pseudo-Clementine Recognitions and Homilies, Digital Syriac Corpus	219
syriac.220	syc	161	(Ps.-)Clement of Rome	Pseudo-Clementine Recognitions: Recognition 2	The Pseudo-Clementine Recognitions and Homilies, Digital Syriac Corpus	220
syriac.221	syc	181	(Ps.-)Clement of Rome	Pseudo-Clementine Recognitions: Recognition 3	The Pseudo-Clementine Recognitions and Homilies, Digital Syriac Corpus	221
syriac.222	syc	8	(Ps.-)Clement of Rome	Pseudo-Clementine Recognitions: Recognition 4	The Pseudo-Clementine Recognitions and Homilies, Digital Syriac Corpus	222
syriac.223	syc	39	(Ps.-)Clement of Rome	Pseudo-Clementine Homilies: Homily 10	The Pseudo-Clementine Recognitions and Homilies, Digital Syriac Corpus	223
syriac.224	syc	60	(Ps.-)Clement of Rome	Pseudo-Clementine Homilies: Homily 11	The Pseudo-Clementine Recognitions and Homilies, Digital Syriac Corpus	224
syriac.225	syc	37	(Ps.-)Clement of Rome	Pseudo-Clementine Homilies: Homily 12	The Pseudo-Clementine Recognitions and Homilies, Digital Syriac Corpus	225
syriac.226	syc	34	(Ps.-)Clement of Rome	Pseudo-Clementine Homilies: Homily 13	The Pseudo-Clementine Recognitions and Homilies, Digital Syriac Corpus	226
syriac.227	syc	26	(Ps.-)Clement of Rome	Pseudo-Clementine Homilies: Homily 14	The Pseudo-Clementine Recognitions and Homilies, Digital Syriac Corpus	227
syriac.228	syc	342	Dionysius bar Salibi	Literal Commentary on Genesis	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	228
syriac.229	syc	200	Dionysius bar Salibi	Literal Commentary on Exodus	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	229
syriac.230	syc	101	Dionysius bar Salibi	Literal Commentary on Leviticus	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	230
syriac.231	syc	169	Dionysius bar Salibi	Literal Commentary on Numbers	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	231
syriac.232	syc	132	Dionysius bar Salibi	Literal Commentary on Deuteronomy	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	232
syriac.233	syc	154	Dionysius bar Salibi	Literal Commentary on Job	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	233
syriac.234	syc	20	Dionysius bar Salibi	Literal Commentary on Joshua	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	234
syriac.235	syc	21	Dionysius bar Salibi	Literal Commentary on Judges	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	235
syriac.236	syc	32	Dionysius bar Salibi	Literal Commentary on Samuel	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	236
syriac.237	syc	47	Dionysius bar Salibi	Literal Commentary on Kings	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	237
syriac.238	syc	264	Dionysius bar Salibi	Literal Commentary on the Psalms	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	238
syriac.239	syc	137	Dionysius bar Salibi	Literal Commentary on Proverbs	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	239
syriac.240	syc	118	Dionysius bar Salibi	Literal Commentary on Ecclesiastes	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	240
syriac.241	syc	22	Dionysius bar Salibi	Literal Commentary on the Song of Songs	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	241
syriac.242	syc	251	Dionysius bar Salibi	Literal Commentary on Isaiah	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	242
syriac.243	syc	269	Dionysius bar Salibi	Literal and Spiritual Commentary on Jeremiah	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	243
syriac.244	syc	272	Dionysius bar Salibi	Literal Commentary on Ezekiel	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	244
syriac.245	syc	125	Dionysius bar Salibi	Literal Commentary on Daniel	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	245
syriac.246	syc	60	Dionysius bar Salibi	Literal Commentary on Hosea	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	246
syriac.247	syc	26	Dionysius bar Salibi	Literal Commentary on Joel	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	247
syriac.248	syc	50	Dionysius bar Salibi	Literal Commentary on Amos	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	248
syriac.249	syc	15	Dionysius bar Salibi	Literal Commentary on Obadiah	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	249
syriac.250	syc	18	Dionysius bar Salibi	Literal Commentary on Jonah	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	250
syriac.251	syc	45	Dionysius bar Salibi	Literal Commentary on Micah	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	251
syriac.252	syc	26	Dionysius bar Salibi	Literal Commentary on Nahum	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	252
syriac.253	syc	31	Dionysius bar Salibi	Literal Commentary on Habakkuk	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	253
syriac.254	syc	24	Dionysius bar Salibi	Literal Commentary on Zephaniah	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	254
syriac.255	syc	21	Dionysius bar Salibi	Literal Commentary on Haggai	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	255
syriac.256	syc	53	Dionysius bar Salibi	Literal Commentary on Zechariah	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	256
syriac.257	syc	19	Dionysius bar Salibi	Literal Commentary on Malachi	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	257
syriac.258	syc	118	Dionysius bar Salibi	Commentary on Ben Sira	Old Testament Commentaries of Dionysius bar Salibi, Digital Syriac Corpus	258
syriac.259	syc	20	Ephrem the Syrian	Nisibis 1	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	259
syriac.260	syc	22	Ephrem the Syrian	Nisibis 2	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	260
syriac.261	syc	16	Ephrem the Syrian	Nisibis 3	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	261
syriac.262	syc	19	Ephrem the Syrian	Nisibis 4	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	262
syriac.263	syc	18	Ephrem the Syrian	Nisibis 5	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	263
syriac.264	syc	21	Ephrem the Syrian	Nisibis 6	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	264
syriac.265	syc	12	Ephrem the Syrian	Nisibis 7	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	265
syriac.266	syc	13	Ephrem the Syrian	Nisibis 9	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	266
syriac.267	syc	15	Ephrem the Syrian	Nisibis 10	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	267
syriac.268	syc	15	Ephrem the Syrian	Nisibis 11	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	268
syriac.269	syc	10	Ephrem the Syrian	Nisibis 12	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	269
syriac.270	syc	17	Ephrem the Syrian	Nisibis 13	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	270
syriac.271	syc	20	Ephrem the Syrian	Nisibis 14	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	271
syriac.272	syc	16	Ephrem the Syrian	Nisibis 15	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	272
syriac.273	syc	17	Ephrem the Syrian	Nisibis 16	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	273
syriac.274	syc	16	Ephrem the Syrian	Nisibis 17	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	274
syriac.275	syc	16	Ephrem the Syrian	Nisibis 18	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	275
syriac.276	syc	19	Ephrem the Syrian	Nisibis 19	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	276
syriac.277	syc	12	Ephrem the Syrian	Nisibis 20	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	277
syriac.278	syc	24	Ephrem the Syrian	Nisibis 21	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	278
syriac.279	syc	7	Ephrem the Syrian	Nisibis 25	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	279
syriac.280	syc	9	Ephrem the Syrian	Nisibis 26	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	280
syriac.281	syc	15	Ephrem the Syrian	Nisibis 27	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	281
syriac.282	syc	13	Ephrem the Syrian	Nisibis 28	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	282
syriac.283	syc	25	Ephrem the Syrian	Nisibis 29	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	283
syriac.284	syc	17	Ephrem the Syrian	Nisibis 30	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	284
syriac.285	syc	24	Ephrem the Syrian	Nisibis 31	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	285
syriac.286	syc	14	Ephrem the Syrian	Nisibis 32	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	286
syriac.287	syc	13	Ephrem the Syrian	Nisibis 33	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	287
syriac.288	syc	17	Ephrem the Syrian	Nisibis 34	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	288
syriac.289	syc	28	Ephrem the Syrian	Nisibis 35	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	289
syriac.290	syc	24	Ephrem the Syrian	Nisibis 36	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	290
syriac.291	syc	18	Ephrem the Syrian	Nisibis 37	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	291
syriac.292	syc	18	Ephrem the Syrian	Nisibis 38	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	292
syriac.293	syc	29	Ephrem the Syrian	Nisibis 39	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	293
syriac.294	syc	15	Ephrem the Syrian	Nisibis 40	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	294
syriac.295	syc	23	Ephrem the Syrian	Nisibis 41	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	295
syriac.296	syc	17	Ephrem the Syrian	Nisibis 42	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	296
syriac.297	syc	31	Ephrem the Syrian	Nisibis 43	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	297
syriac.298	syc	18	Ephrem the Syrian	Nisibis 44	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	298
syriac.299	syc	21	Ephrem the Syrian	Nisibis 45	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	299
syriac.300	syc	22	Ephrem the Syrian	Nisibis 46	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	300
syriac.301	syc	19	Ephrem the Syrian	Nisibis 47	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	301
syriac.302	syc	18	Ephrem the Syrian	Nisibis 48	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	302
syriac.303	syc	22	Ephrem the Syrian	Nisibis 49	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	303
syriac.304	syc	14	Ephrem the Syrian	Nisibis 50	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	304
syriac.305	syc	19	Ephrem the Syrian	Nisibis 51	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	305
syriac.306	syc	16	Ephrem the Syrian	Nisibis 52	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	306
syriac.307	syc	16	Ephrem the Syrian	Nisibis 53	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	307
syriac.308	syc	14	Ephrem the Syrian	Nisibis 54	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	308
syriac.309	syc	18	Ephrem the Syrian	Nisibis 55	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	309
syriac.310	syc	15	Ephrem the Syrian	Nisibis 56	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	310
syriac.311	syc	18	Ephrem the Syrian	Nisibis 57	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	311
syriac.312	syc	15	Ephrem the Syrian	Nisibis 58	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	312
syriac.313	syc	13	Ephrem the Syrian	Nisibis 59	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	313
syriac.314	syc	18	Ephrem the Syrian	Nisibis 60	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	314
syriac.315	syc	17	Ephrem the Syrian	Nisibis 61	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	315
syriac.316	syc	18	Ephrem the Syrian	Nisibis 62	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	316
syriac.317	syc	14	Ephrem the Syrian	Nisibis 63	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	317
syriac.318	syc	12	Ephrem the Syrian	Nisibis 64	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	318
syriac.319	syc	15	Ephrem the Syrian	Nisibis 65	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	319
syriac.320	syc	14	Ephrem the Syrian	Nisibis 66	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	320
syriac.321	syc	14	Ephrem the Syrian	Nisibis 67	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	321
syriac.322	syc	18	Ephrem the Syrian	Nisibis 68	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	322
syriac.323	syc	18	Ephrem the Syrian	Nisibis 69	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	323
syriac.324	syc	17	Ephrem the Syrian	Nisibis 70	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	324
syriac.325	syc	19	Ephrem the Syrian	Nisibis 71	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	325
syriac.326	syc	19	Ephrem the Syrian	Nisibis 72	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	326
syriac.327	syc	14	Ephrem the Syrian	Nisibis 73	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	327
syriac.328	syc	18	Ephrem the Syrian	Nisibis 74	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	328
syriac.329	syc	18	Ephrem the Syrian	Nisibis 75	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	329
syriac.330	syc	18	Ephrem the Syrian	Nisibis 76	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	330
syriac.331	syc	16	Ephrem the Syrian	Nisibis 77	Hymns on Nisibis - ܦܰܢܩܺܝܬܳܐ ܕܡܰܕܪ̈ܳܫܶܐ ܕܰܢܨܺܝܒܺܝܢ ܕܣܺܝܡܺܝܢ ܠܛܽܘܒܳܢܳܐ ܡܳܪܝ̱ ܐܰܦܪܶܝܡ, Digital Syriac Corpus	331
syriac.332	syc	303	Thomas	Acts of Judas Thomas	The Apocryphal Acts of the Apostles - ܬܫ̈ܥܝܬܐ ܕܫ̈ܠܝܚܐ ܩܕ̈ܝܫܐ, Digital Syriac Corpus	332
syriac.333	syc	20		An Account of the Decease of Saint John, Apostle and Evangelist	The Apocryphal Acts of the Apostles - ܬܫ̈ܥܝܬܐ ܕܫ̈ܠܝܚܐ ܩܕ̈ܝܫܐ, Digital Syriac Corpus	333
syriac.334	syc	117		History of John, the Son of Zebedee	The Apocryphal Acts of the Apostles - ܬܫ̈ܥܝܬܐ ܕܫ̈ܠܝܚܐ ܩܕ̈ܝܫܐ, Digital Syriac Corpus	334
syriac.335	syc	54		History of Mar Matthew and Mar Andrew, Blessed Apostles	The Apocryphal Acts of the Apostles - ܬܫ̈ܥܝܬܐ ܕܫ̈ܠܝܚܐ ܩܕ̈ܝܫܐ, Digital Syriac Corpus	335
syriac.336	syc	54		History of Philip, the Apostle and Evangelist	The Apocryphal Acts of the Apostles - ܬܫ̈ܥܝܬܐ ܕܫ̈ܠܝܚܐ ܩܕ̈ܝܫܐ, Digital Syriac Corpus	336
syriac.337	syc	58		History of Thecla, Disciple of Paul the Apostle	The Apocryphal Acts of the Apostles - ܬܫ̈ܥܝܬܐ ܕܫ̈ܠܝܚܐ ܩܕ̈ܝܫܐ, Digital Syriac Corpus	337
syriac.338	syc	21		Hymn of the Soul	The Apocryphal Acts of the Apostles - ܬܫ̈ܥܝܬܐ ܕܫ̈ܠܝܚܐ ܩܕ̈ܝܫܐ, Digital Syriac Corpus	338
syriac.339	syc	237	John the Solitary	Text 339	Dialogue on the Soul - ܢܝ̈ܫܐ ܐܚܪ̈ܢܐ ܥܠ ܢܦܫܐ, Digital Syriac Corpus	339
syriac.340	syc	11	Jacob of Serugh	An Admonition	The Memre of Jacob of Serugh, Digital Syriac Corpus	340
syriac.341	syc	109	Jacob of Serugh	On the Descent of the Highest upon Mount Sinai	The Memre of Jacob of Serugh, Digital Syriac Corpus	341
syriac.342	syc	35	Jacob of Serugh	On the Consecration of the Church and on Moses the Prophet	The Memre of Jacob of Serugh, Digital Syriac Corpus	342
syriac.343	syc	54	Jacob of Serugh	On the Brazen Serpent that Moses Set up in the Wilderness	The Memre of Jacob of Serugh, Digital Syriac Corpus	343
syriac.344	syc	51	Jacob of Serugh	On Aaron the Priest	The Memre of Jacob of Serugh, Digital Syriac Corpus	344
syriac.345	syc	188	Jacob of Serugh	On That Star Which the Magi Saw	The Memre of Jacob of Serugh, Digital Syriac Corpus	345
syriac.346	syc	46	Jacob of Serugh	On the Baptism of the Law and on the Baptism of John and on the Baptism That Our Lord Gave to the Apostles	The Memre of Jacob of Serugh, Digital Syriac Corpus	346
syriac.347	syc	84	Jacob of Serugh	On the Baptism of our Savior in the Jordan	The Memre of Jacob of Serugh, Digital Syriac Corpus	347
syriac.348	syc	61	Jacob of Serugh	On Holy Baptism	The Memre of Jacob of Serugh, Digital Syriac Corpus	348
syriac.349	syc	104	Jacob of Serugh	On the Prayer That Our Lord Taught to his Disciples: Our Father Which Art in Heaven	The Memre of Jacob of Serugh, Digital Syriac Corpus	349
syriac.350	syc	60	Jacob of Serugh	On that Young Man who Said to Our Lord What Should I Do to Inherit Eternal Life	The Memre of Jacob of Serugh, Digital Syriac Corpus	350
syriac.351	syc	91	Jacob of Serugh	On the Prodigal Son	The Memre of Jacob of Serugh, Digital Syriac Corpus	351
syriac.352	syc	62	Jacob of Serugh	On the Pharisee and the Publican Who Went up to the Temple to Pray	The Memre of Jacob of Serugh, Digital Syriac Corpus	352
syriac.353	syc	76	Jacob of Serugh	On the Parable That Our Lord Spoke about the Laborers Whom the Lord of the Vineyard Hired	The Memre of Jacob of Serugh, Digital Syriac Corpus	353
syriac.354	syc	63	Jacob of Serugh	On Zacchaeus the Publican	The Memre of Jacob of Serugh, Digital Syriac Corpus	354
syriac.355	syc	180	Jacob of Serugh	On the Rich Man and Lazarus	The Memre of Jacob of Serugh, Digital Syriac Corpus	355
syriac.356	syc	63	Jacob of Serugh	On the Canaanite Woman	The Memre of Jacob of Serugh, Digital Syriac Corpus	356
syriac.357	syc	49	Jacob of Serugh	On Palm Sunday	The Memre of Jacob of Serugh, Digital Syriac Corpus	357
syriac.358	syc	74	Jacob of Serugh	On Our Lord's Question and on the Revelation That Simon Received from the Father	The Memre of Jacob of Serugh, Digital Syriac Corpus	358
syriac.359	syc	82	Jacob of Serugh	On Simon Peter When Our Lord Said to him, Get Thee Behind Me Satan	The Memre of Jacob of Serugh, Digital Syriac Corpus	359
syriac.360	syc	81	Jacob of Serugh	On the Denial of Peter	The Memre of Jacob of Serugh, Digital Syriac Corpus	360
syriac.361	syc	62	Jacob of Serugh	On the Memorial of the Departed and on the Eucharistic Bread	The Memre of Jacob of Serugh, Digital Syriac Corpus	361
syriac.362	syc	60	Jacob of Serugh	On the Lenten Fast I	The Memre of Jacob of Serugh, Digital Syriac Corpus	362
syriac.363	syc	52	Jacob of Serugh	On the Lenten Fast II	The Memre of Jacob of Serugh, Digital Syriac Corpus	363
syriac.364	syc	53	Jacob of Serugh	On the Lenten Fast III	The Memre of Jacob of Serugh, Digital Syriac Corpus	364
syriac.365	syc	65	Jacob of Serugh	On the Love of God and On Perfect Reconciliation	The Memre of Jacob of Serugh, Digital Syriac Corpus	365
syriac.366	syc	53	Jacob of Serugh	On Godly Virginity	The Memre of Jacob of Serugh, Digital Syriac Corpus	366
syriac.367	syc	60	Jacob of Serugh	On the Power of Repentance	The Memre of Jacob of Serugh, Digital Syriac Corpus	367
syriac.368	syc	54	Jacob of Serugh	On Repentance and an Admonition	The Memre of Jacob of Serugh, Digital Syriac Corpus	368
syriac.372	syc	26		Exhortation of the Apostle Peter	Digital Syriac Corpus	372
syriac.373	syc	1152	Gregorius bar Hebraeus	Text 373	Ecclesiastical History - ܟܬܒܐ ܕܐܩܠܣܝܣܛܝܩܝ, Digital Syriac Corpus	373
syriac.374	syc	79	Philoxenos of Mabbug	Discourse 1: Prologue	The Discourses of Philoxenos, Digital Syriac Corpus	374
syriac.375	syc	88	Philoxenos of Mabbug	Discourse 2: On Faith	The Discourses of Philoxenos, Digital Syriac Corpus	375
syriac.376	syc	75	Philoxenos of Mabbug	Discourse 3: On Faith	The Discourses of Philoxenos, Digital Syriac Corpus	376
syriac.377	syc	151	Philoxenos of Mabbug	Discourse 4: On Faith and Simplicity	The Discourses of Philoxenos, Digital Syriac Corpus	377
syriac.378	syc	131	Philoxenos of Mabbug	Discourse 5: On Simplicity	The Discourses of Philoxenos, Digital Syriac Corpus	378
syriac.379	syc	102	Philoxenos of Mabbug	Discourse 6: On the Fear of God	The Discourses of Philoxenos, Digital Syriac Corpus	379
syriac.380	syc	99	Philoxenos of Mabbug	Discourse 7: On the Fear of God	The Discourses of Philoxenos, Digital Syriac Corpus	380
syriac.381	syc	112	Philoxenos of Mabbug	Discourse 8: On Poverty	The Discourses of Philoxenos, Digital Syriac Corpus	381
syriac.382	syc	301	Philoxenos of Mabbug	Discourse 9: On Poverty	The Discourses of Philoxenos, Digital Syriac Corpus	382
syriac.383	syc	203	Philoxenos of Mabbug	Discourse 10: On the Lust of the Belly	The Discourses of Philoxenos, Digital Syriac Corpus	383
syriac.384	syc	228	Philoxenos of Mabbug	Discourse 11: On Abstinence	The Discourses of Philoxenos, Digital Syriac Corpus	384
syriac.385	syc	178	Philoxenos of Mabbug	Discourse 12: On Fornication	The Discourses of Philoxenos, Digital Syriac Corpus	385
syriac.386	syc	218	Philoxenos of Mabbug	Discourse 13: On Fornication	The Discourses of Philoxenos, Digital Syriac Corpus	386
syriac.387	syc	10		Martyrdom of Jacob and His Sister Mary, a Covenanter	Persian Martyr Acts, Digital Syriac Corpus	387
syriac.388	syc	614	Titus of Bostra	Against the Manichaeans	Digital Syriac Corpus	388
syriac.389	syc	14		Travels of Peter	Digital Syriac Corpus	389
syriac.391	syc	1756	Nestorius	The Book of Heraclides	Digital Syriac Corpus	391
syriac.392	syc	36	Isaac of Nineveh	Discourse 1	Ascetic Discourses, Part 1, Digital Syriac Corpus	392
syriac.393	syc	36	Isaac of Nineveh	Discourse 2	Ascetic Discourses, Part 1, Digital Syriac Corpus	393
syriac.394	syc	68	Isaac of Nineveh	Discourse 3	Ascetic Discourses, Part 1, Digital Syriac Corpus	394
syriac.395	syc	68	Isaac of Nineveh	Discourse 4	Ascetic Discourses, Part 1, Digital Syriac Corpus	395
syriac.396	syc	68	Isaac of Nineveh	Discourse 5	Ascetic Discourses, Part 1, Digital Syriac Corpus	396
syriac.397	syc	62	Isaac of Nineveh	Discourse 6	Ascetic Discourses, Part 1, Digital Syriac Corpus	397
syriac.398	syc	22	Isaac of Nineveh	Discourse 7	Ascetic Discourses, Part 1, Digital Syriac Corpus	398
syriac.399	syc	25	Isaac of Nineveh	Discourse 8	Ascetic Discourses, Part 1, Digital Syriac Corpus	399
syriac.400	syc	21	Isaac of Nineveh	Discourse 9	Ascetic Discourses, Part 1, Digital Syriac Corpus	400
syriac.401	syc	19	Isaac of Nineveh	Discourse 10	Ascetic Discourses, Part 1, Digital Syriac Corpus	401
syriac.402	syc	14	Isaac of Nineveh	Discourse 11	Ascetic Discourses, Part 1, Digital Syriac Corpus	402
syriac.403	syc	14	Isaac of Nineveh	Discourse 12	Ascetic Discourses, Part 1, Digital Syriac Corpus	403
syriac.404	syc	10	Isaac of Nineveh	Discourse 13	Ascetic Discourses, Part 1, Digital Syriac Corpus	404
syriac.405	syc	14	Isaac of Nineveh	Discourse 14	Ascetic Discourses, Part 1, Digital Syriac Corpus	405
syriac.406	syc	14	Isaac of Nineveh	Discourse 15	Ascetic Discourses, Part 1, Digital Syriac Corpus	406
syriac.407	syc	17	Isaac of Nineveh	Discourse 16	Ascetic Discourses, Part 1, Digital Syriac Corpus	407
syriac.408	syc	25	Isaac of Nineveh	Discourse 17	Ascetic Discourses, Part 1, Digital Syriac Corpus	408
syriac.409	syc	52	Isaac of Nineveh	Discourse 18	Ascetic Discourses, Part 1, Digital Syriac Corpus	409
syriac.410	syc	26	Isaac of Nineveh	Discourse 19	Ascetic Discourses, Part 1, Digital Syriac Corpus	410
syriac.411	syc	12	Isaac of Nineveh	Discourse 20	Ascetic Discourses, Part 1, Digital Syriac Corpus	411
syriac.412	syc	9	Isaac of Nineveh	Discourse 21	Ascetic Discourses, Part 1, Digital Syriac Corpus	412
syriac.413	syc	43	Isaac of Nineveh	Discourse 22	Ascetic Discourses, Part 1, Digital Syriac Corpus	413
syriac.414	syc	13	Isaac of Nineveh	Discourse 23	Ascetic Discourses, Part 1, Digital Syriac Corpus	414
syriac.415	syc	22	Isaac of Nineveh	Discourse 24	Ascetic Discourses, Part 1, Digital Syriac Corpus	415
syriac.416	syc	25	Isaac of Nineveh	Discourse 25	Ascetic Discourses, Part 1, Digital Syriac Corpus	416
syriac.417	syc	24	Isaac of Nineveh	Discourse 26	Ascetic Discourses, Part 1, Digital Syriac Corpus	417
syriac.418	syc	29	Isaac of Nineveh	Discourse 27	Ascetic Discourses, Part 1, Digital Syriac Corpus	418
syriac.419	syc	15	Isaac of Nineveh	Discourse 28	Ascetic Discourses, Part 1, Digital Syriac Corpus	419
syriac.420	syc	16	Isaac of Nineveh	Discourse 29	Ascetic Discourses, Part 1, Digital Syriac Corpus	420
syriac.421	syc	27	Isaac of Nineveh	Discourse 30	Ascetic Discourses, Part 1, Digital Syriac Corpus	421
syriac.422	syc	8	Isaac of Nineveh	Discourse 31	Ascetic Discourses, Part 1, Digital Syriac Corpus	422
syriac.423	syc	15	Isaac of Nineveh	Discourse 32	Ascetic Discourses, Part 1, Digital Syriac Corpus	423
syriac.424	syc	14	Isaac of Nineveh	Discourse 33	Ascetic Discourses, Part 1, Digital Syriac Corpus	424
syriac.425	syc	17	Isaac of Nineveh	Discourse 34	Ascetic Discourses, Part 1, Digital Syriac Corpus	425
syriac.426	syc	127	Isaac of Nineveh	Discourse 35	Ascetic Discourses, Part 1, Digital Syriac Corpus	426
syriac.427	syc	42	Isaac of Nineveh	Discourse 36	Ascetic Discourses, Part 1, Digital Syriac Corpus	427
syriac.428	syc	36	Isaac of Nineveh	Discourse 37	Ascetic Discourses, Part 1, Digital Syriac Corpus	428
syriac.429	syc	23	Isaac of Nineveh	Discourse 38	Ascetic Discourses, Part 1, Digital Syriac Corpus	429
syriac.430	syc	29	Isaac of Nineveh	Discourse 39	Ascetic Discourses, Part 1, Digital Syriac Corpus	430
syriac.431	syc	18	Isaac of Nineveh	Discourse 40	Ascetic Discourses, Part 1, Digital Syriac Corpus	431
syriac.432	syc	26	Isaac of Nineveh	Discourse 41	Ascetic Discourses, Part 1, Digital Syriac Corpus	432
syriac.433	syc	11	Isaac of Nineveh	Discourse 42	Ascetic Discourses, Part 1, Digital Syriac Corpus	433
syriac.434	syc	17	Isaac of Nineveh	Discourse 43	Ascetic Discourses, Part 1, Digital Syriac Corpus	434
syriac.435	syc	17	Isaac of Nineveh	Discourse 44	Ascetic Discourses, Part 1, Digital Syriac Corpus	435
syriac.436	syc	34	Isaac of Nineveh	Discourse 45	Ascetic Discourses, Part 1, Digital Syriac Corpus	436
syriac.437	syc	23	Isaac of Nineveh	Discourse 46	Ascetic Discourses, Part 1, Digital Syriac Corpus	437
syriac.438	syc	16	Isaac of Nineveh	Discourse 47	Ascetic Discourses, Part 1, Digital Syriac Corpus	438
syriac.439	syc	13	Isaac of Nineveh	Discourse 48	Ascetic Discourses, Part 1, Digital Syriac Corpus	439
syriac.440	syc	13	Isaac of Nineveh	Discourse 49	Ascetic Discourses, Part 1, Digital Syriac Corpus	440
syriac.441	syc	50	Isaac of Nineveh	Discourse 50	Ascetic Discourses, Part 1, Digital Syriac Corpus	441
syriac.442	syc	54	Isaac of Nineveh	Discourse 51	Ascetic Discourses, Part 1, Digital Syriac Corpus	442
syriac.443	syc	11	Isaac of Nineveh	Discourse 52	Ascetic Discourses, Part 1, Digital Syriac Corpus	443
syriac.444	syc	40	Isaac of Nineveh	Discourse 53	Ascetic Discourses, Part 1, Digital Syriac Corpus	444
syriac.445	syc	13	Isaac of Nineveh	Discourse 54	Ascetic Discourses, Part 1, Digital Syriac Corpus	445
syriac.446	syc	18	Isaac of Nineveh	Discourse 55	Ascetic Discourses, Part 1, Digital Syriac Corpus	446
syriac.447	syc	17	Isaac of Nineveh	Discourse 56	Ascetic Discourses, Part 1, Digital Syriac Corpus	447
syriac.448	syc	29	Isaac of Nineveh	Discourse 57	Ascetic Discourses, Part 1, Digital Syriac Corpus	448
syriac.449	syc	29	Isaac of Nineveh	Discourse 58	Ascetic Discourses, Part 1, Digital Syriac Corpus	449
syriac.450	syc	21	Isaac of Nineveh	Discourse 59	Ascetic Discourses, Part 1, Digital Syriac Corpus	450
syriac.451	syc	30	Isaac of Nineveh	Discourse 60	Ascetic Discourses, Part 1, Digital Syriac Corpus	451
syriac.452	syc	14	Isaac of Nineveh	Discourse 61	Ascetic Discourses, Part 1, Digital Syriac Corpus	452
syriac.453	syc	30	Isaac of Nineveh	Discourse 62	Ascetic Discourses, Part 1, Digital Syriac Corpus	453
syriac.454	syc	18	Isaac of Nineveh	Discourse 63	Ascetic Discourses, Part 1, Digital Syriac Corpus	454
syriac.455	syc	12	Isaac of Nineveh	Discourse 64	Ascetic Discourses, Part 1, Digital Syriac Corpus	455
syriac.456	syc	64	Isaac of Nineveh	Discourse 65	Ascetic Discourses, Part 1, Digital Syriac Corpus	456
syriac.457	syc	28	Isaac of Nineveh	Discourse 66	Ascetic Discourses, Part 1, Digital Syriac Corpus	457
syriac.458	syc	13	Isaac of Nineveh	Discourse 67	Ascetic Discourses, Part 1, Digital Syriac Corpus	458
syriac.459	syc	21	Isaac of Nineveh	Discourse 68	Ascetic Discourses, Part 1, Digital Syriac Corpus	459
syriac.460	syc	19	Isaac of Nineveh	Discourse 69	Ascetic Discourses, Part 1, Digital Syriac Corpus	460
syriac.461	syc	23	Isaac of Nineveh	Discourse 70	Ascetic Discourses, Part 1, Digital Syriac Corpus	461
syriac.462	syc	23	Isaac of Nineveh	Discourse 71	Ascetic Discourses, Part 1, Digital Syriac Corpus	462
syriac.463	syc	31	Isaac of Nineveh	Discourse 72	Ascetic Discourses, Part 1, Digital Syriac Corpus	463
syriac.464	syc	22	Isaac of Nineveh	Discourse 73	Ascetic Discourses, Part 1, Digital Syriac Corpus	464
syriac.465	syc	43	Isaac of Nineveh	Discourse 74	Ascetic Discourses, Part 1, Digital Syriac Corpus	465
syriac.466	syc	12	Isaac of Nineveh	Discourse 75	Ascetic Discourses, Part 1, Digital Syriac Corpus	466
syriac.467	syc	16	Isaac of Nineveh	Discourse 76	Ascetic Discourses, Part 1, Digital Syriac Corpus	467
syriac.468	syc	44	Isaac of Nineveh	Discourse 77	Ascetic Discourses, Part 1, Digital Syriac Corpus	468
syriac.469	syc	12	Isaac of Nineveh	Discourse 78	Ascetic Discourses, Part 1, Digital Syriac Corpus	469
syriac.470	syc	30	Isaac of Nineveh	Discourse 79	Ascetic Discourses, Part 1, Digital Syriac Corpus	470
syriac.471	syc	59	Isaac of Nineveh	Discourse 80	Ascetic Discourses, Part 1, Digital Syriac Corpus	471
syriac.472	syc	31	Isaac of Nineveh	Discourse 81	Ascetic Discourses, Part 1, Digital Syriac Corpus	472
syriac.473	syc	29	Isaac of Nineveh	Discourse 82	Ascetic Discourses, Part 1, Digital Syriac Corpus	473
syriac.474	syc	317	Moshe bar Kepha	On the Soul	Digital Syriac Corpus	474
syriac.475	syc	111		Doctrine of Addai	Digital Syriac Corpus	475
syriac.476	syc	112	Eusebius of Caesarea	Ecclesiastical History, Book 1	Ecclesiastical History, Digital Syriac Corpus	476
syriac.477	syc	109	Eusebius of Caesarea	Ecclesiastical History, Book 2	Ecclesiastical History, Digital Syriac Corpus	477
syriac.478	syc	151	Eusebius of Caesarea	Ecclesiastical History, Book 3	Ecclesiastical History, Digital Syriac Corpus	478
syriac.479	syc	132	Eusebius of Caesarea	Ecclesiastical History, Book 4	Ecclesiastical History, Digital Syriac Corpus	479
syriac.480	syc	163	Eusebius of Caesarea	Ecclesiastical History, Book 5	Ecclesiastical History, Digital Syriac Corpus	480
syriac.481	syc	10	Eusebius of Caesarea	Ecclesiastical History, Book 7	Ecclesiastical History, Digital Syriac Corpus	481
syriac.482	syc	158	Eusebius of Caesarea	Ecclesiastical History, Book 8	Ecclesiastical History, Digital Syriac Corpus	482
syriac.483	syc	137	Eusebius of Caesarea	Ecclesiastical History, Book 9	Ecclesiastical History, Digital Syriac Corpus	483
syriac.484	syc	75	Eusebius of Caesarea	Ecclesiastical History, Book 10	Ecclesiastical History, Digital Syriac Corpus	484
syriac.485	syc	211	Joshua the Stylite	Chronicle of Ps.-Joshua the Stylite	Digital Syriac Corpus	485
syriac.486	syc	84		History of Karka d-Beth Slok	Digital Syriac Corpus	486
syriac.487	syc	21		Life of Jacob of Serugh	Digital Syriac Corpus	487
syriac.488	syc	26		Letter of Mara bar Serapion	Digital Syriac Corpus	488
syriac.489	syc	47		Martyrdom of Miles and his Companions	Persian Martyr Acts, Digital Syriac Corpus	489
syriac.490	syc	106		Life of Rabbula	Rabbula Corpus, Digital Syriac Corpus	490
syriac.491	syc	10	Rabbula of Edessa	Canons of Rabbula	Rabbula Corpus, Digital Syriac Corpus	491
syriac.492	syc	13	Rabbula of Edessa	Advice to Solitaries	Rabbula Corpus, Digital Syriac Corpus	492
syriac.493	syc	20	Rabbula of Edessa	Precepts and Advice to Priests and Sons of the Covenant	Rabbula Corpus, Digital Syriac Corpus	493
syriac.494	syc	9	Rabbula of Edessa	Letter from Rabbula to Andrew of Samosata	Rabbula Corpus, Digital Syriac Corpus	494
syriac.495	syc	10	Rabbula of Edessa	Letter from Andrew of Samosata to Rabbula	Rabbula Corpus, Digital Syriac Corpus	495
syriac.496	syc	9	Rabbula of Edessa	Part of a Letter from Rabbula to Cyril	Rabbula Corpus, Digital Syriac Corpus	496
syriac.497	syc	15	Rabbula of Edessa	Letter from Cyril to Rabbula	Rabbula Corpus, Digital Syriac Corpus	497
syriac.498	syc	24	Rabbula of Edessa	From the Letter of Rabbula to Gamalinus	Rabbula Corpus, Digital Syriac Corpus	498
syriac.499	syc	18	Rabbula of Edessa	Homily of Rabbula delivered in Constantinople	Rabbula Corpus, Digital Syriac Corpus	499
syriac.500	syc	14	Rabbula of Edessa	Supplications in the First Tone	Rabbula Corpus, Digital Syriac Corpus	500
syriac.501	syc	133	Joseph Hazzaya	On Prayer	Digital Syriac Corpus	501
syriac.502	syc	242	Anton of Tagrit	On Divine Providence	Digital Syriac Corpus	502
syriac.503	syc	33	Balai of Balsh	On the Dedication of the Church as Qenneshrin	Digital Syriac Corpus	503
syriac.504	syc	50	Balai of Balsh	On Bishop Acacius	Digital Syriac Corpus	504
syriac.505	syc	50		Cause of all Causes: Introduction	Cause of all Causes - ܟܬܒܐ ܕܥܠ ܝܕܥܬܐ ܕܫܪܪܐ ܐܘܿ ܕܥܠܬ ܟܿܠ ܥ̈ܠܠܢ, Digital Syriac Corpus	505
syriac.506	syc	265		Cause of all Causes: Book 1	Cause of all Causes - ܟܬܒܐ ܕܥܠ ܝܕܥܬܐ ܕܫܪܪܐ ܐܘܿ ܕܥܠܬ ܟܿܠ ܥ̈ܠܠܢ, Digital Syriac Corpus	506
syriac.507	syc	136		Cause of all Causes: Book 2	Cause of all Causes - ܟܬܒܐ ܕܥܠ ܝܕܥܬܐ ܕܫܪܪܐ ܐܘܿ ܕܥܠܬ ܟܿܠ ܥ̈ܠܠܢ, Digital Syriac Corpus	507
syriac.508	syc	165		Cause of all Causes: Book 3	Cause of all Causes - ܟܬܒܐ ܕܥܠ ܝܕܥܬܐ ܕܫܪܪܐ ܐܘܿ ܕܥܠܬ ܟܿܠ ܥ̈ܠܠܢ, Digital Syriac Corpus	508
syriac.509	syc	145		Cause of all Causes: Book 4	Cause of all Causes - ܟܬܒܐ ܕܥܠ ܝܕܥܬܐ ܕܫܪܪܐ ܐܘܿ ܕܥܠܬ ܟܿܠ ܥ̈ܠܠܢ, Digital Syriac Corpus	509
syriac.510	syc	179		Cause of all Causes: Book 5	Cause of all Causes - ܟܬܒܐ ܕܥܠ ܝܕܥܬܐ ܕܫܪܪܐ ܐܘܿ ܕܥܠܬ ܟܿܠ ܥ̈ܠܠܢ, Digital Syriac Corpus	510
syriac.511	syc	115		Cause of all Causes: Book 6	Cause of all Causes - ܟܬܒܐ ܕܥܠ ܝܕܥܬܐ ܕܫܪܪܐ ܐܘܿ ܕܥܠܬ ܟܿܠ ܥ̈ܠܠܢ, Digital Syriac Corpus	511
syriac.512	syc	95		Cause of all Causes: Book 7	Cause of all Causes - ܟܬܒܐ ܕܥܠ ܝܕܥܬܐ ܕܫܪܪܐ ܐܘܿ ܕܥܠܬ ܟܿܠ ܥ̈ܠܠܢ, Digital Syriac Corpus	512
syriac.513	syc	32	Simeon of Beth Arsham	Letter of Simeon of Beth Arsham concerning Barsawma	Digital Syriac Corpus	513
syriac.514	syc	118	Thomas of Edessa	On the Birth of the Lord Jesus Christ	Digital Syriac Corpus	514
syriac.515	syc	61	Barlaha	Letter from Barlaha to Simeon on the Translation of the Psalms	Digital Syriac Corpus	515
syriac.516	syc	69	Barlaha	Letter from Simeon of Mart Maryam in Response to Barlaha	Digital Syriac Corpus	516
syriac.517	syc	379		Chronicle of Zuqnin, Part 1	Chronicle of Zuqnin, Digital Syriac Corpus	517
syriac.518	syc	360		Chronicle of Zuqnin, Part 2	Chronicle of Zuqnin, Digital Syriac Corpus	518
syriac.519	syc	329		Chronicle of Zuqnin, Part 3	Chronicle of Zuqnin, Digital Syriac Corpus	519
syriac.520	syc	600		Chronicle of Zuqnin, Part 4	Chronicle of Zuqnin, Digital Syriac Corpus	520
syriac.521	syc	167	John Rufus	Life of Peter the Iberian	Digital Syriac Corpus	521
syriac.522	syc	261	John Rufus	Plerophoriae	Patrologia Orientalis, Digital Syriac Corpus	522
syriac.523	syc	32		Testament of Adam	Patrologia Syriaca, Digital Syriac Corpus	523
syriac.524	syc	23		Disputation between the Apostle Peter and Nero	Digital Syriac Corpus	524
syriac.525	syc	21	Ambrose (Ps.-Justin Martyr)	Hypomnemata: Against the Greeks	Digital Syriac Corpus	525
syriac.526	syc	723		Julian Romance	Digital Syriac Corpus	526
syriac.527	syc	116	Ephrem the Syrian	First Discourse to Hypatius	Prose Refutations of Mani, Marcion, and Bardaisan, Digital Syriac Corpus	527
syriac.528	syc	85	Ephrem the Syrian	Second Discourse to Hypatius	Prose Refutations of Mani, Marcion, and Bardaisan, Digital Syriac Corpus	528
syriac.529	syc	88	Ephrem the Syrian	Third Discourse to Hypatius	Prose Refutations of Mani, Marcion, and Bardaisan, Digital Syriac Corpus	529
syriac.530	syc	67	Ephrem the Syrian	Fourth Discourse to Hypatius	Prose Refutations of Mani, Marcion, and Bardaisan, Digital Syriac Corpus	530
syriac.531	syc	116	Ephrem the Syrian	Fifth Discourse to Hypatius	Prose Refutations of Mani, Marcion, and Bardaisan, Digital Syriac Corpus	531
syriac.532	syc	92	Ephrem the Syrian	Against Bardaisan's Domnus	Prose Refutations of Mani, Marcion, and Bardaisan, Digital Syriac Corpus	532
syriac.533	syc	171	Ephrem the Syrian	Against Marcion	Prose Refutations of Mani, Marcion, and Bardaisan, Digital Syriac Corpus	533
syriac.534	syc	61	Ephrem the Syrian	Against Bardaisan	Prose Refutations of Mani, Marcion, and Bardaisan, Digital Syriac Corpus	534
syriac.535	syc	46	Ephrem the Syrian	On Virginity	Prose Refutations of Mani, Marcion, and Bardaisan, Digital Syriac Corpus	535
syriac.536	syc	78	Ephrem the Syrian	Against Mani	Prose Refutations of Mani, Marcion, and Bardaisan, Digital Syriac Corpus	536
syriac.537	syc	153	Gregorius bar Hebraeus	Metrical Grammar	Digital Syriac Corpus	537
syriac.538	syc	217	Gregorius bar Hebraeus	Treatise of Treatises, Book 1	Treatise of Treatises - ܬܓܪܬ ܬܓܪ̈ܬܐ, Digital Syriac Corpus	538
syriac.539	syc	140	Gregorius bar Hebraeus	Treatise of Treatises, Book 2	Treatise of Treatises - ܬܓܪܬ ܬܓܪ̈ܬܐ, Digital Syriac Corpus	539
syriac.540	syc	162	Gregorius bar Hebraeus	Treatise of Treatises, Book 3	Treatise of Treatises - ܬܓܪܬ ܬܓܪ̈ܬܐ, Digital Syriac Corpus	540
syriac.541	syc	87	Timothy II	On the Priesthood	On the Ecclesiastical Mysteries - ܟܬܒܐ ܕܐܪ̈ܙܐ ܥܕܬ̈ܢܝܐ, Digital Syriac Corpus	541
syriac.542	syc	60	Timothy II	On the Consecration of the Church	On the Ecclesiastical Mysteries - ܟܬܒܐ ܕܐܪ̈ܙܐ ܥܕܬ̈ܢܝܐ, Digital Syriac Corpus	542
syriac.543	syc	85	Timothy II	On Baptism	On the Ecclesiastical Mysteries - ܟܬܒܐ ܕܐܪ̈ܙܐ ܥܕܬ̈ܢܝܐ, Digital Syriac Corpus	543
syriac.544	syc	158	Timothy II	On the Eucharist	On the Ecclesiastical Mysteries - ܟܬܒܐ ܕܐܪ̈ܙܐ ܥܕܬ̈ܢܝܐ, Digital Syriac Corpus	544
syriac.545	syc	21	Timothy II	On the Monastic Profession	On the Ecclesiastical Mysteries - ܟܬܒܐ ܕܐܪ̈ܙܐ ܥܕܬ̈ܢܝܐ, Digital Syriac Corpus	545
syriac.546	syc	40	Timothy II	On Funeral Rites	On the Ecclesiastical Mysteries - ܟܬܒܐ ܕܐܪ̈ܙܐ ܥܕܬ̈ܢܝܐ, Digital Syriac Corpus	546
syriac.547	syc	51	Timothy II	On Betrothal and Marriage Rites	On the Ecclesiastical Mysteries - ܟܬܒܐ ܕܐܪ̈ܙܐ ܥܕܬ̈ܢܝܐ, Digital Syriac Corpus	547
syriac.548	syc	672	Eusebius of Caesarea	Theophania	Digital Syriac Corpus	548
syriac.549	syc	35	Ephrem the Syrian	Nativity 1	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	549
syriac.550	syc	26	Ephrem the Syrian	Nativity 2	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	550
syriac.551	syc	24	Ephrem the Syrian	Nativity 3	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	551
syriac.552	syc	52	Ephrem the Syrian	Nativity 4	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	552
syriac.553	syc	21	Ephrem the Syrian	Nativity 5	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	553
syriac.554	syc	21	Ephrem the Syrian	Nativity 6	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	554
syriac.555	syc	15	Ephrem the Syrian	Nativity 7	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	555
syriac.556	syc	20	Ephrem the Syrian	Nativity 8	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	556
syriac.557	syc	16	Ephrem the Syrian	Nativity 9	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	557
syriac.558	syc	14	Ephrem the Syrian	Nativity 10	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	558
syriac.559	syc	12	Ephrem the Syrian	Nativity 11	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	559
syriac.560	syc	14	Ephrem the Syrian	Nativity 12	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	560
syriac.561	syc	17	Ephrem the Syrian	Nativity 13	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	561
syriac.562	syc	18	Ephrem the Syrian	Nativity 14	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	562
syriac.563	syc	13	Ephrem the Syrian	Nativity 15	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	563
syriac.564	syc	17	Ephrem the Syrian	Nativity 16	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	564
syriac.565	syc	18	Ephrem the Syrian	Nativity 17	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	565
syriac.566	syc	21	Ephrem the Syrian	Nativity 18	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	566
syriac.567	syc	18	Ephrem the Syrian	Nativity 19	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	567
syriac.568	syc	10	Ephrem the Syrian	Nativity 20	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	568
syriac.569	syc	21	Ephrem the Syrian	Nativity 21	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	569
syriac.570	syc	26	Ephrem the Syrian	Nativity 22	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	570
syriac.571	syc	18	Ephrem the Syrian	Nativity 23	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	571
syriac.572	syc	26	Ephrem the Syrian	Nativity 24	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	572
syriac.573	syc	22	Ephrem the Syrian	Nativity 25	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	573
syriac.574	syc	18	Ephrem the Syrian	Nativity 26	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	574
syriac.575	syc	18	Ephrem the Syrian	Nativity 27	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	575
syriac.576	syc	15	Ephrem the Syrian	Nativity 28	Hymns on Nativity - ܡܕܪ̈ܫܐ ܕܒܝܬ ܝܠܕܐ, Digital Syriac Corpus	576
syriac.577	syc	165		History of Mar Qardagh	Digital Syriac Corpus	577
syriac.578	syc	10	Ishoʿyahb III of Adiabene	Letter 1: Untitled	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	578
syriac.579	syc	12	Ishoʿyahb III of Adiabene	Letter 2: To the assembly of solitaries on zeal for faith	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	579
syriac.580	syc	9	Ishoʿyahb III of Adiabene	Letter 3: To Sergius the doctor on the report of a disease	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	580
syriac.581	syc	11	Ishoʿyahb III of Adiabene	Letter 4: To Hnanishoʿ the solitary on difficult things that happen against faith	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	581
syriac.582	syc	13	Ishoʿyahb III of Adiabene	Letter 5: To Mar Daniel of Arbela	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	582
syriac.583	syc	9	Ishoʿyahb III of Adiabene	Letter 6: To the faithful Sabroi	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	583
syriac.584	syc	9	Ishoʿyahb III of Adiabene	Letter 7: To Hormizd on the cells of the school of Nisibis	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	584
syriac.585	syc	10	Ishoʿyahb III of Adiabene	Letter 8: To Sabrishoʿ, abbot of the monastery of Mar Sliba	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	585
syriac.586	syc	9	Ishoʿyahb III of Adiabene	Letter 9: To Sergius after the destruction of the Romans	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	586
syriac.587	syc	13	Ishoʿyahb III of Adiabene	Letter 10: To ʿAbdishoʿ on the death of his superior	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	587
syriac.588	syc	14	Ishoʿyahb III of Adiabene	Letter 11: To the brothers of Mt. Izla on the death of their superior	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	588
syriac.589	syc	10	Ishoʿyahb III of Adiabene	Letter 12: To the brothers of Mt. Izla on the delayed response and report of an opponent	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	589
syriac.590	syc	13	Ishoʿyahb III of Adiabene	Letter 13: To Paul the solitary who was called to the primacy of another habitation	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	590
syriac.591	syc	11	Ishoʿyahb III of Adiabene	Letter 14: To Henana the teacher on disease and poverty	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	591
syriac.592	syc	10	Ishoʿyahb III of Adiabene	Letter 15: To the Catholicos on accusations and flight	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	592
syriac.593	syc	10	Ishoʿyahb III of Adiabene	Letter 16: To Ishoʿyahb from the bishop Theodore	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	593
syriac.594	syc	30	Ishoʿyahb III of Adiabene	Letter 17: To the brothers in the monastery of Izla who were seperated from their brothers	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	594
syriac.595	syc	21	Ishoʿyahb III of Adiabene	Letter 18: To the brothers in the monastery of Beth Abhe on the estabslishment of a director	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	595
syriac.596	syc	12	Ishoʿyahb III of Adiabene	Letter 19: To Mar Qamishoʿ, a small admonition to the newly established director of the monastery	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	596
syriac.597	syc	20	Ishoʿyahb III of Adiabene	Letter 20: To Mar Iazdshapur, a reply to the duality of persons	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	597
syriac.598	syc	11	Ishoʿyahb III of Adiabene	Letter 21: To Mar Yazdeshapur	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	598
syriac.599	syc	14	Ishoʿyahb III of Adiabene	Letter 22: To Mar Yazdegard	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	599
syriac.600	syc	10	Ishoʿyahb III of Adiabene	Letter 23: To Ishoʿsabran on the true faith	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	600
syriac.601	syc	11	Ishoʿyahb III of Adiabene	Letter 24: To the Catholicos (I)	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	601
syriac.602	syc	10	Ishoʿyahb III of Adiabene	Letter 25: To the Catholicos (II)	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	602
syriac.603	syc	19	Ishoʿyahb III of Adiabene	Letter 26: To the monastic brothers at Mount Alfaf	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	603
syriac.604	syc	13	Ishoʿyahb III of Adiabene	Letter 27: To the priest Moshe	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	604
syriac.605	syc	13	Ishoʿyahb III of Adiabene	Letter 28: To Luliana on the true faith	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	605
syriac.606	syc	8	Ishoʿyahb III of Adiabene	Letter 29: To brother Yoḥanan	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	606
syriac.607	syc	10	Ishoʿyahb III of Adiabene	Letter 30: To the brothers Narsai and Maremmeh	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	607
syriac.608	syc	9	Ishoʿyahb III of Adiabene	Letter 31: To Mar Sabrishoʿ the bishop	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	608
syriac.609	syc	9	Ishoʿyahb III of Adiabene	Letter 32: To Mar Samuel the priest	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	609
syriac.610	syc	9	Ishoʿyahb III of Adiabene	Letter 33: To Yoḥanan the priest	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	610
syriac.611	syc	9	Ishoʿyahb III of Adiabene	Letter 34: To the Catholicos (III)	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	611
syriac.612	syc	9	Ishoʿyahb III of Adiabene	Letter 35: To Hormizd	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	612
syriac.613	syc	13	Ishoʿyahb III of Adiabene	Letter 36: To Alahazeka the priest and teacher	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	613
syriac.614	syc	9	Ishoʿyahb III of Adiabene	Letter 37: To the Catholicos (IV)	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	614
syriac.615	syc	12	Ishoʿyahb III of Adiabene	Letter 38: To Mar Aba the bishop	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	615
syriac.616	syc	13	Ishoʿyahb III of Adiabene	Letter 39: To the Catholicos (V)	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	616
syriac.617	syc	12	Ishoʿyahb III of Adiabene	Letter 40: To the Catholicos (VI)	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	617
syriac.618	syc	13	Ishoʿyahb III of Adiabene	Letter 41: To Moshe the priest	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	618
syriac.619	syc	21	Ishoʿyahb III of Adiabene	Letter 42: To Mor Quriaqos the Metropolitan	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	619
syriac.620	syc	22	Ishoʿyahb III of Adiabene	Letter 43: To Mar Yazdannan on the true faith	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	620
syriac.621	syc	20	Ishoʿyahb III of Adiabene	Letter 44: To Mar Gabriel the Metropolitan	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	621
syriac.622	syc	15	Ishoʿyahb III of Adiabene	Letter 45: To the clerics and people of Balad	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	622
syriac.623	syc	14	Ishoʿyahb III of Adiabene	Letter 46: Untitled (II)	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	623
syriac.624	syc	13	Ishoʿyahb III of Adiabene	Letter 47: To Mar Quriaqos the Metropolitan	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	624
syriac.625	syc	20	Ishoʿyahb III of Adiabene	Letter 48: To several monks	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	625
syriac.626	syc	10	Ishoʿyahb III of Adiabene	Letter 49: To Mar Gabriel the Metropolitan	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	626
syriac.627	syc	11	Ishoʿyahb III of Adiabene	Letter 50: To Yoḥanan the priest and Teʿi, leader of the faithful of Erbil	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	627
syriac.628	syc	10	Ishoʿyahb III of Adiabene	Letter 51: To several monks	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	628
syriac.629	syc	16	Ishoʿyahb III of Adiabene	Letter 52: To Mar Gabriel the Metropolitan and Hormizd the bishop	Letters of Mar Ishoʿyahb III, Digital Syriac Corpus	629
syriac.684	syc	28	Isaac of Antioch	Isaac of Antioch - On the End Times	Digital Syriac Corpus	684
syriac.685	syc	17	Eusebius of Rome	Letter from Eusebius, patriarch of Rome, to Papa, Catholicos of the East	The Letters of Papa bar Aggai, Digital Syriac Corpus	685
syriac.686	syc	17	Judah Kyriakos	Letter from Judah Kyriakos, bishop of Jerusalem, to Papa bar Aggai	The Letters of Papa bar Aggai, Digital Syriac Corpus	686
syriac.687	syc	17	Queen Helena	Letter of the queen Helena to Papa bar Aggai	The Letters of Papa bar Aggai, Digital Syriac Corpus	687
syriac.688	syc	26	Papa bar Aggai	Letter from the saint Papa to the queen Helena	The Letters of Papa bar Aggai, Digital Syriac Corpus	688
syriac.689	syc	28	Jacob of Nisibis	Letter from the saint Jacob bishop to Papa	The Letters of Papa bar Aggai, Digital Syriac Corpus	689
syriac.690	syc	33	Ephrem the Syrian	Letter from the Mar Ephrem the doctor to Mar Papa the catholicos patriarch	The Letters of Papa bar Aggai, Digital Syriac Corpus	690
syriac.691	syc	37	Papa bar Aggai	Letter from Mar Papa to the citizens of Nisibis	The Letters of Papa bar Aggai, Digital Syriac Corpus	691
syriac.692	syc	39		Synodical letter from the Western Fathers to Mar Papa catholicos	The Letters of Papa bar Aggai, Digital Syriac Corpus	692
''';
