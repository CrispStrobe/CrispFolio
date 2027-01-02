import 'package:material_ui/material_ui.dart';

import '../parts/deferred_page.dart';
import 'quran_home_page.dart' deferred as quran_home_page;

/// Keep the Quran study overview out of the initial web bundle.
class QuranHomePage extends StatelessWidget {
  const QuranHomePage({super.key});

  @override
  Widget build(BuildContext context) => DeferredPage(
    load: quran_home_page.loadLibrary,
    builder: (_) => const quran_home_page.QuranHomePage(),
  );
}
