import 'package:material_ui/material_ui.dart';

import '../parts/deferred_page.dart';
import 'eiw_witness_page.dart' deferred as eiw_witness_page;

/// Keep the EIW witness explorer out of the initial web bundle.
class EiwWitnessPage extends StatelessWidget {
  const EiwWitnessPage({super.key, required this.reference});

  final String reference;

  @override
  Widget build(BuildContext context) => DeferredPage(
    load: eiw_witness_page.loadLibrary,
    builder: (_) => eiw_witness_page.EiwWitnessPage(reference: reference),
  );
}
