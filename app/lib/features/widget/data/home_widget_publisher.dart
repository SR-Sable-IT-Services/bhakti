import 'dart:convert';

import 'package:bhakti/features/widget/domain/widget_days.dart';
import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

/// Port for the home-screen widget, so planning logic is testable without the
/// platform plugin.
abstract class WidgetPublisher {
  /// Replaces the data the widget shows. [emptyText] is shown for a date with
  /// no entry (for example when the phone was offline for days).
  Future<void> publish(List<WidgetDay> days, {required String emptyText});

  /// Wipes the data (when the user deletes their data).
  Future<void> clear();
}

class HomeWidgetPublisher implements WidgetPublisher {
  /// Must match the AppWidgetProvider class in the Android project.
  static const androidProvider = 'com.sablesit.bhakti.BhaktiWidgetProvider';

  @override
  Future<void> publish(List<WidgetDay> days, {required String emptyText}) =>
      _guard(() async {
        await HomeWidget.saveWidgetData<String>(
          'days',
          jsonEncode([for (final d in days) d.toJson()]),
        );
        await HomeWidget.saveWidgetData<String>('empty', emptyText);
        await HomeWidget.updateWidget(qualifiedAndroidName: androidProvider);
        // Flip to the next date shortly after each local midnight.
        final now = DateTime.now();
        await HomeWidget.scheduleWidgetUpdates([
          for (var i = 1; i <= 14; i++)
            DateTime(now.year, now.month, now.day + i, 0, 1),
        ], qualifiedAndroidName: androidProvider);
      });

  @override
  Future<void> clear() => _guard(() async {
    await HomeWidget.saveWidgetData<String>('days', '[]');
    await HomeWidget.saveWidgetData<String>('empty', '');
    await HomeWidget.updateWidget(qualifiedAndroidName: androidProvider);
    await HomeWidget.cancelScheduledWidgetUpdates(
      qualifiedAndroidName: androidProvider,
    );
  });

  /// The widget is a nicety: a missing provider (iOS without the extension,
  /// unsupported launcher) must never break scheduling.
  Future<void> _guard(Future<void> Function() body) async {
    try {
      await body();
    } on Object catch (e) {
      debugPrint('Home widget update skipped: $e');
    }
  }
}
