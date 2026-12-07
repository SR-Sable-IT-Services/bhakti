import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens an external link; replaced in tests.
typedef LinkOpener = Future<void> Function(Uri uri);

final linkOpenerProvider = Provider<LinkOpener>(
  (_) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);

/// App version string, e.g. `1.0.0 (3)`; overridable in tests.
final appVersionProvider = FutureProvider<String>((_) async {
  final info = await PackageInfo.fromPlatform();
  return '${info.version} (${info.buildNumber})';
});

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final config = ref.watch(appConfigProvider);
    final open = ref.read(linkOpenerProvider);
    final version = ref.watch(appVersionProvider).value ?? '';

    return Scaffold(
      appBar: AppBar(title: Text(l10n.aboutTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l10n.appName, style: Theme.of(context).textTheme.headlineSmall),
          if (version.isNotEmpty) Text(l10n.aboutVersion(version)),
          const SizedBox(height: 16),
          Text(l10n.aboutDisclaimer),
          const SizedBox(height: 8),
          Text(l10n.aboutDinvishesh),
          const Divider(height: 32),
          if (config.privacyPolicyUrl.isNotEmpty)
            ListTile(
              key: const ValueKey('about-privacy'),
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.privacyPolicy),
              trailing: const Icon(Icons.open_in_new),
              onTap: () => open(Uri.parse(config.privacyPolicyUrl)),
            ),
          if (config.supportEmail.isNotEmpty)
            ListTile(
              key: const ValueKey('about-feedback'),
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.sendFeedback),
              trailing: const Icon(Icons.mail_outline),
              onTap: () => open(
                Uri(
                  scheme: 'mailto',
                  path: config.supportEmail,
                  queryParameters: {
                    'subject': '${l10n.appName} ${version.trim()}'.trim(),
                  },
                ),
              ),
            ),
          ListTile(
            key: const ValueKey('about-licenses'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.openSourceLicenses),
            onTap: () => showLicensePage(
              context: context,
              applicationName: l10n.appName,
              applicationVersion: version,
            ),
          ),
        ],
      ),
    );
  }
}
