// Run inside app after flutter build web, with the same store distribution flag.
import 'dart:convert';
import 'dart:io';

import 'package:crispfolio/words/french.dart';
import 'package:crispfolio/words/french_messages.dart';
import 'package:crispfolio/words/french_titles.dart';
import 'package:crispfolio/words/german.dart';
import 'package:crispfolio/words/german_messages.dart';
import 'package:crispfolio/words/german_titles.dart';

void main(List<String> args) {
  final assets = Directory(args.single);
  for (final (code, words, messages, titles, grammar) in [
    ('de', german, germanMessages, germanTitles, germanGrammar),
    ('fr', french, frenchMessages, frenchTitles, frenchGrammar),
  ]) {
    File('${assets.path}/ui-$code.json').writeAsStringSync(
      jsonEncode({
        'language': code,
        'words': words,
        'messages': messages,
        'titles': titles,
        'grammar': grammar,
      }),
    );
  }
}
