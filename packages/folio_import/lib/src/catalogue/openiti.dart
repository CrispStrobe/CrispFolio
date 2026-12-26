part of '../catalogue.dart';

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
}) {
  final [writer, work, _] = file.split('.');
  final path = 'OpenITI/$repo/$revision/data/$writer/$writer.$work/$file';
  return CatalogueEntry(
    size / 1000000,
    () => PackInfo(
      id: 'openiti-$id',
      title: title,
      author: author,
      language: 'ar',
      edition: 'OpenITI · $file',
      licence: Licence.parse('CC-BY-NC-SA-4.0'),
      attribution: 'OpenITI · $file · CC BY-NC-SA 4.0 · mARkdown → CrispFolio',
      source: 'https://github.com/OpenITI/$repo/blob/$revision/data/$writer/$writer.$work/$file',
    ),
    (info, fetch) async {
      final bytes = await fetch.bytes(raw(path));
      if (bytes.length != size || sha256.convert(bytes).toString() != digest) {
        throw FormatException('The text differs from the verified copy of ${info.title}');
      }
      return importOpenIti(utf8.decode(bytes), info);
    },
  );
}

final _openItiReadings = [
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
    title:
        'الحكمة المتعالية في الأسفار العقلية الأربعة · al-Ḥikma al-mutaʿāliya fī l-asfār al-ʿaqliyya al-arbaʿa',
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
];
