import 'package:bhakti/features/notifications/background/background_refresh.dart';
import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';

/// Port for the periodic background job, so app logic is testable without
/// the platform plugin.
abstract class BackgroundRefresher {
  /// Registers the periodic refresh (idempotent).
  Future<void> ensureScheduled();

  /// Removes it (e.g. after "Delete my data").
  Future<void> cancel();
}

class WorkmanagerRefresher implements BackgroundRefresher {
  /// Call once before `runApp`.
  static Future<void> initialize() =>
      Workmanager().initialize(backgroundDispatcher);

  @override
  Future<void> ensureScheduled() async {
    try {
      await Workmanager().registerPeriodicTask(
        refreshUniqueName,
        refreshTaskName,
        frequency: refreshEvery,
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
        constraints: Constraints(networkType: NetworkType.connected),
        backoffPolicy: BackoffPolicy.exponential,
        backoffPolicyDelay: const Duration(minutes: 15),
      );
    } on Object catch (e) {
      debugPrint('Could not schedule background refresh: $e');
    }
  }

  @override
  Future<void> cancel() async {
    try {
      await Workmanager().cancelByUniqueName(refreshUniqueName);
    } on Object catch (e) {
      debugPrint('Could not cancel background refresh: $e');
    }
  }
}
