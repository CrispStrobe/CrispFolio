import 'package:folio_tools/folio_tools.dart' show languageNames;
import 'package:material_ui/material_ui.dart';

import '../words/words.dart';

/// Both catalogues use the same exact language selector. The search also
/// accepts English names when the interface is in another language.
class ModelLanguage extends StatelessWidget {
  const ModelLanguage({
    required this.codes,
    required this.value,
    required this.onChanged,
    super.key,
  });
  final Iterable<String> codes;
  final String? value;
  final ValueChanged<String?> onChanged;

  String label(String code) {
    if (code == '*') return tr('Many languages');
    final name = trLanguage(code);
    return name == code ? code : '$name · $code';
  }

  Future<void> choose(BuildContext context) async {
    var query = '';
    final sorted = codes.toSet().toList()..sort((a, b) => label(a).compareTo(label(b)));
    final answer = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Language')),
        content: SizedBox(
          width: 360,
          height: 420,
          child: StatefulBuilder(
            builder: (context, update) {
              final choices = [
                if (query.isEmpty) '',
                for (final code in sorted)
                  if ('${label(code)} ${languageNames[code] ?? ''}'.toLowerCase().contains(query))
                    code,
              ];
              if (choices.remove(query)) choices.insert(0, query);
              return Column(
                children: [
                  TextField(
                    autofocus: true,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      labelText: tr('Search'),
                    ),
                    onChanged: (s) => update(() => query = s.trim().toLowerCase()),
                    onSubmitted: (_) {
                      if (choices.isNotEmpty) Navigator.pop(context, choices.first);
                    },
                  ),
                  Expanded(
                    child: ListView.builder(
                      key: ValueKey(query),
                      itemCount: choices.length,
                      itemBuilder: (context, index) {
                        final code = choices[index];
                        return ListTile(
                          title: Text(code.isEmpty ? tr('All languages') : label(code)),
                          trailing: code == (value ?? '') ? const Icon(Icons.check) : null,
                          onTap: () => Navigator.pop(context, code),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel')))],
      ),
    );
    if (answer != null && context.mounted) onChanged(answer.isEmpty ? null : answer);
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    key: const ValueKey('model-language'),
    icon: const Icon(Icons.language, size: 18),
    label: Text(
      value == null ? tr('All languages') : label(value!),
      overflow: TextOverflow.ellipsis,
    ),
    onPressed: () => choose(context),
  );
}
