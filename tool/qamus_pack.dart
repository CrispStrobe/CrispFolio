/// Build the optional CC BY-SA dictionary from tool/qamus.py output.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

void main(List<String> args) {
  if (args.length != 2) throw ArgumentError('Expected source.xml and new output.folio');
  final file = File(args.first);
  final input = file.readAsBytesSync();
  final digest = sha256.convert(input).toString();
  final expanded = digest == '8a92ad10daa2b1bc94fff499c477fc4240206fd38e969af60782b3671286a2f2';
  if (!expanded && digest != 'f0417bf19b20fd15db492b462c5d22f02712d9954fc25e880a9fafbf6a190588') {
    throw const FormatException('Expected a pinned Qāmūs conversion');
  }
  final result = importTeiDictionary(
    utf8.decode(input),
    expanded
        ? qamusInfo()
        : PackInfo(
            id: 'qamus-ilc-pilot',
            title: 'al-Qāmūs al-muḥīṭ · القاموس المحيط',
            edition: 'ILC4CLARIN pilot · final hamza, sīn, wāw and yāʾ',
            language: 'ar',
            licence: Licence.parse('CC-BY-SA-4.0'),
            attribution:
                'Al-Fīrūzābādī. Digital edition by Ouafae Nahli, Arsalane Zarghili and Mustapha Khalfi. '
                'ILC4CLARIN ILC-98, ILC-110, ILC-115 and ILC-128. Selected Arabic articles '
                'reformatted by CrispFolio, without the automatic translation links. '
                'CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/',
            source: 'https://hdl.handle.net/20.500.11752/ILC-97',
            references: 'lexicon',
          ),
  );
  final bytes = result.pack.build();
  final pack = Pack.open(bytes);
  if (result.warnings.isNotEmpty ||
      pack.passageCount != (expanded ? 36700 : 6771) ||
      pack.info.references != 'lexicon' ||
      pack.info.language != 'ar') {
    throw const FormatException('Incomplete Qāmūs conversion');
  }
  for (var p = 0; p < pack.passageCount; p++) {
    final article = pack.passageText(p);
    if (!article.contains('CC BY-SA 4.0') || !article.contains('ILC-')) {
      throw FormatException('Missing source notice in article $p');
    }
  }
  final output = File(args.last)..createSync(exclusive: true);
  output.writeAsBytesSync(bytes);
  stdout.writeln('${pack.passageCount} articles · ${sha256.convert(bytes)}');
}
