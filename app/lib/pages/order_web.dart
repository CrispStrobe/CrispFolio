import 'package:folio_core/folio_core.dart' show Pack;
import 'package:material_ui/material_ui.dart';

import '../parts/deferred_page.dart';
import 'order_page.dart' deferred as order_page;

/// Keep variant-order judging out of the initial web bundle while keeping
/// native/VM navigation synchronous.
class OrderPage extends StatelessWidget {
  const OrderPage({super.key, required this.pack, this.passage});

  final Pack pack;
  final int? passage;

  @override
  Widget build(BuildContext context) => DeferredPage(
    load: order_page.loadLibrary,
    builder: (_) => order_page.OrderPage(pack: pack, passage: passage),
  );
}
