import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:folio_tools/folio_tools.dart'
    show folioVersion, folioBuild, folioVersionFull, folioVersionLabel;
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../words/words.dart';

/// Kept in step with pubspec.yaml by a test.
const appVersion = folioVersion;
const appBuild = folioBuild;

/// The commit the app was built from. tool/build_web.sh sets it.
const _version = folioVersionLabel;
const _built = String.fromEnvironment('BUILD_UTC');
const _datasetRevision = String.fromEnvironment('DATASET_REVISION');

const _source = 'https://github.com/CrispStrobe/CrispFolio';
const _revision = String.fromEnvironment('GIT_HASH_FULL');
const _web = 'https://crispstrobe.github.io';

Future<void> openAbout(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const AboutPage()));

String get readerBuild {
  final stamp = _built.replaceFirst('T', ' ').replaceFirst('Z', ' UTC');
  return stamp.isEmpty ? 'Version $_version' : 'Version $_version · $stamp';
}

Future<void> reloadReader(BuildContext context, {bool reset = false}) async {
  final here = Uri.base;
  final url = here
      .resolve('readings/update/index.html')
      .replace(
        queryParameters: {
          (reset ? 'reset' : 'reload'): DateTime.now().millisecondsSinceEpoch
              .toString(),
        },
      );
  try {
    // The worker always passes readings/ through to the network. Stay in
    // the working offline reader unless the recovery page is reachable.
    final response = await http.get(url).timeout(const Duration(seconds: 10));
    if (!context.mounted || ModalRoute.of(context)?.isCurrent != true) return;
    if (response.statusCode == 200 &&
        response.body.contains('recover.mjs') &&
        await launchUrl(
          url.replace(fragment: here.fragment),
          webOnlyWindowName: '_self',
        )) {
      return;
    }
  } catch (_) {
    // The device may be offline or may disallow opening a link.
  }
  if (context.mounted) {
    ShelfScope.of(
      context,
    ).notices.say(tr('Could not reload CrispFolio. Check your connection.'));
  }
}

/// Who offers the app, on which terms, and what it does with data.
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    Widget text(String s) => SelectableText(s, style: theme.bodyMedium);
    return PageFrame(
      title: tr('About CrispFolio'),
      children: [
        Row(
          children: [
            Image.asset(
              'assets/icon.png',
              width: 56,
              height: 56,
              excludeFromSemantics: true,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('CrispFolio', style: theme.titleLarge),
                  Text(readerBuild, style: theme.bodySmall),
                  if (_datasetRevision.isNotEmpty)
                    Text(
                      'Dataset ${_datasetRevision.substring(0, 12)}',
                      style: theme.bodySmall,
                    ),
                  Text(tr('Read, search and compare classical texts')),
                ],
              ),
            ),
          ],
        ),
        if (kIsWeb)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              onPressed: () => reloadReader(context),
              icon: const Icon(Icons.refresh),
              label: Text(tr('Hard reload')),
            ),
          ),
        if (kIsWeb && _datasetRevision.isNotEmpty)
          _Link(
            tr('Dataset catalogue'),
            Uri.base.resolve('dataset-index/index.html').toString(),
          ),
        SectionTitle(tr('Impressum')),
        text('Anbieter / Provider'),
        text(
          'Christian Ströbele\nNikolausstr. 5\n70190 Stuttgart\nDeutschland / Germany',
        ),
        const SizedBox(height: 10),
        text('Kontakt / Contact'),
        const _Link(
          'postmaster@crispstro.be',
          'mailto:postmaster@crispstro.be',
        ),
        const _Link('+49 176 6421 8601', 'tel:+4917664218601'),
        _Link(tr('Impressum on the web'), '$_web/impressum.html'),
        SectionTitle(tr('Privacy')),
        text(
          tr(
            'CrispFolio has no accounts, no advertising and no tracking. Your texts, settings and '
            'searches stay on this device, and so does all work of the models.\n\n'
            'The app uses the internet only for what you ask for. Downloads come from the publishers '
            'of the texts and models, such as GitHub, Hugging Face and tanzil.net. A word looked up '
            'in Wörterbuchnetz goes to the University of Trier. If you choose a translation service '
            'in the settings, the passages you translate with it go to that service. As with every '
            'request, these servers see your IP address.',
          ),
        ),
        _Link(tr('Privacy policy'), '$_web/CrispFolio/privacy.html'),
        SectionTitle(tr('Licence')),
        text(
          tr(
            'CrispFolio is free software under GNU AGPLv3 with a Section 7 app marketplace exception. '
            'It comes "as is", without warranty of any kind.\n\n'
            'Texts, dictionaries and models have licences of their own. Each is named under Texts, '
            'in the menu beside it.',
          ),
        ),
        _Link(
          tr('Source code'),
          _revision.isEmpty ? _source : '$_source/tree/$_revision',
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => showLicensePage(
              context: context,
              applicationName: 'CrispFolio',
              applicationVersion: folioVersionFull,
            ),
            child: Text(tr('Software and font licences')),
          ),
        ),
      ],
    );
  }
}

class _Link extends StatelessWidget {
  const _Link(this.label, this.address);

  final String label, address;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton(
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
        alignment: Alignment.centerLeft,
      ),
      onPressed: () async {
        final notices = ShelfScope.of(context).notices;
        final opened = await launchUrl(
          Uri.parse(address),
        ).catchError((_) => false);
        if (!opened)
          notices.say(tr('Nothing on this device opens {0}', [address]));
      },
      child: Text(label),
    ),
  );
}
