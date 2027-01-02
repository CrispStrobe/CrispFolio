import 'patristic_links.dart';

bool get patristicLinksLoaded => true;

Future<void> ensurePatristicLinksLoaded() => Future<void>.value();

Map<String, List<(String, String, String)>> get athanasiusLinksTable => athanasiusLinks;
