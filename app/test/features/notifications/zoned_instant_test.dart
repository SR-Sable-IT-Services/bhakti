import 'package:bhakti/features/notifications/data/notification_scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test('06:30 fires at 06:30 local on the right UTC instant (India)', () {
    final t = zonedInstant(
      DateTime(2026, 12, 8, 6, 30),
      tz.getLocation('Asia/Kolkata'),
    );
    expect(t.hour, 6);
    expect(t.minute, 30);
    expect(t.toUtc(), DateTime.utc(2026, 12, 8, 1));
  });

  test('same wall-clock time, different zone, different instant', () {
    final at = DateTime(2026, 12, 8, 6, 30);
    final india = zonedInstant(at, tz.getLocation('Asia/Kolkata'));
    final london = zonedInstant(at, tz.getLocation('Europe/London'));
    expect(london.toUtc(), DateTime.utc(2026, 12, 8, 6, 30));
    expect(india.isBefore(london), isTrue);
  });

  test('DST: wall-clock time is kept across a clock change (London)', () {
    final london = tz.getLocation('Europe/London');
    final winter = zonedInstant(DateTime(2026, 3, 28, 6, 30), london);
    final summer = zonedInstant(DateTime(2026, 3, 30, 6, 30), london);
    expect([winter.hour, summer.hour], [6, 6]);
    // 06:30 is an hour earlier in UTC once BST starts.
    expect(winter.toUtc().hour, 6);
    expect(summer.toUtc().hour, 5);
  });

  test('time inside the spring-forward gap moves forward, never fails', () {
    final ny = tz.getLocation('America/New_York');
    final t = zonedInstant(DateTime(2026, 3, 8, 2, 30), ny); // does not exist
    expect(t.day, 8);
    expect(t.hour, 3);
  });

  test('time that happens twice on fall-back fires once, first occurrence', () {
    final ny = tz.getLocation('America/New_York');
    final t = zonedInstant(DateTime(2026, 11, 1, 1, 30), ny);
    expect(t.toUtc(), DateTime.utc(2026, 11, 1, 5, 30)); // EDT, the first 01:30
  });
}
