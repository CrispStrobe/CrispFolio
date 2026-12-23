import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/shelf.dart';
import '../parts/common.dart';

/// Kept in step with pubspec.yaml by a test.
const appVersion = '0.2.0';

/// The commit the app was built from. tool/deploy_web.sh sets it.
const _commit = String.fromEnvironment('GIT_HASH');

const _source = 'https://github.com/CrispStrobe/CrispFolio';
const _web = 'https://crispstrobe.github.io';

Future<void> openAbout(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AboutPage()));

/// Who offers the app, on which terms, and what it does with data.
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    Widget text(String s) => SelectableText(s, style: theme.bodyMedium);
    return PageFrame(
      title: 'About CrispFolio',
      children: [
        Row(
          children: [
            Image.asset('assets/icon.png', width: 56, height: 56, excludeFromSemantics: true),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('CrispFolio', style: theme.titleLarge),
                  SelectableText(
                    'Version $appVersion${_commit.isEmpty ? '' : ' ($_commit)'}',
                    style: theme.bodySmall,
                  ),
                  const Text('Read, search and compare classical texts'),
                ],
              ),
            ),
          ],
        ),
        const SectionTitle('Impressum'),
        text('Anbieter / Provider'),
        text('Christian Ströbele\nNikolausstr. 5\n70190 Stuttgart\nDeutschland / Germany'),
        const SizedBox(height: 10),
        text('Kontakt / Contact'),
        const _Link('postmaster@crispstro.be', 'mailto:postmaster@crispstro.be'),
        const _Link('+49 176 6421 8601', 'tel:+4917664218601'),
        const _Link('Impressum on the web', '$_web/impressum.html'),
        const SectionTitle('Privacy'),
        text(
          'CrispFolio has no accounts, no advertising and no tracking. Your texts, settings and '
          'searches stay on this device, and so does all work of the models.\n\n'
          'The app uses the internet only for what you ask for. Downloads come from the publishers '
          'of the texts and models, such as GitHub, Hugging Face and tanzil.net. A word looked up '
          'in Wörterbuchnetz goes to the University of Trier. If you choose a translation service '
          'in the settings, the passages you translate with it go to that service. As with every '
          'request, these servers see your IP address.',
        ),
        const _Link('Privacy policy', '$_web/CrispFolio/privacy.html'),
        const SectionTitle('Licence'),
        text(
          'CrispFolio is free software under the MIT licence. You may use, change and pass it on. '
          'It comes "as is", without warranty of any kind.\n\n'
          'Texts, dictionaries and models have licences of their own. Each is named under Texts, '
          'in the menu beside it.',
        ),
        const _Link('Source code', _source),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => showLicensePage(
              context: context,
              applicationName: 'CrispFolio',
              applicationVersion: appVersion,
            ),
            child: const Text('Software and font licences'),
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
      style: TextButton.styleFrom(padding: EdgeInsets.zero, alignment: Alignment.centerLeft),
      onPressed: () async {
        final notices = ShelfScope.of(context).notices;
        final opened = await launchUrl(Uri.parse(address)).catchError((_) => false);
        if (!opened) notices.say('Nothing on this device opens $address');
      },
      child: Text(label),
    ),
  );
}
