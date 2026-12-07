import 'package:bhakti/features/daily/domain/daily_models.dart';
import 'package:bhakti/l10n/gen/app_localizations.dart';

extension RashiL10n on AppLocalizations {
  String rashiName(Rashi r) => switch (r) {
    Rashi.mesha => rashi_mesha,
    Rashi.vrishabha => rashi_vrishabha,
    Rashi.mithuna => rashi_mithuna,
    Rashi.karka => rashi_karka,
    Rashi.simha => rashi_simha,
    Rashi.kanya => rashi_kanya,
    Rashi.tula => rashi_tula,
    Rashi.vrishchika => rashi_vrishchika,
    Rashi.dhanu => rashi_dhanu,
    Rashi.makara => rashi_makara,
    Rashi.kumbha => rashi_kumbha,
    Rashi.meena => rashi_meena,
  };
}
