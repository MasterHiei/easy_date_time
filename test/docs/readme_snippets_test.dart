library;

import 'package:easy_date_time/easy_date_time.dart';
import 'package:test/test.dart';
import 'package:timezone/data/latest_all.dart' as tz;

void main() {
  setUpAll(() {
    tz.initializeTimeZones();
    EasyDateTime.initializeTimeZone();
  });

  tearDown(() {
    EasyDateTime.clearDefaultLocation();
  });

  test('README quick-start parse sample remains valid', () {
    final dt = EasyDateTime.parse(
      '2026-01-18T10:30:00+08:00',
      options: const EasyParseOptions(),
    );

    expect(dt.hour, 10);
    expect(dt.locationName, 'UTC+08:00');
  });

  test('README parse options sample keeps fixed offset location', () {
    final dt = EasyDateTime.parse(
      '2026-01-18T10:30:00+08:00',
      options: const EasyParseOptions(
        mode: EasyParseMode.compatible,
        offsetResolution: OffsetResolution.fixed,
      ),
    );

    expect(dt.locationName, 'UTC+08:00');
  });

  test('README explicit location constructor sample remains valid', () {
    final meeting = EasyDateTime(2026, 5, 3, 9, 30, 0, 0, 0, TimeZones.london);

    expect(meeting.locationName, 'Europe/London');
    expect(meeting.hour, 9);
  });

  test(
    'README calendar arithmetic sample distinguishes calendar and duration',
    () {
      final beforeDst = EasyDateTime(
        2025,
        3,
        9,
        0,
        0,
        0,
        0,
        0,
        TimeZones.newYork,
      );

      expect(beforeDst.addCalendarDays(1).hour, 0);
      expect(beforeDst.add(const Duration(days: 1)).hour, 1);
    },
  );

  test('README compatibility boundary preserves Dart extension behavior', () {
    DateTime dateTime = EasyDateTime.utc(2026, 1, 18, 10, 30);

    final copied = dateTime.copyWith(isUtc: false);

    expect(copied, isA<DateTime>());
    expect(copied, isNot(isA<EasyDateTime>()));
  });

  test('README migration mapping strict true equals isoStrict mode', () {
    // ignore: deprecated_member_use_from_same_package
    final legacyStrict = EasyDateTime.tryParse('2026-02-30', strict: true);
    final optionsStrict = EasyDateTime.tryParse(
      '2026-02-30',
      options: const EasyParseOptions(mode: EasyParseMode.isoStrict),
    );

    expect(legacyStrict, isNull);
    expect(optionsStrict, isNull);
  });
  test('README local-time resolution sample remains valid', () {
    final resolved = EasyDateTime.fromLocalFields(
      year: 2025,
      month: 3,
      day: 9,
      hour: 2,
      minute: 30,
      location: TimeZones.newYork,
      localTimeResolution: LocalTimeResolution.compatible,
    );

    expect(resolved.locationName, 'America/New_York');
    expect((resolved.hour, resolved.minute), (3, 30));
    expect(resolved.timeZoneOffset, const Duration(hours: -4));
  });

  test('README local-time parse policy sample resolves a gap', () {
    EasyDateTime.setDefaultLocation(TimeZones.newYork);

    final parsed = EasyDateTime.parse(
      '2025-03-09T02:30:00',
      options: const EasyParseOptions(
        localTimeResolution: LocalTimeResolution.compatible,
      ),
    );
    expect((parsed.hour, parsed.minute), (3, 30));
    expect(parsed.timeZoneOffset, const Duration(hours: -4));

    expect(
      () => EasyDateTime.parse(
        '2025-03-09T02:30:00',
        options: const EasyParseOptions(
          localTimeResolution: LocalTimeResolution.reject,
        ),
      ),
      throwsA(
        isA<InvalidDateFormatException>()
            .having(
              (e) => e.diagnostics.localTimeResolution,
              'diagnostics.localTimeResolution',
              LocalTimeResolution.reject,
            )
            .having(
              (e) => e.diagnostics.localTimeIssue,
              'diagnostics.localTimeIssue',
              LocalTimeIssue.nonexistent,
            )
            .having(
              (e) => e.diagnostics.stage,
              'diagnostics.stage',
              ParseFailureStage.validation,
            ),
      ),
    );
  });

  test('README zoned ISO 8601 sample round-trips the location', () {
    final tokyo = EasyDateTime(2026, 1, 18, 10, 30, 0, 0, 0, TimeZones.tokyo);
    final encoded = tokyo.toZonedIso8601String();
    final restored = EasyDateTime.fromZonedIso8601String(encoded);

    expect(encoded, '2026-01-18T10:30:00.000+09:00[Asia/Tokyo]');
    expect(restored.locationName, 'Asia/Tokyo');
  });

  test('README JSON migration fallback reads zoned and legacy payloads', () {
    EasyDateTime parseStoredDateTime(String value) {
      try {
        return EasyDateTime.fromZonedIso8601String(value);
      } on InvalidDateFormatException {
        return EasyDateTime.fromIso8601String(
          value,
          options: const EasyParseOptions(),
        );
      }
    }

    final zoned = parseStoredDateTime(
      '2026-01-18T10:30:00.000+09:00[Asia/Tokyo]',
    );
    expect(zoned.locationName, 'Asia/Tokyo');

    final legacy = parseStoredDateTime('2026-01-18T10:30:00.000+0900');
    expect(legacy.hour, 10);
    expect(legacy.locationName, 'UTC+09:00');
    expect(legacy.timeZoneOffset, const Duration(hours: 9));
  });
}
