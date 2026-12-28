// Made by tool/generate_works.py. Do not change by hand.

const rows = r'''
ganjoor.khayyam.robaee	fa	61	Omar Khayyam	Rubaiyat	رباعیات، خیام نیشابوری	ganjoor/khayyam-robaee.xml
ganjoor.khayyam.nouroozname	fa	131	Omar Khayyam	Nowruznameh (ascribed)	نوروزنامه، خیام نیشابوری	ganjoor/khayyam-nouroozname.xml
ganjoor.saadi.golestan	fa	418	Saadi	Golestan	گلستان، سعدی شیرازی	ganjoor/saadi-golestan.xml
ganjoor.saadi.divan	fa	1137	Saadi	Divan	دیوان اشعار، سعدی شیرازی	ganjoor/saadi-divan.xml
ganjoor.saadi.mavaez	fa	605	Saadi	Mavaʿez	مواعظ، سعدی شیرازی	ganjoor/saadi-mavaez.xml
ganjoor.saadi.nasr	fa	106	Saadi	Prose treatises	رسائل نثر، سعدی شیرازی	ganjoor/saadi-nasr.xml
ganjoor.saadi.majales5	fa	78	Saadi	Majales-e Panjganeh	مجالس پنجگانه، سعدی شیرازی	ganjoor/saadi-majales5.xml
ganjoor.moulavi.fhmfh	fa	596	Jalāl al-Dīn Rūmī	Fihi Ma Fihi	فیه ما فیه، مولوی	ganjoor/moulavi-fhmfh.xml
ganjoor.moulavi.7m	fa	293	Jalāl al-Dīn Rūmī	Majales-e Sabʿeh	مجالس سبعه، مولوی	ganjoor/moulavi-7m.xml
ganjoor.attar.manteghotteyr	fa	681	Attar of Nishapur	Manteq al-Teyr (The Conference of the Birds)	منطق‌الطیر، عطار نیشابوری	ganjoor/attar-manteghotteyr.xml
ganjoor.attar.tazkerat-ol-ouliya	fa	2110	Attar of Nishapur	Tazkerat al-Owliya (Lives of the Saints)	تذکرة الأولیاء، عطار نیشابوری	ganjoor/attar-tazkerat-ol-ouliya.xml
ganjoor.ghazzali.kimia	fa	2680	Al-Ghazali	Kimiya-ye Saʿadat (The Alchemy of Happiness)	کیمیای سعادت، محمد غزالی	ganjoor/ghazzali-kimia.xml
ganjoor.ghazzali.pandname	fa	54	Al-Ghazali	Pandnameh	پندنامه، محمد غزالی	ganjoor/ghazzali-pandname.xml
ganjoor.beyhaghi.tarikh	fa	2082	Abuʾl-Fazl Beyhaqi	Tarikh-e Beyhaqi	تاریخ بیهقی، ابوالفضل بیهقی	ganjoor/beyhaghi-tarikh.xml
ganjoor.keikavus.ghaboosname	fa	485	Keykavus	Qabusnameh	قابوس‌نامه، عنصرالمعالی کیکاووس	ganjoor/keikavus-ghaboosname.xml
ganjoor.meybodi.kashfol-asrar	fa	20188	Rashid al-Din Meybodi	Kashf al-Asrar va ʿOddat al-Abrar	تفسیر کشف الاسرار و عدة الابرار، رشیدالدین میبدی	ganjoor/meybodi-kashfol-asrar.xml
ganjoor.eynolghozat.tamhidat	fa	577	ʿAyn al-Quzat Hamadani	Tamhidat	تمهیدات، عین‌القضات همدانی	ganjoor/eynolghozat-tamhidat.xml
ganjoor.eynolghozat.lavayeh	fa	286	ʿAyn al-Quzat Hamadani	Lavayeh	لوایح، عین‌القضات همدانی	ganjoor/eynolghozat-lavayeh.xml
ganjoor.abdullah.monajat	fa	109	Khwaja ʿAbdullah Ansari	Monajatnameh	مناجات نامه، خواجه عبدالله انصاری	ganjoor/abdullah-monajat.xml
ganjoor.abdullah.tabaghat	fa	832	Khwaja ʿAbdullah Ansari	Tabaqat al-Sufiyyeh	طبقات الصوفیه - امالی پیر هرات، خواجه عبدالله انصاری	ganjoor/abdullah-tabaghat.xml
ganjoor.abdullah.100meydan	fa	117	Khwaja ʿAbdullah Ansari	Sad Meydan	صد میدان، خواجه عبدالله انصاری	ganjoor/abdullah-100meydan.xml
ganjoor.abdullah.mavaez	fa	64	Khwaja ʿAbdullah Ansari	Mavaʿez	مواعظ، خواجه عبدالله انصاری	ganjoor/abdullah-mavaez.xml
ganjoor.abdullah.maghamat	fa	31	Khwaja ʿAbdullah Ansari	Maqamat	مقامات، خواجه عبدالله انصاری	ganjoor/abdullah-maghamat.xml
ganjoor.aroozi.4maghale	fa	271	Nezami ʿAruzi	Chahar Maqaleh	چهارمقاله، نظامی عروضی	ganjoor/aroozi-4maghale.xml
ganjoor.varavini.marzbanname	fa	811	Saʿd al-Din Varavini	Marzbannameh	مرزبان‌نامه، سعدالدین وراوینی	ganjoor/varavini-marzbanname.xml
ganjoor.asadi.garshaspname	fa	1227	Asadi Tusi	Garshaspnameh	گرشاسپ‌نامه، اسدی توسی	ganjoor/asadi-garshaspname.xml
ganjoor.valad.valadname	fa	1291	Sultan Valad	Valadnameh	ولدنامه، سلطان ولد	ganjoor/valad-valadname.xml
ganjoor.valad.divan	fa	2010	Sultan Valad	Divan	دیوان اشعار، سلطان ولد	ganjoor/valad-divan.xml
ganjoor.valad.entehaname	fa	1156	Sultan Valad	Entehanameh	انتهانامه، سلطان ولد	ganjoor/valad-entehaname.xml
ganjoor.valad.robabname	fa	1343	Sultan Valad	Robabnameh	رباب‌نامه، سلطان ولد	ganjoor/valad-robabname.xml
ganjoor.khajenasir.akhlagh	fa	725	Nasir al-Din Tusi	Akhlaq-e Naseri	اخلاق ناصری، خواجه نصیرالدین طوسی	ganjoor/khajenasir-akhlagh.xml
ganjoor.khajenasir.osaf	fa	111	Nasir al-Din Tusi	Owsaf al-Ashraf	اوصاف الاشراف، خواجه نصیرالدین طوسی	ganjoor/khajenasir-osaf.xml
ganjoor.khajenasir.mohtashami	fa	916	Nasir al-Din Tusi	Akhlaq-e Mohtashami	اخلاق محتشمی، خواجه نصیرالدین طوسی	ganjoor/khajenasir-mohtashami.xml
ganjoor.khajenasir.meyar	fa	310	Nasir al-Din Tusi	Meʿyar al-Ashʿar	معیار الاشعار، خواجه نصیرالدین طوسی	ganjoor/khajenasir-meyar.xml
ganjoor.zahiri.sendbad	fa	543	Zahiri Samarqandi	Sendbadnameh	سندبادنامه، ظهیری سمرقندی	ganjoor/zahiri-sendbad.xml
ganjoor.jami.divanj	fa	2659	Jami	Divan	دیوان اشعار، جامی	ganjoor/jami-divanj.xml
ganjoor.jami.baharestan	fa	305	Jami	Baharestan	بهارستان، جامی	ganjoor/jami-baharestan.xml
ganjoor.jami.nafahat	fa	1956	Jami	Nafahat al-Ons	نفحات الأنس، جامی	ganjoor/jami-nafahat.xml
ganjoor.naserkhosro.vajh-e-din	fa	628	Naser Khosrow	Vajh-e Din	وجه دین، ناصرخسرو	ganjoor/naserkhosro-vajh-e-din.xml
ganjoor.naserkhosro.jame-ol-hekmatayn	fa	577	Naser Khosrow	Jameʿ al-Hekmateyn	جامع الحکمتین، ناصرخسرو	ganjoor/naserkhosro-jame-ol-hekmatayn.xml
ganjoor.naserkhosro.khan-ekhvan	fa	654	Naser Khosrow	Khan al-Ekhvan	خوان الاخوان، ناصرخسرو	ganjoor/naserkhosro-khan-ekhvan.xml
ganjoor.naserkhosro.zad	fa	1107	Naser Khosrow	Zad al-Mosaferin	زاد المسافرین، ناصرخسرو	ganjoor/naserkhosro-zad.xml
ganjoor.hoseyni.kanzorromooz	fa	82	Amir Hoseyni Heravi	Kanz al-Romuz	کنز الرموز، امیر حسینی هروی	ganjoor/hoseyni-kanzorromooz.xml
ganjoor.hoseyni.zadolmosaferin	fa	186	Amir Hoseyni Heravi	Zad al-Mosaferin	زادالمسافرین، امیر حسینی هروی	ganjoor/hoseyni-zadolmosaferin.xml
ganjoor.hoseyni.siname	fa	194	Amir Hoseyni Heravi	Sinameh	سی نامه، امیر حسینی هروی	ganjoor/hoseyni-siname.xml
ganjoor.mmon.asrar-ot-touhid	fa	849	Mohammad ebn-e Monavvar	Asrar al-Towhid	اسرار التوحید، محمد بن منور	ganjoor/mmon-asrar-ot-touhid.xml
ganjoor.ghatran.divan	fa	1526	Qatran Tabrizi	Divan	دیوان اشعار، قطران تبریزی	ganjoor/ghatran-divan.xml
ganjoor.soozani.divan	fa	1365	Suzani Samarqandi	Divan	دیوان اشعار، سوزنی سمرقندی	ganjoor/soozani-divan.xml
ganjoor.ebneyamin.divan	fa	2199	Ibn Yamin	Divan	دیوان اشعار، ابن یمین	ganjoor/ebneyamin-divan.xml
ganjoor.obeyd.aa	fa	68	ʿObeyd Zakani	Akhlaq al-Ashraf	اخلاق الاشراف، عبید زاکانی	ganjoor/obeyd-aa.xml
ganjoor.dowlatshah.tazkera	fa	1376	Dowlatshah Samarqandi	Tazkerat al-Shoʿara	تذکرة الشعراء، دولتشاه سمرقندی	ganjoor/dowlatshah-tazkera.xml
ganjoor.abbadi.managheb-o-sufieh	fa	188	Qotb al-Din ʿAbbadi	Manaqeb al-Sufiyyeh	مناقب الصوفیه، عبادی مروزی	ganjoor/abbadi-managheb-o-sufieh.xml
ganjoor.baha.maaref	fa	407	Bahaʾ al-Din Valad	Maʿaref	معارف، بهاء ولد	ganjoor/baha-maaref.xml
ganjoor.osmani.qushayriyya	fa	1262	Al-Qushayri	Resaleh-ye Qosheyriyyeh, the old Persian translation	برگردان رسالهٔ قشیریه، ابوعلی عثمانی	ganjoor/osmani-qushayriyya.xml
ganjoor.daghighi.parakande	fa	22	Daqiqi	Scattered verses	ابیات پراکنده، دقیقی	ganjoor/daghighi-parakande.xml
''';
