import 'turns.dart';

/// Who speaks in the *Saturnalia* of Macrobius, from a reading of all seven books. The tale is
/// Postumianus', who tells it to Decius, but counts as Macrobius' own after the first talk of these two.
///
/// Vettius is Praetextatus, and Nicomachus Flavianus. Of the two Albini, Furius and Caecina, the text
/// often gives only one name. Where a book has lost its beginning, the speaker is who has the matter in hand:
/// Praetextatus on the law of the pontiffs in the third, Eusebius on rhetoric in the fourth. What a guest
/// quotes, as so much of Virgil, counts as that guest's words.
const macrobiusTurns = <String, Turns>{
  'lacus-curtius.macrobius-saturnalia': (
    by: 'Macrobius',
    turns: '''
1.2.1|Decius:|Decius
1.2.3|Postumianus:|Postumianus
1.2.5|Decius:|Decius
1.2.6|Postumianus:|Postumianus
1.2.8|Decius:|Decius
1.2.9|Postumianus:|Postumianus
1.2.10||Eusebius
1.2.11||Postumianus
1.2.12||Eusebius
1.2.14|Decius:|Decius
1.2.15|Tum ille:|Postumianus
1.2.16|Quos cum … aderat:|Praetextatus
1.2.16|^Quidni maxime|Furius Albinus
1.2.18|Cumque consedissent, tum Caecina:|Caecina Albinus
1.2.19||Praetextatus
1.3.1|Tum Caecina:|Caecina Albinus
1.3.1|Post haec, … exorsus est.|Caecina Albinus
1.4.1|Hic, cum … insursurrantem:|Praetextatus
1.4.2|Tum ille:|Avienus
1.4.4|Ad haec … existimaret:|Servius
1.4.26|Hic Symmachus|Symmachus
1.4.26|Et Praetextatus:|Praetextatus
1.5.1|Tum Avienus aspiciens Servium:|Avienus
1.5.4||Praetextatus
1.5.13|Tum Symmachus:|Symmachus
1.5.17||Macrobius
1.6.2||Praetextatus
1.6.3|Tum Avienus … mos erat):|Avienus
1.6.4||Macrobius
1.6.5|Tum Vettius:|Praetextatus
1.6.28|Hic subiecit Eusebius:|Eusebius
1.6.29|Tum ille:|Praetextatus
1.7.1||Macrobius
1.7.4|Sed Evangelus, … offendit:|Evangelus
1.7.5|Tunc Vettius, … motus:|Praetextatus
1.7.10|Tunc ille:|Evangelus
1.7.11||Macrobius
1.7.12|Inter haec … temperatus:|Evangelus
1.7.13|Et Vettius:|Praetextatus
1.7.13|Cum igitur … solitus erat:|Horus
1.7.17|Hic Avienus … remittens:|Avienus
1.7.17|Quod cum Praetextatus … dissereret.|Macrobius
1.7.18|Tunc silentio … exorsus est.|Praetextatus
1.7.34|Hic Albinus Caecina subiecit:|Caecina Albinus
1.7.36|Et Praetextatus:|Praetextatus
1.11.1|Tunc Evangelus:|Evangelus
1.11.2|Hic cum … renidens:|Praetextatus
1.12.1|Cumque hic … Symmachus:|Symmachus
1.12.1|Tum ille … contexuit.|Praetextatus
1.15.1|Tunc Horus:|Horus
1.15.4|Tunc Praetextatus:|Praetextatus
1.16.38|Subiecit Eustathius:|Eustathius
1.17.1|Hic Avienus:|Avienus
1.17.2|Tum Vettius:|Praetextatus
1.24.1||Macrobius
1.24.2|Inter haec Evangelus:|Evangelus
1.24.5|Tum Symmachus:|Symmachus
1.24.6||Evangelus
1.24.8|Cumque adhuc … Symmachus:|Symmachus
1.24.9|Haec verba … subiecit:|Evangelus
1.24.10||Symmachus
1.24.15||Macrobius
1.24.16|Et Vettius:|Praetextatus
1.24.17|Post hunc Flavianus:|Flavianus
1.24.18|Eustathius deinde:|Eustathius
1.24.19||Macrobius
1.24.20|Avienus:|Avienus
1.24.21|His dictis … vidisset:|Praetextatus
1.24.22||Macrobius
1.24.24|Tum Praetextatus:|Praetextatus
1.24.25|Et Flavianus:|Flavianus
1.24.25|His cum … concesserunt.|Macrobius
2.1.1|Hic ubi … ait:|Avienus
2.1.4||Praetextatus
2.1.5||Avienus
2.1.7|Ad haec … Symmachus:|Symmachus
2.1.16||Macrobius
2.2.1|Tum ille:|Praetextatus
2.2.4|Flavianus subiecit:|Flavianus
2.2.5|Symmachus deinde:|Symmachus
2.2.6|Post hunc Caecina Albinus:|Caecina Albinus
2.2.7|Secutus est Furius Albinus:|Furius Albinus
2.2.8|Eustathius deinde:|Eustathius
2.2.9|Inde Avienus:|Avienus
2.2.10|Hic Evangelus:|Evangelus
2.2.11|Eusebius deinde:|Eusebius
2.2.12|Inter haec … sileret:|Evangelus
2.2.13|Tunc Servius, … animavit.|Servius
2.2.14||Macrobius
2.2.15|Post hunc Horus quoque:|Horus
2.2.16|Orta ex … Symmachus ait:|Symmachus
2.3.1|Tum omnibus … incipit:|Symmachus
2.3.14|Dicente adhuc … solet:|Avienus
2.3.15|Et Horus:|Horus
2.3.16|Reticente Avieno Symmachus:|Symmachus
2.4.1|Et ille:|Avienus
2.5.1|Hortantibusque omnibus, … orsus est.|Avienus
2.8.1||Macrobius
2.8.2|Et Flavianus:|Flavianus
2.8.3|Et Albinus:|Caecina Albinus
2.8.4|Et Evangelus:|Evangelus
2.8.5|Tunc Eustathius:|Eustathius
3.1.1||Praetextatus
3.10.1|Hic cum … vulnera.|Evangelus
3.10.5|Ad haec Praetextatus renidens:|Praetextatus
3.11.1|Subiecit Evangelus:|Evangelus
3.11.4||Praetextatus
3.12.1||Evangelus
3.12.3||Praetextatus
3.12.10|Tunc Evangelus:|Evangelus
3.13.1||Caecina Albinus
3.14.1|Subiecit Furius … peritus:|Furius Albinus
3.14.1|Et Caecina:|Caecina Albinus
3.14.2|Et Furius sic ingressus est:|Furius Albinus
3.18.1|Adhuc dicente … nuces:|Symmachus
3.18.2|Et Servius:|Servius
3.20.8|Inter haec Praetextatus:|Praetextatus
3.20.8|Atque ita facta discessio est.|Macrobius
4.1.1||Eusebius
5.1.1||Macrobius
5.1.2|Et Avienus:|Avienus
5.1.3||Eusebius
5.1.6|Respondit Avienus:|Avienus
5.1.7||Eusebius
5.2.1|Tunc Evangelus inridenti similis:|Evangelus
5.2.2|Et Eustathius:|Eustathius
5.2.3|Et Praetextatus:|Praetextatus
5.2.3|Omnes Praetextatum … provocaverunt.|Macrobius
5.2.4|Ille sic incipit:|Eustathius
5.3.16||Avienus
5.3.17||Eustathius
5.3.17|Cumque Symmachi … inspiceret, et:|Eustathius
5.4.1|Et cum … exorsus est:|Eustathius
6.1.1|Hic Praetextatus:|Praetextatus
6.1.2|Cumque omnibus … Furius Albinus:|Furius Albinus
6.4.1|Tum Caecina:|Caecina Albinus
6.6.1|Placuit universis … annotaret.|Macrobius
6.6.2|Ille sic incipit:|Servius
6.7.1|Cum Servius … videns:|Praetextatus
6.7.2|Eustathius:|Eustathius
6.7.3|Et Praetextatus:|Praetextatus
6.7.4|Tunc Avienus, … Servium:|Avienus
6.7.7|Et Servius:|Servius
6.8.1||Avienus
6.8.2|Respondit Servius|Servius
6.8.7|Subiecit Avienus:|Avienus
6.8.8|Et Servius:|Servius
6.8.14|Hic Avienus rursus interrogat:|Avienus
6.8.15|Ad haec Servius:|Servius
6.9.1||Avienus
6.9.4|Tum Servius:|Servius
6.9.8|Iterum quaerit Avienus|Avienus
6.9.9||Servius
6.9.13|Subiecit Avienus:|Avienus
7.1.1|Primis mensis … Praetextatus:|Praetextatus
7.1.2|Et Symmachus:|Symmachus
7.1.5|Ad haec Eustathius:|Eustathius
7.1.8|Tunc Furius:|Furius Albinus
7.1.9|Et Eustathius:|Eustathius
7.2.1|Et Avienus:|Avienus
7.2.2||Eustathius
7.3.1|Haec dicentem … Avienus:|Avienus
7.3.1|Omnibusque ad … contexuit:|Eustathius
7.4.1|Et Praetextatus:|Praetextatus
7.4.2||Macrobius
7.4.3|Tum ille:|Praetextatus
7.4.4||Disarius
7.5.1|Haec cum … exclamavit:|Evangelus
7.5.3|Et Symmachus:|Symmachus
7.5.5|Ille diu … succubuit:|Eustathius
7.5.33|His favorabiliter exceptis Disarius:|Disarius
7.6.1|Post haec Flavianus:|Flavianus
7.6.16|Tum ille:|Disarius
7.7.1|Probata omnibus … Symmachus:|Symmachus
7.7.2|Ad haec Horus:|Horus
7.7.8|Ad haec renidens Symmachus:|Symmachus
7.7.15|Ad haec Disarius:|Disarius
7.8.1|Post haec Furius Albinus:|Furius Albinus
7.8.2|Et Disarius:|Disarius
7.8.4||Furius Albinus
7.8.5||Disarius
7.8.7|Cumque Furius … obiecit:|Caecina Albinus
7.8.8|Et Disarius:|Disarius
7.8.9|Caecina subiecit:|Caecina Albinus
7.8.10|Ad hoc Disarius:|Disarius
7.8.12||Caecina Albinus
7.8.13|Et Disarius:|Disarius
7.8.14||Caecina Albinus
7.8.15||Disarius
7.9.1|Interpellat Euangelus … et:|Evangelus
7.9.3|Ad haec Disarius:|Disarius
7.9.8|[Et Euangelus:]|Evangelus
7.9.9||Disarius
7.9.9|^Ecce iam|Evangelus
7.9.10|Et Disarius renidens:|Disarius
7.9.26||Evangelus
7.9.27|Eustathius:|Eustathius
7.10.1||Eusebius
7.10.2|Et Disarius:|Disarius
7.10.2|^Et si pars|Eusebius
7.10.3||Disarius
7.10.4||Eusebius
7.10.5|Ille respondit:|Disarius
7.10.7||Eusebius
7.10.8||Disarius
7.10.12|Et Eusebius:|Eusebius
7.10.13||Disarius
7.11.1||Macrobius
7.11.2|Et Disarius:|Disarius
7.11.3|Cumque diutule … excitaret:|Servius
7.11.4|Et ille:|Disarius
7.11.6|Addit Servius:|Servius
7.11.6|Et Disarius:|Disarius
7.11.7|Idem refert:|Servius
7.11.7|^Nec hoc,|Disarius
7.11.10||Macrobius
7.12.1|Tunc Avienus:|Avienus
7.12.3|Et Disarius:|Disarius
7.12.6||Avienus
7.12.7||Disarius
7.12.8||Avienus
7.12.8|Ad hoc Disarius:|Disarius
7.12.9||Avienus
7.12.10||Disarius
7.12.11||Avienus
7.12.12||Disarius
7.12.13|Rursus ait Avienus:|Avienus
7.12.14|Nec cunctatus Disarius ait:|Disarius
7.12.17|Adiecit Avienus:|Avienus
7.12.17|Et ille:|Disarius
7.12.18||Avienus
7.12.19||Disarius
7.12.20||Avienus
7.12.20|Et Disarius:|Disarius
7.12.21||Avienus
7.12.21|^Brevis est,|Disarius
7.12.22||Avienus
7.12.23|Et ille:|Disarius
7.12.24||Avienus
7.12.25|Et Disarius:|Disarius
7.12.28||Avienus
7.12.29|Ad haec Disarius:|Disarius
7.12.38||Avienus
7.12.38|Respondit Disarius:|Disarius
7.13.1|Successit Horus et:|Horus
7.13.2|Et ille:|Disarius
7.13.6||Macrobius
7.13.7|Hinc Horo … et:|Horus
7.13.8|Et Disarius:|Disarius
7.13.9|Et Horus:|Horus
7.13.11|Inter haec Caecina Albinus:|Caecina Albinus
7.13.17|Inter haec … reversus:|Horus
7.13.19||Disarius
7.13.21|Cumque Horus … ait:|Eustathius
7.14.2|Et Disarius:|Disarius
7.14.5|Ad haec renidens Eustathius:|Eustathius
7.15.1|His dictis … subiecit:|Disarius
7.15.14|Ad haec … commotior:|Eustathius
7.16.1|Inter haec … inludens:|Evangelus
7.16.2||Disarius
7.16.15|Et Evangelus:|Evangelus
7.16.17||Disarius
7.16.19|His dictis … intuens:|Evangelus
7.16.20||Eustathius
''',
  ),
};
