part of '../catalogue.dart';

const _eiwOpenItiMirror =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
    '124ccde40b3fb6f51571eed526ebfb6fefcdcbf5/';

// Optional Tier B downloads only. No corpus bytes or prebuilt packs in the app.
CatalogueEntry _openItiReading({
  required String id,
  required String author,
  required String title,
  required String repo,
  required String revision,
  required String file,
  required String digest,
  required int size,
  String? mirror,
  String? editionLabel,
  String? sourceReview,
}) {
  final [writer, work, _, ...] = file.split('.');
  final path = 'OpenITI/$repo/$revision/data/$writer/$writer.$work/$file';
  final download = mirror == null
      ? raw(path)
      : Uri.parse('$_eiwOpenItiMirror$mirror');
  return CatalogueEntry(
    size / 1000000,
    () => PackInfo(
      id: 'openiti-$id',
      title: title,
      author: author,
      language: 'ar',
      edition: editionLabel ?? 'OpenITI · $file',
      revision: revision,
      notes: [if (sourceReview != null) sourceReview],
      licence: Licence.parse('CC-BY-NC-SA-4.0'),
      attribution: 'OpenITI · $file · CC BY-NC-SA 4.0 · mARkdown → CrispFolio',
      source:
          'https://github.com/OpenITI/$repo/blob/$revision/data/$writer/$writer.$work/$file',
    ),
    (info, fetch) async {
      final bytes = await fetch.bytes(download);
      if (bytes.length != size || sha256.convert(bytes).toString() != digest) {
        throw FormatException(
          'The text differs from the verified copy of ${info.title}',
        );
      }
      return importOpenIti(utf8.decode(bytes), info);
    },
  );
}

final _openItiReadings = [
  if (!storeBuild)
    _openItiReading(
      id: 'eiw-adab-al-nufus',
      author: 'al-Ḥāriṯ al-Muḥāsibī',
      title: 'Adab al-nufūs',
      repo: 'RELEASE',
      revision: 'cfc4157a3cf2054c0888f133970a4eaa3e22e58c',
      file: '0243HarithMuhasibi.AdabNufus.JK000850-ara1',
      mirror: 'authors/al-muhasibi/works/adab-al-nufus/eiw-openiti-d53b757dc48f/original.txt',
      editionLabel: 'ʿAbd al-Qādir Aḥmad ʿAṭā, Dār al-Ǧīl, Beirut 1984',
      sourceReview:
          'OpenITI cleaned primary text; independent print collation pending.',
      digest:
          'd53b757dc48fa65676e3a6776a3c670e7a6e4e05a237712b1e0fe07c8416e60b',
      size: 226086,
    ),
  if (!storeBuild)
    _openItiReading(
      id: 'eiw-maiyyat-al-aql',
      author: 'al-Ḥāriṯ al-Muḥāsibī',
      title: 'Māʾiyyat al-ʿaql',
      repo: 'RELEASE',
      revision: 'cfc4157a3cf2054c0888f133970a4eaa3e22e58c',
      file: '0243HarithMuhasibi.MaiyyatCaql.JK000802-ara1',
      mirror: 'authors/al-muhasibi/works/maiyyat-al-aql/eiw-openiti-bf33b07f0d3e/original.txt',
      editionLabel: 'Ḥusayn al-Qūwatlī, Dār al-Kindī / Dār al-Fikr, Beirut, 2nd ed., 1398 AH',
      sourceReview:
          'OpenITI cleaned primary text; independent print collation pending.',
      digest:
          'bf33b07f0d3e9f26c193ecaca254c370c033846d8e2025ad74dc09e1fdff2287',
      size: 43225,
    ),
  if (!storeBuild)
    _openItiReading(
      id: 'eiw-jima-al-ilm',
      author: 'Muḥammad ibn Idrīs al-Šāfiʿī',
      title: 'Ǧimāʿ al-ʿilm',
      repo: 'RELEASE',
      revision: 'cfc4157a3cf2054c0888f133970a4eaa3e22e58c',
      file: '0204Shafici.JimacCilm.JK000249-ara1',
      mirror: 'authors/al-shafii/works/jima-al-ilm/eiw-openiti-1836840993df/original.txt',
      editionLabel: 'Dār al-Kutub al-ʿIlmiyya, Beirut, 1st ed., 1405 AH',
      sourceReview:
          'OpenITI cleaned primary text; independent print collation pending.',
      digest:
          '1836840993dfb3c57c3e3b152ad8c63b1e36f47e1c82c9043774178baec4eccd',
      size: 108170,
    ),
  if (!storeBuild)
    _openItiReading(
      id: 'eiw-al-sunan-al-mathura',
      author: 'Muḥammad ibn Idrīs al-Šāfiʿī',
      title: 'al-Sunan al-maʾṯūra',
      repo: 'RELEASE',
      revision: 'cfc4157a3cf2054c0888f133970a4eaa3e22e58c',
      file: '0204Shafici.SunanMathura.JK000677-ara1',
      mirror: 'authors/al-shafii/works/al-sunan-al-mathura/eiw-openiti-fc756c45abb3/original.txt',
      editionLabel: 'ʿAbd al-Muʿṭī Amīn Qalʿaǧī, Dār al-Maʿrifa, Beirut, 1st ed., 1406 AH',
      sourceReview:
          'OpenITI cleaned primary text; independent print collation pending.',
      digest:
          'fc756c45abb31d38d94d84437beebb75e00a5be4548957a85ea268fbbfd1aaa4',
      size: 418039,
    ),
  if (!storeBuild)
    _openItiReading(
      id: 'eiw-kitab-al-amthal-abu-ubayd',
      author: 'Abū ʿUbayd al-Qāsim ibn Sallām',
      title: 'Kitāb al-amṯāl',
      repo: 'RELEASE',
      revision: 'cfc4157a3cf2054c0888f133970a4eaa3e22e58c',
      file: '0224QasimIbnSallam.Amthal.Shamela0000135-ara1',
      mirror: 'authors/abu-ubayd/works/kitab-al-amthal-abu-ubayd/eiw-openiti-f413feb4750a/original.txt',
      editionLabel:
          'ʿAbd al-Maǧīd Qaṭāmiš, Dār al-Maʾmūn li-l-Turāṯ, 1st ed., 1980',
      sourceReview:
          'OpenITI cleaned primary text; independent print collation pending.',
      digest:
          'f413feb4750ab50982381f3ef3830443d4c73347ea8a73364b8f43b0895b0dd8',
      size: 419869,
    ),
  if (!storeBuild)
    _openItiReading(
      id: 'eiw-al-dalil-al-kabir',
      author: 'al-Qāsim al-Rassī',
      title: 'al-Dalīl al-kabīr',
      repo: 'RELEASE',
      revision: 'cfc4157a3cf2054c0888f133970a4eaa3e22e58c',
      file: '0246QasimRassi.DalilKabir.Zaydiyya0000075BK1-ara1',
      mirror: 'authors/al-qasim-al-rassi/works/al-dalil-al-kabir/eiw-openiti-c2cfea171a98/original.txt',
      editionLabel: 'Zaydiyya electronic Majmūʿ, individual treatise; print edition unconfirmed',
      sourceReview:
          'OpenITI cleaned primary text; independent print collation pending.',
      digest:
          'c2cfea171a9825d4f85baf3a61851d2f72b2627730be5943a3289db17fbb871e',
      size: 134368,
    ),
  if (!storeBuild)
    _openItiReading(
      id: 'eiw-refutation-of-ibn-al-muqaffa',
      author: 'al-Qāsim al-Rassī',
      title: 'al-Radd ʿalā Ibn al-Muqaffaʿ',
      repo: 'RELEASE',
      revision: 'cfc4157a3cf2054c0888f133970a4eaa3e22e58c',
      file: '0246QasimRassi.RaddCalaZindiq.Zaydiyya0000075BK4-ara1',
      mirror: 'authors/al-qasim-al-rassi/works/refutation-of-ibn-al-muqaffa/eiw-openiti-e76ad016a628/original.txt',
      editionLabel: 'Zaydiyya electronic Majmūʿ, individual treatise; print edition unconfirmed',
      sourceReview:
          'OpenITI cleaned primary text; independent print collation pending.',
      digest:
          'e76ad016a628ac35d73d36eab280ce9977eaf5728422bc249877549ec6c73a84',
      size: 136563,
    ),
  if (!storeBuild)
    _openItiReading(
      id: 'eiw-kitab-al-adl-wa-l-tawhid',
      author: 'al-Hādī ilā l-Ḥaqq Yaḥyā ibn al-Ḥusayn',
      title: 'Kitāb al-ʿadl wa-l-tawḥīd',
      repo: 'RELEASE',
      revision: 'cfc4157a3cf2054c0888f133970a4eaa3e22e58c',
      file:
          '0298HadiIlaHaqqYahya.CadlWaTawhid.Zaydiyya0000076BK2-ara1.completed',
      mirror: 'authors/al-hadi-yahya/works/kitab-al-adl-wa-l-tawhid/eiw-openiti-a2d999c505f9/original.txt',
      editionLabel: 'Majd al-Dīn al-Muʾayyadī edition, Zaydiyya electronic Majmūʿ; pagination differs from known reprints',
      sourceReview:
          'OpenITI cleaned primary text; independent print collation pending.',
      digest:
          'a2d999c505f98b70702e5d5c8cbb57b9fbbd2d4524853754e2943f788b098fb3',
      size: 97840,
    ),
  if (!storeBuild)
    _openItiReading(
      id: 'eiw-kitab-usul-al-din',
      author: 'al-Hādī ilā l-Ḥaqq Yaḥyā ibn al-Ḥusayn',
      title: 'Kitāb uṣūl al-dīn',
      repo: 'RELEASE',
      revision: 'cfc4157a3cf2054c0888f133970a4eaa3e22e58c',
      file: '0298HadiIlaHaqqYahya.UsulDin.Zaydiyya0000076BK9-ara1.completed',
      mirror: 'authors/al-hadi-yahya/works/kitab-usul-al-din/eiw-openiti-d1a562141bab/original.txt',
      editionLabel: 'Majd al-Dīn al-Muʾayyadī edition, Zaydiyya electronic Majmūʿ; pagination differs from known reprints',
      sourceReview:
          'OpenITI cleaned primary text; independent print collation pending.',
      digest:
          'd1a562141babf331e7902779f3de520f9c74a291325db4dfb1125c8f76c80dd9',
      size: 17604,
    ),
  if (!storeBuild)
    _openItiReading(
      id: 'eiw-risala-fi-al-hakamayn',
      author: 'al-Ǧāḥiẓ',
      title: 'Risāla fī l-ḥakamayn wa-taṣwīb ʿAlī',
      repo: 'RELEASE',
      revision: 'cfc4157a3cf2054c0888f133970a4eaa3e22e58c',
      file: '0255Jahiz.HakamaynWaTaswibCali.Shamela0010709BK3-ara2.mARkdown',
      mirror: 'authors/al-jahiz/works/risala-fi-al-hakamayn/eiw-openiti-67561804a59c/original.txt',
      editionLabel: 'al-Rasāʾil al-siyāsiyya, Dār wa-Maktabat al-Hilāl, Beirut, pp. 337–399; source marks lacunae',
      sourceReview:
          'OpenITI cleaned primary text; independent print collation pending.',
      digest:
          '67561804a59cd493320324acdc3edd3261073ebcb7334a0012a271dc11c9650d',
      size: 165824,
    ),
  if (!storeBuild)
    _openItiReading(
      id: 'eiw-risalat-al-futya',
      author: 'al-Ǧāḥiẓ',
      title: 'Risālat al-futyā',
      repo: 'RELEASE',
      revision: 'cfc4157a3cf2054c0888f133970a4eaa3e22e58c',
      file: '0255Jahiz.Futya.Shamela0010670BK10-ara2.mARkdown',
      mirror: 'authors/al-jahiz/works/risalat-al-futya/eiw-openiti-71e8104b4842/original.txt',
      editionLabel: 'al-Rasāʾil al-adabiyya, Dār wa-Maktabat al-Hilāl, Beirut, 2nd ed., 1423 AH, pp. 245–253',
      sourceReview:
          'OpenITI cleaned primary text; independent print collation pending.',
      digest:
          '71e8104b48425e08d32c6b6628656505c28ecc8d9f27437a68e812261c197a5b',
      size: 13865,
    ),
  if (!storeBuild)
    _openItiReading(
      id: 'eiw-asl',
      author: 'Muḥammad ibn al-Ḥasan al-Šaybānī',
      title: 'كتاب الأصل · Kitāb al-Aṣl',
      repo: 'RELEASE',
      revision: 'cfc4157a3cf2054c0888f133970a4eaa3e22e58c',
      file: '0189MuhammadShaybani.Asl.Sham19Y0014285-ara1.mARkdown',
      mirror: 'authors/al-shaybani/works/al-asl/eiw-openiti-bb0f57311ee2/original.txt',
      digest:
          'bb0f57311ee26a7dca2559c63da632176ad43e8a08cbd446d1f9d4d2f1cb4773',
      size: 13241456,
    ),
  if (!storeBuild)
    _openItiReading(
      id: 'eiw-umm',
      author: 'Muḥammad ibn Idrīs al-Šāfiʿī',
      title: 'الأم · al-Umm',
      repo: 'RELEASE',
      revision: 'cfc4157a3cf2054c0888f133970a4eaa3e22e58c',
      file: '0204Shafici.Umm.JK000147-ara1',
      mirror: 'authors/al-shafii/works/al-umm/eiw-openiti-9e5e2a1c82a5/original.txt',
      digest:
          '9e5e2a1c82a59d0c05f3b3bd697e94bce968571e7cf720a3de3c3667786948ff',
      size: 10828604,
    ),
  if (!storeBuild)
    _openItiReading(
      id: 'eiw-gharib-hadith',
      author: 'Abū ʿUbayd al-Qāsim ibn Sallām',
      title: 'غريب الحديث · Ġarīb al-ḥadīṯ',
      repo: 'RELEASE',
      revision: 'cfc4157a3cf2054c0888f133970a4eaa3e22e58c',
      file: '0224QasimIbnSallam.GharibHadith.JK000718-ara1',
      mirror: 'authors/abu-ubayd/works/gharib-al-hadith/eiw-openiti-3d3ddc5fdfd3/original.txt',
      digest:
          '3d3ddc5fdfd36be3681fa95bb1d75e44e0c752b774b49fc55eae327e3e263637',
      size: 1505848,
    ),
  if (!storeBuild)
    _openItiReading(
      id: 'eiw-rassi-nasara',
      author: 'al-Qāsim al-Rassī',
      title: 'الرد على النصارى · al-Radd ʿalā l-Naṣārā',
      repo: 'RELEASE',
      revision: 'cfc4157a3cf2054c0888f133970a4eaa3e22e58c',
      file: '0246QasimRassi.RaddCalaNasara.Zaydiyya0000075BK5-ara1',
      mirror: 'authors/al-qasim-al-rassi/works/al-radd-ala-al-nasara/eiw-openiti-7deb8c71540e/original.txt',
      digest:
          '7deb8c71540ee41e65d90c82207dfa1a20171863eaa5f7ebdaf72ba23eb1eab0',
      size: 93145,
    ),
  _openItiReading(
    id: 'fihrist',
    author: 'Ibn al-Nadīm',
    title: 'كتاب الفهرست · Kitāb al-Fihrist',
    repo: '0400AH',
    revision: 'dd614f4faa317f66cec1d29ccba85c3ba3024726',
    file: '0385IbnNadim.Fihrist.GRAR000030-ara1',
    digest: 'c6c484df3e20f45258baab9d456223ebd31d2d66082357a141ba2d656b8bcce9',
    size: 1174283,
  ),
  _openItiReading(
    id: 'quduri',
    author: 'Abū l-Ḥusayn al-Qudūrī',
    title: 'مختصر القدوري · Muḫtaṣar al-Qudūrī',
    repo: '0450AH',
    revision: '00b7d8db5f29520b8041900c25daa218cd48b8bd',
    file: '0428AbuHusaynQuduri.Mukhtasar.Sham19Y0124336-ara1',
    digest: '263bf89306d88233e8c38cfd238bbc2047ef61cf1d4b8a9ac74a80a87aaa93e8',
    size: 408768,
  ),
  _openItiReading(
    id: 'bidaya',
    author: 'Ibn Rušd',
    title: 'بداية المجتهد ونهاية المقتصد · Bidāyat al-muǧtahid wa-nihāyat al-muqtaṣid',
    repo: '0600AH',
    revision: 'b9d1ba7f5ebe8250b4a3df6f4e54d51eb2806b1f',
    file: '0595IbnRushdHafid.BidayatMujtahid.Shamela0021739-ara1',
    digest: '7a389748e82a45fddddfecc0165196b64442c362f52163eac1e58579f38e70b5',
    size: 3034431,
  ),
  _openItiReading(
    id: 'umdat-fiqh',
    author: 'Ibn Qudāma',
    title: 'عمدة الفقه · ʿUmdat al-fiqh',
    repo: '0625AH',
    revision: 'b342ddefaa277e3b0e21c1f4cb82be8733d65cf1',
    file: '0620IbnQudamaMaqdisi.CumdatFiqh.Shamela0011315-ara1',
    digest: '46a47285cf2cf1796a675853df7c5d6d69de7084666064dba6b596cf4863cd84',
    size: 277959,
  ),
  _openItiReading(
    id: 'minhaj',
    author: 'al-Nawawī',
    title: 'منهاج الطالبين · Minhāǧ al-ṭālibīn',
    repo: '0700AH',
    revision: '392e5507e87835ec4ecde5bb7845010074dea245',
    file: '0676Nawawi.MinhajTalibin.Shamela0012096-ara1',
    digest: 'cc3f7c36724bd8eea64efb2af1a20dbe5013b4caa7a965fe3be652d2b02b16d2',
    size: 728025,
  ),
  _openItiReading(
    id: 'asfar',
    author: 'Mullā Ṣadrā',
    title: 'الحكمة المتعالية في الأسفار العقلية الأربعة · al-Ḥikma al-mutaʿāliya fī l-asfār al-ʿaqliyya al-arbaʿa',
    repo: '1050AH',
    revision: 'c8c3aaa8994443c8ceb1ded0f5e3f7a5476e000a',
    file: '1050SadrDinShirazi.HikmaMutacaliya.Shia004695Vols-ara1',
    digest: 'ac61cd6ec30156864f908e2fc6e7daecb3dd6840d7392b4baab845a92e6c5a16',
    size: 10936516,
  ),
  _openItiReading(
    id: 'mabda',
    author: 'Mullā Ṣadrā',
    title: 'المبدأ والمعاد · al-Mabdaʾ wa-l-maʿād',
    repo: '1050AH',
    revision: 'c8c3aaa8994443c8ceb1ded0f5e3f7a5476e000a',
    file: '1050SadrDinShirazi.MabdaWaMacad.Shia004704-ara1',
    digest: '7d5ecb72df7683b5c6a12a46b6bc66e6099c27ab3249cce627910b5165c78e3f',
    size: 1398533,
  ),
  _openItiReading(
    id: 'mashair',
    author: 'Mullā Ṣadrā',
    title: 'كتاب المشاعر · Kitāb al-Mašāʿir',
    repo: '1050AH',
    revision: 'c8c3aaa8994443c8ceb1ded0f5e3f7a5476e000a',
    file: '1050SadrDinShirazi.Mashacir.Shia004705-ara1',
    digest: '586b6489c04fe85223085290768092428c427778c079f0b010bbdd4afbdf8031',
    size: 133756,
  ),
  _openItiReading(
    id: 'jawhar',
    author: 'ʿAbd al-Ġanī al-Nābulusī',
    title: 'الجوهر الكلي شرح عمدة المصلي · al-Ǧawhar al-kullī šarḥ ʿUmdat al-muṣallī',
    repo: '1150AH',
    revision: '5405cc44f3e6d6abc352f1cf195d43fc2121bf71',
    file: '1143CabdGhaniNabulusi.JawharKulli.ShamAY0036552-ara1',
    digest: '8b58711f7da30ddab7a0ddabb9c44a6d2eb71a36426a1565e861b9005f1ead43',
    size: 145149,
  ),
  _openItiReading(
    id: 'kashf-nur',
    author: 'ʿAbd al-Ġanī al-Nābulusī',
    title: 'كشف النور · Kašf al-nūr',
    repo: '1150AH',
    revision: '5405cc44f3e6d6abc352f1cf195d43fc2121bf71',
    file: '1143CabdGhaniNabulusi.KashfNur.Shia004516-ara1',
    digest: 'dbf6fc91699e5b95d3ea02e32f1df3762e30bd8fa4f868b5e04bbcdd277ae189',
    size: 82069,
  ),
  _openItiReading(
    id: 'tatir',
    author: 'ʿAbd al-Ġanī al-Nābulusī',
    title: 'تعطير الأنام في تعبير المنام · Taʿṭīr al-anām fī taʿbīr al-manām',
    repo: '1150AH',
    revision: '5405cc44f3e6d6abc352f1cf195d43fc2121bf71',
    file: '1143CabdGhaniNabulusi.TactirAnam.Shamela0001217-ara1',
    digest: '51c93a0ea7088a2c82c9c61b1ad59c99066e71048592db70a4638d31abe55f48',
    size: 2371805,
  ),
  _openItiReading(
    id: 'najat',
    author: 'Ibn Sīnā',
    title: 'النجاة · al-Naǧāt',
    repo: '0450AH',
    revision: '00b7d8db5f29520b8041900c25daa218cd48b8bd',
    file: '0428IbnSina.Najat.MP002-ara1',
    digest: 'c7bb2d967a553928c13239d344e8f2ce899dfb336eb5711537694600e4cc0c39',
    size: 810778,
  ),
  _openItiReading(
    id: 'risala-qayrawani',
    author: 'Ibn Abī Zayd al-Qayrawānī',
    title: 'الرسالة · al-Risāla',
    repo: '0400AH',
    revision: 'dd614f4faa317f66cec1d29ccba85c3ba3024726',
    file: '0386IbnAbiZaydQayrawani.Risala.Shamela0011373-ara1',
    digest: 'f20a50969199e69238e87f1949a5c9a0a725d586a4ad409151363702043258ab',
    size: 230941,
  ),
  _openItiReading(
    id: 'isharat',
    author: 'Ibn Sīnā',
    title: 'الإشارات والتنبيهات · al-Išārāt wa-l-tanbīhāt (BK1)',
    repo: '0450AH',
    revision: '00b7d8db5f29520b8041900c25daa218cd48b8bd',
    file: '0428IbnSina.IsharatWaTanbihat.JK001037BK1-ara1',
    digest: '1eed626b4681150ae45725c412f3ff0a51de4524358953e9d534b1540d1dbb7c',
    size: 226647,
  ),
  _openItiReading(
    id: 'tahafut',
    author: 'Abū Ḥāmid al-Ġazālī',
    title: 'تهافت الفلاسفة · Tahāfut al-falāsifa',
    repo: '0525AH',
    revision: '54df944932a726b19c9fc93da4d68ce044a70bb6',
    file: '0505Ghazali.Tahafut.Shamela0011055-ara1',
    digest: 'be27fab1fae7e4d7cb511cbd2ed546d7c86f6317c29e7d4e14383bd58de9dfe1',
    size: 486814,
  ),
  _openItiReading(
    id: 'usul-sarakhsi',
    author: 'al-Saraḫsī',
    title: 'أصول السرخسي · Uṣūl al-Saraḫsī',
    repo: '0500AH',
    revision: 'c79a6985c2f9fca4fe062106470509bf7f8d31c9',
    file: '0483IbnAhmadSarakhsi.Usul.Shamela0006301-ara1',
    digest: 'ad362389fef14edbd095966b865fc78ad9bfc9ba126a406f047573adaa0cd411',
    size: 2163547,
  ),
  _openItiReading(
    id: 'hidaya',
    author: 'al-Marġīnānī',
    title: 'الهداية في شرح بداية المبتدي · al-Hidāya',
    repo: '0600AH',
    revision: 'b9d1ba7f5ebe8250b4a3df6f4e54d51eb2806b1f',
    file: '0593BurhanDinFarghaniMarghinani.HidayaFiSharhBidaya.Shamela0011820-ara1',
    digest: '3905f6857e80f31b3cd027d328b3374e134afb6e37cd25da336c158ac4a89539',
    size: 3377489,
  ),
  _openItiReading(
    id: 'nihaya',
    author: 'al-Ṭūsī',
    title: 'النهاية · al-Nihāya',
    repo: '0475AH',
    revision: '261c51d1e97ba6c02a35d6aeea88e91e9349f8c6',
    file: '0460ShaykhTusi.Nihaya.Shia000041-ara1',
    digest: 'cb40553112fda6c007a9d913727f7c97ee61172eacb68aabf9ba1f1b2990d08e',
    size: 1366689,
  ),
  _openItiReading(
    id: 'mustasfa',
    author: 'Abū Ḥāmid al-Ġazālī',
    title: 'المستصفى · al-Mustaṣfā',
    repo: '0525AH',
    revision: '54df944932a726b19c9fc93da4d68ce044a70bb6',
    file: '0505Ghazali.Mustasfa.Shamela0005459-ara1',
    digest: '59cda7d5424b26ab73aa2d7d8130d1fbe28fc465ab6075d759dc782ebe1697ac',
    size: 1807610,
  ),
  _openItiReading(
    id: 'sharai',
    author: 'al-Muḥaqqiq al-Ḥillī',
    title: 'شرائع الإسلام · Šarāʾiʿ al-Islām',
    repo: '0700AH',
    revision: '392e5507e87835ec4ecde5bb7845010074dea245',
    file: '0676IbnHasanMuhaqqiqHilli.SharaicIslam.Shia000057Vols-ara1',
    digest: '58b34467a95d9eb52b810881615b8b043f402c0cf409b33429e9ac99172e5837',
    size: 1840956,
  ),
  _openItiReading(
    id: 'siyasa',
    author: 'Ibn Sīnā',
    title: 'السياسة · al-Siyāsa',
    repo: '0450AH',
    revision: '00b7d8db5f29520b8041900c25daa218cd48b8bd',
    file: '0428IbnSina.Siyasa.JK001313-ara1',
    digest: '4efbb6cc51aca21735b92f7cfc9b2b72cbecbdf6cc5c865b89dae64a5d009c19',
    size: 48530,
  ),
  _openItiReading(
    id: 'taliqat',
    author: 'Ibn Sīnā',
    title: 'التعليقات · al-Taʿlīqāt',
    repo: '0450AH',
    revision: '00b7d8db5f29520b8041900c25daa218cd48b8bd',
    file: '0428IbnSina.Tacliqat.Rafed0001723-ara1',
    digest: 'c54a1da78d93c76aa3b07037b053a6ad9d353ed7878920d8d4a6a7fac76751bc',
    size: 630036,
  ),
  _openItiReading(
    id: 'shifa-ilahiyyat',
    author: 'Ibn Sīnā',
    title: 'الشفاء، الإلهيات · al-Šifāʾ, al-Ilāhiyyāt',
    repo: '0450AH',
    revision: '00b7d8db5f29520b8041900c25daa218cd48b8bd',
    file: '0428IbnSina.ShifaIlahiyyat.MP001-ara1',
    digest: '77d1ef37d3e13eaa3ae70e7ee0f483265e63a4085f51817c267156007ff9738d',
    size: 875906,
  ),
  _openItiReading(
    id: 'shifa-mantiq',
    author: 'Ibn Sīnā',
    title: 'الشفاء، المنطق · al-Šifāʾ, al-Manṭiq (نقص وتكرار)',
    repo: '0450AH',
    revision: '00b7d8db5f29520b8041900c25daa218cd48b8bd',
    file: '0428IbnSina.ShifaMantiq.JK010704-ara1.completed',
    digest: '79adac884e299bca51ed1568f793d78f29e7ce094bbc01145f7a35a7180bd900',
    size: 4265395,
  ),
  _openItiReading(
    id: 'miyar-ilm',
    author: 'Abū Ḥāmid al-Ġazālī',
    title: 'معيار العلم · Miʿyār al-ʿilm',
    repo: '0525AH',
    revision: '54df944932a726b19c9fc93da4d68ce044a70bb6',
    file: '0505Ghazali.MicyarCilm.JK010716-ara1',
    digest: 'b8b0f6a177b89fdc88b873e958fbae88837a352d5fbc73ee29a61435dac4e28e',
    size: 492146,
  ),
];
