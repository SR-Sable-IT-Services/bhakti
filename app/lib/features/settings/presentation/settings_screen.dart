import 'package:app_settings/app_settings.dart';
import 'package:bhakti/core/config/app_config.dart';
import 'package:bhakti/core/config/server_override.dart';
import 'package:bhakti/core/telemetry/consent.dart';
import 'package:bhakti/core/ui/choice_row.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/location/presentation/city_dropdown.dart';
import 'package:bhakti/features/notifications/background/background_refresh.dart';
import 'package:bhakti/features/notifications/data/notification_providers.dart';
import 'package:bhakti/features/notifications/domain/morning_plan.dart';
import 'package:bhakti/features/onboarding/presentation/onboarding_screen.dart';
import 'package:bhakti/features/premium/entitlements.dart';
import 'package:bhakti/features/profile/data/profile_providers.dart';
import 'package:bhakti/features/profile/domain/user_profile.dart';
import 'package:bhakti/features/rashi/presentation/rashi_names.dart';
import 'package:bhakti/features/rashi/presentation/rashi_picker.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(profileProvider);
    final controller = ref.read(profileProvider.notifier);
    if (profile == null) return const SizedBox.shrink();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionTitle(l10n.sectionPersonal),
          Text(l10n.settingsLanguage),
          const SizedBox(height: 8),
          ChoiceRow<String>(
            options: [
              ('mr', l10n.languageMarathi),
              ('en', l10n.languageEnglish),
            ],
            selected: profile.lang,
            onChanged: (v) => controller.save(profile.copyWith(lang: v)),
          ),
          const SizedBox(height: 16),
          Text(l10n.textSizeLabel),
          const SizedBox(height: 8),
          ChoiceRow<TextSize>(
            options: [
              (TextSize.normal, l10n.textSizeNormal),
              (TextSize.large, l10n.textSizeLarge),
              (TextSize.extraLarge, l10n.textSizeExtraLarge),
            ],
            selected: profile.textSize,
            onChanged: (v) => controller.save(profile.copyWith(textSize: v)),
          ),
          const SizedBox(height: 16),
          Text(l10n.appearanceLabel),
          const SizedBox(height: 8),
          ChoiceRow<Appearance>(
            options: [
              (Appearance.system, l10n.appearanceSystem),
              (Appearance.light, l10n.appearanceLight),
              (Appearance.dark, l10n.appearanceDark),
            ],
            selected: profile.appearance,
            onChanged: (v) => controller.save(profile.copyWith(appearance: v)),
          ),
          const SizedBox(height: 16),
          CityDropdown(
            value: profile.location,
            lang: profile.lang,
            label: l10n.cityLabel,
            onChanged: (v) => controller.save(profile.copyWith(location: v)),
          ),
          const SizedBox(height: 24),
          Text('${l10n.settingsRashi}: ${l10n.rashiName(profile.rashi)}'),
          const SizedBox(height: 8),
          RashiPicker(
            selected: profile.rashi,
            onChanged: (r) => controller.save(profile.copyWith(rashi: r)),
          ),
          const SizedBox(height: 16),
          _SectionTitle(l10n.sectionFamily),
          Text(l10n.familyHint, style: Theme.of(context).textTheme.bodyMedium),
          for (var i = 0; i < profile.family.length; i++)
            ListTile(
              key: ValueKey('family-$i'),
              contentPadding: EdgeInsets.zero,
              title: Text(profile.family[i].name),
              subtitle: Text(l10n.rashiName(profile.family[i].rashi)),
              trailing: IconButton(
                key: ValueKey('family-remove-$i'),
                tooltip: l10n.familyRemove(profile.family[i].name),
                icon: const Icon(Icons.delete_outline),
                onPressed: () => controller.save(
                  profile.copyWith(family: [...profile.family]..removeAt(i)),
                ),
              ),
            ),
          if (profile.family.length < FamilyMember.maxCount &&
              ref.watch(entitlementsProvider).canUse(Feature.familyProfiles))
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const ValueKey('family-add'),
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                icon: const Icon(Icons.person_add_alt),
                label: Text(l10n.familyAdd),
                onPressed: () async {
                  final m = await showDialog<FamilyMember>(
                    context: context,
                    builder: (_) => const _AddPersonDialog(),
                  );
                  if (m != null) {
                    await controller.save(
                      profile.copyWith(family: [...profile.family, m]),
                    );
                  }
                },
              ),
            ),
          const SizedBox(height: 16),
          _SectionTitle(l10n.sectionReminders),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.notifyTime),
            trailing: Text(formatMinutes(context, profile.notifyMinutes)),
            onTap: () async {
              final t = await showTimePicker(
                context: context,
                initialTime: TimeOfDay(
                  hour: profile.notifyMinutes ~/ 60,
                  minute: profile.notifyMinutes % 60,
                ),
              );
              if (t != null) {
                await controller.save(
                  profile.copyWith(notifyMinutes: t.hour * 60 + t.minute),
                );
              }
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.voiceMessage),
            value: profile.voiceEnabled,
            onChanged: (v) =>
                controller.save(profile.copyWith(voiceEnabled: v)),
          ),
          if (profile.voiceEnabled) ...[
            Text(l10n.speakModeLabel),
            const SizedBox(height: 8),
            ChoiceRow<SpeakMode>(
              options: [
                (SpeakMode.tap, l10n.speakModeTap),
                (SpeakMode.atTime, l10n.speakModeAtTime),
                (SpeakMode.onUnlock, l10n.speakModeOnUnlock),
              ],
              selected: profile.speakMode,
              onChanged: (v) => controller.save(profile.copyWith(speakMode: v)),
            ),
            const SizedBox(height: 4),
            Text(
              switch (profile.speakMode) {
                SpeakMode.tap => l10n.speakModeTapHelp,
                SpeakMode.atTime => l10n.speakModeAtTimeHelp,
                SpeakMode.onUnlock => l10n.speakModeOnUnlockHelp,
              },
              key: const ValueKey('speak-mode-help'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
          ],
          SwitchListTile(
            key: const ValueKey('festival-reminders'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.festivalRemindersTitle),
            subtitle: Text(l10n.festivalRemindersBody),
            value: profile.festivalReminders,
            onChanged: (v) =>
                controller.save(profile.copyWith(festivalReminders: v)),
          ),
          SwitchListTile(
            key: const ValueKey('vrat-reminders'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.vratRemindersTitle),
            subtitle: Text(l10n.vratRemindersBody),
            value: profile.vratReminders,
            onChanged: (v) =>
                controller.save(profile.copyWith(vratReminders: v)),
          ),
          const _NotificationHelp(),
          const SizedBox(height: 8),
          _SectionTitle(l10n.sectionPrivacy),
          SwitchListTile(
            key: const ValueKey('telemetry-consent'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.telemetryConsentTitle),
            subtitle: Text(l10n.telemetryConsentBody),
            value: ref.watch(telemetryConsentProvider),
            onChanged: (v) =>
                ref.read(telemetryConsentProvider.notifier).set(enabled: v),
          ),
          if (ref.watch(appConfigProvider).flavor == Flavor.dev)
            const _DevServerField(),
          ListTile(
            key: const ValueKey('open-about'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.aboutRow),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/about'),
          ),
          const Divider(height: 32),
          OutlinedButton(
            key: const ValueKey('delete-data'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => _confirmDelete(context, controller.deleteAll),
            child: Text(l10n.deleteData),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    Future<void> Function() onConfirm,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteConfirmTitle),
        content: Text(l10n.deleteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const ValueKey('confirm-delete'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.deleteData),
          ),
        ],
      ),
    );
    if (ok ?? false) await onConfirm();
  }
}

/// Shows whether notifications are allowed and how to fix delivery problems.
/// Asks for a name and a rashi; pops a [FamilyMember] or null.
class _AddPersonDialog extends StatefulWidget {
  const _AddPersonDialog();

  @override
  State<_AddPersonDialog> createState() => _AddPersonDialogState();
}

class _AddPersonDialogState extends State<_AddPersonDialog> {
  final _name = TextEditingController();
  Rashi _rashi = Rashi.mesha;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.familyAdd),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const ValueKey('family-name'),
              controller: _name,
              maxLength: 30,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: l10n.familyNameLabel),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            Text(l10n.settingsRashi),
            const SizedBox(height: 8),
            RashiPicker(
              selected: _rashi,
              onChanged: (r) => setState(() => _rashi = r),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const ValueKey('family-save'),
          onPressed: _name.text.trim().isEmpty
              ? null
              : () => Navigator.of(context)
                    .pop(FamilyMember(name: _name.text.trim(), rashi: _rashi)),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(color: Theme.of(context).colorScheme.primary),
      ),
    ),
  );
}

class _NotificationHelp extends ConsumerStatefulWidget {
  const _NotificationHelp();

  @override
  ConsumerState<_NotificationHelp> createState() => _NotificationHelpState();
}

class _NotificationHelpState extends ConsumerState<_NotificationHelp> {
  late final Future<bool> _enabled = ref
      .read(notificationSchedulerProvider)
      .areEnabled();

  late final Future<bool> _exact = ref
      .read(notificationSchedulerProvider)
      .canScheduleExact();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Text(
          l10n.notificationsSection,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton(
            key: const ValueKey('send-test'),
            onPressed: () => ref
                .read(notificationSchedulerProvider)
                .showTest(
                  title: l10n.testNotificationTitle,
                  body: l10n.testNotificationBody,
                  route: todayRoute(
                    formatDate(ref.read(clockProvider)()),
                    autoplay: true,
                  ),
                  channelName: l10n.notifChannelName,
                  channelDescription: l10n.notifChannelDesc,
                ),
            child: Text(l10n.sendTestNotification),
          ),
        ),
        FutureBuilder<bool>(
          future: _exact,
          builder: (context, snap) {
            if (snap.data ?? true) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.exactAlarmsNeeded,
                    key: const ValueKey('exact-needed'),
                  ),
                  TextButton(
                    key: const ValueKey('exact-allow'),
                    onPressed: ref
                        .read(notificationSchedulerProvider)
                        .requestExactAlarms,
                    child: Text(l10n.allowExactAlarms),
                  ),
                ],
              ),
            );
          },
        ),
        FutureBuilder<bool>(
          future: _enabled,
          builder: (context, snap) {
            if (snap.data ?? true) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.notificationsDenied,
                    key: const ValueKey('notifications-denied'),
                  ),
                  TextButton(
                    onPressed: () => AppSettings.openAppSettings(
                      type: AppSettingsType.notification,
                    ),
                    child: Text(l10n.openSystemSettings),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Text(_lastRefreshText(context, ref, l10n)),
        const SizedBox(height: 8),
        Text(l10n.batteryTips),
        TextButton(
          onPressed: () => AppSettings.openAppSettings(
            type: AppSettingsType.batteryOptimization,
          ),
          child: Text(l10n.openSystemSettings),
        ),
      ],
    );
  }
}

String _lastRefreshText(
  BuildContext context,
  WidgetRef ref,
  AppLocalizations l10n,
) {
  final raw = ref.read(sharedPreferencesProvider).getString(lastRefreshKey);
  final at = raw == null ? null : DateTime.tryParse(raw);
  if (at == null) return l10n.neverRefreshed;
  return l10n.lastRefresh(
    DateFormat.yMMMd(l10n.localeName).add_jm().format(at),
  );
}

/// Dev builds only: point the app at a backend on the same network.
class _DevServerField extends ConsumerStatefulWidget {
  const _DevServerField();

  @override
  ConsumerState<_DevServerField> createState() => _DevServerFieldState();
}

class _DevServerFieldState extends ConsumerState<_DevServerField> {
  late final _controller = TextEditingController(
    text: ref.read(devServerProvider) ?? '',
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final text = _controller.text.trim();
    if (text.isNotEmpty && !isValidServerUrl(text)) {
      setState(() => _error = l10n.devServerInvalid);
      return;
    }
    setState(() => _error = null);
    await ref.read(devServerProvider.notifier).set(text);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.devServerSaved)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const ValueKey('dev-server-field'),
            controller: _controller,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              labelText: l10n.devServerTitle,
              hintText: l10n.devServerHint,
              errorText: _error,
            ),
            onSubmitted: (_) => _save(),
          ),
          TextButton(
            key: const ValueKey('dev-server-save'),
            onPressed: _save,
            child: Text(l10n.devServerSave),
          ),
        ],
      ),
    );
  }
}
