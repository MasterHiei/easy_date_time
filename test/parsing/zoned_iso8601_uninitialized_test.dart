library;

import 'package:easy_date_time/easy_date_time.dart';
import 'package:test/test.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  test('zoned UTC and fixed-offset forms do not need timezone database', () {
    for (final input in [
      '2025-12-01T10:30:00Z',
      '2025-12-01T10:30:00Z[UTC]',
      '2025-12-01T10:30:00+08:00',
      '2025-12-01T10:30:00+08:00[+08:00]',
    ]) {
      final dt = EasyDateTime.fromZonedIso8601String(input);
      expect(dt.hour, 10, reason: input);
    }

    final utc = EasyDateTime.fromZonedIso8601String('2025-12-01T10:30:00Z');
    expect(utc.toIso8601String(), '2025-12-01T10:30:00.000Z');

    final fixed = EasyDateTime.fromZonedIso8601String(
      '2025-12-01T10:30:00+08:00',
    );
    expect(
      fixed.toZonedIso8601String(),
      '2025-12-01T10:30:00.000+08:00[+08:00]',
    );
  });

  test('zoned IANA region suffix requires timezone database', () {
    expect(
      () => EasyDateTime.fromZonedIso8601String(
        '2025-12-01T10:30:00+09:00[Asia/Tokyo]',
      ),
      throwsA(isA<TimeZoneNotInitializedException>()),
    );
  });

  test('serializes single-zone custom locations without database', () {
    final location = tz.Location('Custom/Zone', const [], const [], [
      const tz.TimeZone(Duration(hours: 3), isDst: false, abbreviation: 'X'),
    ]);
    final dt = EasyDateTime(2025, 1, 1, 0, 0, 0, 0, 0, location);
    expect(dt.toZonedIso8601String(), '2025-01-01T00:00:00.000+03:00[+03:00]');
  });
}
