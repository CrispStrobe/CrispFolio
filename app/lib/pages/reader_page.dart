import 'dart:async';
import 'dart:math' as math;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show CatalogueEntry, findEntry;
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/mark.dart';
import '../data/notices.dart';
import '../data/reading_view.dart';
import '../data/routes.dart';
import '../data/arabic_letters.dart';
import '../data/diacritics_fonts.dart';
import '../data/shelf.dart';
import '../parts/citations.dart';
import '../parts/common.dart';
import '../parts/details.dart';
import '../parts/folio_scan.dart';
import '../parts/goto.dart';
import '../parts/interlinear_text.dart';
import '../parts/mark_note.dart';
import '../parts/model_offer.dart';
import '../parts/offers.dart';
import '../parts/passage_text.dart';
import '../parts/reader_bar.dart';
import '../theme.dart';
import '../words/words.dart';
import 'citations_page.dart';
import 'collation_page.dart';
import 'contribute_page.dart';
import 'export_page.dart';
import 'proofread_page.dart';
import 'reader/controller.dart';
import 'screen_page.dart';
import 'search_page.dart';
import 'statistics_page.dart';
import 'translate_page.dart';

part 'reader/body.dart';
part 'reader/row.dart';
part 'reader/view_bar.dart';

/// Opens a text at [ref] (or cited range `[ref]..[endRef]`), or where the
/// reader left it. [compared] opens parallel editions alongside it; [query]
/// marks its matches in the text.
Future<void> openReader(
  BuildContext context,
  String id, {
  List<String> compared = const [],
  String? ref,
  String? endRef,
  Query? query,
}) async {
  final shelf = context.getInheritedWidgetOfExactType<ShelfScope>()!.notifier!;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      settings: RouteSettings(
        name: readerRouteName(id, compared: compared, ref: ref, endRef: endRef),
      ),
      builder: (_) =>
          ReaderPage(id: id, compared: compared, ref: ref, endRef: endRef, query: query),
    ),
  );
  // The library shows the place that was reached.
  await shelf.saveSettings();
}

class ReaderPage extends StatefulWidget {
  const ReaderPage({
    super.key,
    required this.id,
    this.compared = const [],
    this.ref,
    this.endRef,
    this.query,
  });

  final String id;
  final List<String> compared;
  final String? ref;
  final String? endRef;
  final Query? query;

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  late Future<Pack> _pack;
  Future<CatalogueEntry?>? _offer;

  @override
  void didUpdateWidget(ReaderPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.id != oldWidget.id) {
      _offer = null;
      _pack = ShelfScope.of(context).open(widget.id);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The shelf holds another pack once something was added to the text.
    _pack = ShelfScope.of(context).open(widget.id);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Pack>(
    future: _pack,
    builder: (context, s) => s.hasData
        ? _Reader(
            pack: s.data!,
            compared: widget.compared,
            ref: widget.ref,
            endRef: widget.endRef,
            query: widget.query,
          )
        : Scaffold(
            appBar: AppBar(),
            body: s.hasError
                ? _unavailable(context, s.error!)
                : const Center(child: CircularProgressIndicator()),
          ),
  );
  Widget _unavailable(BuildContext context, Object error) {
    final shelf = ShelfScope.of(context);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Message(explain(error), icon: Icons.error_outline),
        if (!shelf.has(widget.id))
          FutureBuilder<CatalogueEntry?>(
            future: _offer ??= findEntry(widget.id),
            builder: (_, result) {
              final entry = result.data;
              return entry != null && (!shelf.forStore || entry.info().licence.storeSafe)
                  ? OfferTile(entry)
                  : const SizedBox.shrink();
            },
          ),
      ],
    );
  }
}

/// The entry of the menu that opens the page for translating.
const _machine = '\x00machine';

/// The entry that offers what can be downloaded.
const _more = '\x00more';
