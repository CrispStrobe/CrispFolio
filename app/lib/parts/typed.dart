import 'package:material_ui/material_ui.dart';

final _letter = RegExp(r'\p{L}', unicode: true);
final _rightToLeft = RegExp('[\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFC]');

/// The first letter decides, as on web pages.
TextDirection directionOf(String text) => switch (_letter.firstMatch(text)?[0]) {
  final first? when _rightToLeft.hasMatch(first) => TextDirection.rtl,
  _ => TextDirection.ltr,
};

/// A field for words in any language, which runs the way they are written.
class Typed extends StatelessWidget {
  const Typed(this.controller, this.field, {super.key});

  final TextEditingController controller;
  final Widget Function(TextDirection direction) field;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (_, _) => field(directionOf(controller.text)),
  );
}
