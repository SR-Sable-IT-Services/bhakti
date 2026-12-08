import 'dart:async';

import 'package:bhakti/core/telemetry/consent.dart';
import 'package:bhakti/core/telemetry/telemetry.dart';
import 'package:bhakti/core/ui/choice_row.dart';
import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/features/location/domain/city.dart';
import 'package:bhakti/features/location/presentation/city_dropdown.dart';
import 'package:bhakti/features/notifications/data/notification_providers.dart';
import 'package:bhakti/features/profile/data/profile_providers.dart';
import 'package:bhakti/features/profile/domain/user_profile.dart';
import 'package:bhakti/features/rashi/domain/rashi_calculator.dart';
import 'package:bhakti/features/rashi/presentation/rashi_names.dart';
import 'package:bhakti/features/rashi/presentation/rashi_picker.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

String formatMinutes(BuildContext context, int minutes) =>
    MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60));

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _step = 0;
  String _lang = 'mr';
  final _name = TextEditingController();
  Rashi? _rashi;
  bool _findMode = false;
  DateTime? _birthDate;
  int? _birthMinutes;
  bool _unknownTime = false;
  RashiGuess? _guess;
  int _notifyMinutes = UserProfile.defaultNotifyMinutes;
  bool _voice = true;
  bool _telemetry = false;
  String _city = defaultCityKey;
  bool _showRashiError = false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = ref.read(clockProvider)();
    final d = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 25),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (d != null) {
      setState(() {
        _birthDate = d;
        _guess = null;
      });
    }
  }

  Future<void> _pickBirthTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 6, minute: 0),
    );
    if (t != null) {
      setState(() {
        _birthMinutes = t.hour * 60 + t.minute;
        _unknownTime = false;
        _guess = null;
      });
    }
  }

  void _calculate() {
    final date = _birthDate;
    if (date == null) return;
    final guess = RashiCalculator.forBirth(
      date: date,
      minutesOfDay: _unknownTime ? null : _birthMinutes,
    );
    setState(() {
      _guess = guess;
      // Only pre-select when there is no ambiguity.
      _rashi = guess.alternate == null ? guess.primary : null;
    });
  }

  Future<void> _finish() async {
    // A second tap while saving must not run the whole thing twice.
    if (_saving) return;
    setState(() => _saving = true);
    final name = _name.text.trim();
    final date = _birthDate;
    // Asked here, right after the user chose a time, so the reason is clear.
    try {
      await ref.read(notificationSchedulerProvider).requestPermission();
    } on Object {
      // Can be turned on later in Settings.
    }
    await ref.read(telemetryConsentProvider.notifier).set(enabled: _telemetry);
    await ref
        .read(profileProvider.notifier)
        .save(
          UserProfile(
            lang: _lang,
            rashi: _rashi!,
            name: name.isEmpty ? null : name,
            birthDate: _findMode && date != null ? formatDate(date) : null,
            birthMinutes: _findMode && !_unknownTime ? _birthMinutes : null,
            notifyMinutes: _notifyMinutes,
            voiceEnabled: _voice,
            location: _city,
          ),
        );
    ref.read(telemetryProvider).logEvent(AppEvent.onboardingCompleted);
    // The router redirects to home once the profile exists.
  }

  void _next() {
    if (_step == 1 && _rashi == null) {
      setState(() => _showRashiError = true);
      return;
    }
    if (_step == 2) {
      unawaited(_finish());
      return;
    }
    setState(() => _step++);
  }

  @override
  Widget build(BuildContext context) {
    // Text follows the language chosen in step 1 straight away.
    return Localizations.override(
      context: context,
      locale: Locale(_lang),
      child: Builder(builder: _buildContent),
    );
  }

  Widget _buildContent(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isLast = _step == 2;
    return PopScope(
      // The system back button goes to the previous step, not out of the app.
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _step--);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.welcomeTitle)),
        body: SafeArea(
          child: Column(
            children: [
              LinearProgressIndicator(value: (_step + 1) / 3),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    l10n.onboardingStep(_step + 1, 3),
                    key: const ValueKey('onboarding-step'),
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: switch (_step) {
                    0 => _languageStep(l10n),
                    1 => _rashiStep(l10n),
                    _ => _notifyStep(l10n),
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    if (_step > 0)
                      TextButton(
                        onPressed: () => setState(() => _step--),
                        child: Text(l10n.back),
                      ),
                    const Spacer(),
                    FilledButton(
                      key: const ValueKey('onboarding-next'),
                      onPressed: _saving ? null : _next,
                      child: Text(isLast ? l10n.finish : l10n.next),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _languageStep(AppLocalizations l10n) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(l10n.chooseLanguage, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 12),
      ChoiceRow<String>(
        options: [('mr', l10n.languageMarathi), ('en', l10n.languageEnglish)],
        selected: _lang,
        onChanged: (v) => setState(() => _lang = v),
      ),
      const SizedBox(height: 24),
      TextField(
        controller: _name,
        decoration: InputDecoration(labelText: l10n.nameLabel),
        textCapitalization: TextCapitalization.words,
      ),
      const SizedBox(height: 16),
      CityDropdown(
        value: _city,
        lang: _lang,
        label: l10n.cityLabel,
        onChanged: (v) => setState(() => _city = v),
      ),
    ],
  );

  Widget _rashiStep(AppLocalizations l10n) {
    final guess = _guess;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.rashiStepTitle,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        ChoiceRow<bool>(
          options: [(false, l10n.iKnowMyRashi), (true, l10n.findMyRashi)],
          selected: _findMode,
          onChanged: (v) => setState(() => _findMode = v),
        ),
        const SizedBox(height: 16),
        if (_findMode) ...[
          OutlinedButton(
            key: const ValueKey('pick-birth-date'),
            onPressed: _pickDate,
            child: Text(
              _birthDate == null
                  ? l10n.birthDate
                  : '${l10n.birthDate}: ${formatDate(_birthDate!)}',
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _unknownTime ? null : _pickBirthTime,
            child: Text(
              _birthMinutes == null || _unknownTime
                  ? l10n.birthTime
                  : '${l10n.birthTime}: ${formatMinutes(context, _birthMinutes!)}',
            ),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _unknownTime,
            title: Text(l10n.dontKnowTime),
            onChanged: (v) => setState(() {
              _unknownTime = v ?? false;
              _guess = null;
            }),
          ),
          FilledButton.tonal(
            key: const ValueKey('calculate-rashi'),
            onPressed:
                _birthDate != null && (_unknownTime || _birthMinutes != null)
                ? _calculate
                : null,
            child: Text(l10n.findRashi),
          ),
          if (guess != null) ...[
            const SizedBox(height: 12),
            if (guess.alternate != null)
              Text(
                l10n.rashiEither(
                  l10n.rashiName(guess.primary),
                  l10n.rashiName(guess.alternate!),
                ),
              )
            else
              Text(l10n.rashiResult(l10n.rashiName(guess.primary))),
            if (guess.borderline) Text(l10n.rashiBorderline),
            Text(
              l10n.rashiApprox,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
          ],
        ],
        RashiPicker(
          selected: _rashi,
          onChanged: (r) => setState(() {
            _rashi = r;
            _showRashiError = false;
          }),
        ),
        if (_showRashiError)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              l10n.rashiRequired,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    );
  }

  Widget _notifyStep(AppLocalizations l10n) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        l10n.notifyStepTitle,
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: 12),
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l10n.notifyTime),
        trailing: Text(formatMinutes(context, _notifyMinutes)),
        onTap: () async {
          final t = await showTimePicker(
            context: context,
            initialTime: TimeOfDay(
              hour: _notifyMinutes ~/ 60,
              minute: _notifyMinutes % 60,
            ),
          );
          if (t != null) {
            setState(() => _notifyMinutes = t.hour * 60 + t.minute);
          }
        },
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l10n.voiceMessage),
        value: _voice,
        onChanged: (v) => setState(() => _voice = v),
      ),
      SwitchListTile(
        key: const ValueKey('telemetry-consent'),
        contentPadding: EdgeInsets.zero,
        title: Text(l10n.telemetryConsentTitle),
        subtitle: Text(l10n.telemetryConsentBody),
        value: _telemetry,
        onChanged: (v) => setState(() => _telemetry = v),
      ),
    ],
  );
}
