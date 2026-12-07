import 'package:bhakti/features/daily/data/daily_providers.dart';
import 'package:bhakti/features/notifications/background/background_scheduler.dart';
import 'package:bhakti/features/notifications/data/notification_providers.dart';
import 'package:bhakti/features/profile/data/profile_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Refresher implements BackgroundRefresher {
  int scheduled = 0;
  int cancelled = 0;

  @override
  Future<void> ensureScheduled() async => scheduled++;

  @override
  Future<void> cancel() async => cancelled++;
}

void main() {
  test(
    'registers while a profile exists and cancels when data is deleted',
    () async {
      SharedPreferences.setMockInitialValues({
        'profile': '{"lang":"mr","rashi":"mesha"}',
      });
      final r = _Refresher();
      final c = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(
            await SharedPreferences.getInstance(),
          ),
          backgroundRefresherProvider.overrideWithValue(r),
        ],
      );
      addTearDown(c.dispose);
      c.listen(backgroundSyncProvider, (_, _) {});
      expect((r.scheduled, r.cancelled), (1, 0));
      await c.read(profileProvider.notifier).deleteAll();
      await Future<void>.delayed(
        Duration.zero,
      ); // providers rebuild asynchronously
      expect(r.cancelled, 1);
    },
  );
}
