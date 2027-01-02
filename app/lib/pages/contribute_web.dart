import 'package:folio_core/folio_core.dart' show Pack;
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../parts/deferred_page.dart';
import 'contribute_page.dart' deferred as contribute_page;

/// Keep the contribution workflow out of the initial web bundle.
class ContributePage extends StatelessWidget {
  const ContributePage({super.key, required this.pack, this.sourcePack, this.httpClient});

  final Pack pack;
  final Pack? sourcePack;
  final http.Client? httpClient;

  @override
  Widget build(BuildContext context) => DeferredPage(
    load: contribute_page.loadLibrary,
    builder: (_) =>
        contribute_page.ContributePage(pack: pack, sourcePack: sourcePack, httpClient: httpClient),
  );
}
