library;

import 'package:easy_date_time/easy_date_time.dart';
import 'package:test/test.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz_pkg;

void main() {
  setUpAll(() {
    tz.initializeTimeZones();
    EasyDateTime.initializeTimeZone();
  });

  group('toZonedIso8601String', () {
    test('formats IANA region with RFC 9557 offset and suffix', () {
      final dt = EasyDateTime(
        2025,
        12,
        1,
        10,
        30,
        45,
        123,
        456,
        TimeZones.tokyo,
      );
      expect(
        dt.toZonedIso8601String(),
        '2025-12-01T10:30:45.123456+09:00[Asia/Tokyo]',
      );
    });

    test('formats UTC with Z and UTC suffix', () {
      final dt = EasyDateTime.utc(2025, 12, 1, 10, 30);
      expect(dt.toZonedIso8601String(), '2025-12-01T10:30:00.000Z[UTC]');
    });

    test('formats zero-offset IANA region with numeric offset', () {
      final dt = EasyDateTime(2025, 1, 18, 10, 30, 0, 0, 0, TimeZones.london);
      expect(
        dt.toZonedIso8601String(),
        '2025-01-18T10:30:00.000+00:00[Europe/London]',
      );
    });

    test('formats fixed offset with numeric bracket suffix', () {
      final dt = EasyDateTime.parse(
        '2026-01-18T10:30:00+05:45',
        options: const EasyParseOptions(),
      );
      expect(dt.locationName, 'UTC+05:45');
      expect(
        dt.toZonedIso8601String(),
        '2026-01-18T10:30:00.000+05:45[+05:45]',
      );
    });

    test('does not change existing toIso8601String output', () {
      final dt = EasyDateTime(
        2025,
        12,
        1,
        10,
        30,
        45,
        123,
        456,
        TimeZones.tokyo,
      );
      expect(dt.toIso8601String(), '2025-12-01T10:30:45.123456+0900');
    });

    test('falls back to Z[region] for sub-minute historical offsets', () {
      final paris = EasyDateTime(1850, 1, 1, 12, 0, 0, 0, 0, TimeZones.paris);
      expect(paris.timeZoneOffset, const Duration(minutes: 9, seconds: 21));
      expect(
        paris.toZonedIso8601String(),
        '1850-01-01T11:50:39.000Z[Europe/Paris]',
      );
    });

    test('supports extended-year UTC boundary', () {
      final dt = EasyDateTime.utc(275760, 9, 13);
      expect(dt.toZonedIso8601String(), '+275760-09-13T00:00:00.000Z[UTC]');
    });

    test('formats negative extended years with six-digit sign', () {
      final dt = EasyDateTime.utc(-12345, 1, 2, 3, 4, 5);
      expect(dt.toZonedIso8601String(), '-012345-01-02T03:04:05.000Z[UTC]');

      final restored = EasyDateTime.fromZonedIso8601String(
        dt.toZonedIso8601String(),
      );
      expect(restored.year, -12345);
      expect(restored.month, 1);
      expect(restored.day, 2);
    });

    test('round-trips an extended-year IANA region', () {
      final dt = EasyDateTime(10000, 1, 1, 0, 0, 0, 0, 0, TimeZones.tokyo);
      final encoded = dt.toZonedIso8601String();
      expect(encoded, '+010000-01-01T00:00:00.000+09:00[Asia/Tokyo]');

      final restored = EasyDateTime.fromZonedIso8601String(encoded);
      expect(restored.year, 10000);
      expect(restored.locationName, 'Asia/Tokyo');
      expect(restored.microsecondsSinceEpoch, dt.microsecondsSinceEpoch);
    });

    test(
      'round-trips custom fixed-offset locations through numeric suffix',
      () {
        final location = tz_pkg.Location('Fixed/Plus0545', const [], const [], [
          const tz_pkg.TimeZone(
            Duration(hours: 5, minutes: 45),
            isDst: false,
            abbreviation: 'X',
          ),
        ]);
        final dt = EasyDateTime(2026, 1, 18, 10, 30, 0, 0, 0, location);
        final encoded = dt.toZonedIso8601String();
        expect(encoded, '2026-01-18T10:30:00.000+05:45[+05:45]');

        final restored = EasyDateTime.fromZonedIso8601String(encoded);
        expect(restored.timeZoneOffset, const Duration(hours: 5, minutes: 45));
        expect((restored.hour, restored.minute), (10, 30));
      },
    );

    test('rejects synthetic fixed offsets with sub-minute offsets', () {
      final location = tz_pkg.Location('UTC+00:01', const [], const [], [
        const tz_pkg.TimeZone(
          Duration(minutes: 1, seconds: 30),
          isDst: false,
          abbreviation: 'X',
        ),
      ]);
      final dt = EasyDateTime(2025, 1, 1, 0, 0, 0, 0, 0, location);
      expect(dt.toZonedIso8601String, throwsUnsupportedError);
    });
  });

  group('fromZonedIso8601String', () {
    test('round-trips Tokyo region, instant and fields', () {
      final original = EasyDateTime(
        2025,
        12,
        1,
        10,
        30,
        45,
        123,
        456,
        TimeZones.tokyo,
      );
      final restored = EasyDateTime.fromZonedIso8601String(
        original.toZonedIso8601String(),
      );

      expect(restored.locationName, 'Asia/Tokyo');
      expect(restored.microsecondsSinceEpoch, original.microsecondsSinceEpoch);
      expect(restored.hour, 10);
      expect(restored.microsecond, 456);
    });

    test('round-trips fixed offset bracket suffix', () {
      final original = EasyDateTime.parse(
        '2026-01-18T10:30:00+05:45',
        options: const EasyParseOptions(),
      );
      final restored = EasyDateTime.fromZonedIso8601String(
        original.toZonedIso8601String(),
      );

      expect(restored.locationName, 'UTC+05:45');
      expect(restored.microsecondsSinceEpoch, original.microsecondsSinceEpoch);
      expect(restored.hour, 10);
    });

    test('round-trips both overlap occurrences in New York', () {
      final first = EasyDateTime.fromZonedIso8601String(
        '2025-11-02T01:30:00-04:00[America/New_York]',
      );
      final second = EasyDateTime.fromZonedIso8601String(
        '2025-11-02T01:30:00-05:00[America/New_York]',
      );

      expect(first.locationName, 'America/New_York');
      expect(second.locationName, 'America/New_York');
      expect(first.timeZoneOffset, const Duration(hours: -4));
      expect(second.timeZoneOffset, const Duration(hours: -5));
      expect(second.difference(first), const Duration(hours: 1));
      expect(
        first.toZonedIso8601String(),
        '2025-11-02T01:30:00.000-04:00[America/New_York]',
      );
      expect(
        second.toZonedIso8601String(),
        '2025-11-02T01:30:00.000-05:00[America/New_York]',
      );
    });

    test('accepts Z with an IANA region as instant plus display zone', () {
      final dt = EasyDateTime.fromZonedIso8601String(
        '2025-07-01T12:00:00Z[Europe/Paris]',
      );

      expect(dt.locationName, 'Europe/Paris');
      expect(dt.isAtSameMomentAs(EasyDateTime.utc(2025, 7, 1, 12)), isTrue);
      expect(dt.hour, 14);
      expect(
        dt.toZonedIso8601String(),
        '2025-07-01T14:00:00.000+02:00[Europe/Paris]',
      );
    });

    test('accepts optional critical flag and sub-minute Z fallback', () {
      final critical = EasyDateTime.fromZonedIso8601String(
        '2025-07-01T14:00:00+02:00[!Europe/Paris]',
      );
      expect(critical.locationName, 'Europe/Paris');

      final historical = EasyDateTime.fromZonedIso8601String(
        '1850-01-01T11:50:39.123456Z[Europe/Paris]',
      );
      expect(historical.locationName, 'Europe/Paris');
      expect(historical.hour, 12);
      expect(historical.millisecond, 123);
      expect(historical.microsecond, 456);
      expect(
        historical.toZonedIso8601String(),
        '1850-01-01T11:50:39.123456Z[Europe/Paris]',
      );
    });

    test('treats Z, z, and -00:00 as unknown local offset', () {
      for (final suffix in ['Z', 'z', '-00:00']) {
        final dt = EasyDateTime.fromZonedIso8601String(
          '2025-07-01T12:00:00$suffix[Europe/Paris]',
        );
        expect(dt.locationName, 'Europe/Paris', reason: suffix);
        expect(dt.hour, 14, reason: suffix);
        expect(
          dt.isAtSameMomentAs(EasyDateTime.utc(2025, 7, 1, 12)),
          isTrue,
          reason: suffix,
        );
      }

      for (final input in ['2025-12-01T10:30:00Z', '2025-12-01T10:30:00z']) {
        final utc = EasyDateTime.fromZonedIso8601String(input);
        expect(utc.isUtc, isTrue, reason: input);
        expect(utc.locationName, 'UTC', reason: input);
      }

      final unknownOffset = EasyDateTime.fromZonedIso8601String(
        '2025-12-01T10:30:00-00:00',
      );
      expect(unknownOffset.isUtc, isTrue);
      expect(unknownOffset.locationName, 'UTC');
      expect(unknownOffset.toIso8601String(), '2025-12-01T10:30:00.000Z');
    });

    test('accepts lowercase separators and long fractional seconds', () {
      final lowercase = EasyDateTime.fromZonedIso8601String(
        '2025-07-01t12:00:00z[Europe/Paris]',
      );
      expect(lowercase.locationName, 'Europe/Paris');
      expect(lowercase.hour, 14);

      final longFraction = EasyDateTime.fromZonedIso8601String(
        '2025-07-01T12:00:00.123456789Z',
      );
      expect(longFraction.millisecond, 123);
      expect(longFraction.microsecond, 456);

      final shortFraction = EasyDateTime.fromZonedIso8601String(
        '2025-07-01T12:00:00.5Z',
      );
      expect(shortFraction.millisecond, 500);
      expect(shortFraction.microsecond, 0);
    });

    test('without bracket restores fixed offset or UTC', () {
      final fixed = EasyDateTime.fromZonedIso8601String(
        '2025-12-01T10:30:00+08:00',
      );
      expect(fixed.locationName, 'UTC+08:00');
      expect(fixed.hour, 10);

      final fixedZero = EasyDateTime.fromZonedIso8601String(
        '2025-12-01T10:30:00+00:00',
      );
      expect(fixedZero.toZonedIso8601String(), '2025-12-01T10:30:00.000Z[UTC]');

      final utc = EasyDateTime.fromZonedIso8601String('2025-12-01T10:30:00Z');
      expect(utc.locationName, 'UTC');
      expect(utc.isUtc, isTrue);
      expect(utc.toIso8601String(), '2025-12-01T10:30:00.000Z');
    });

    test('Z and [UTC] produce the same canonical UTC as EasyDateTime.utc', () {
      final expected = EasyDateTime.utc(2025, 12, 1, 10, 30);
      for (final input in [
        '2025-12-01T10:30:00Z',
        '2025-12-01T10:30:00.000Z[UTC]',
        '2025-12-01T10:30:00+00:00[UTC]',
      ]) {
        final actual = EasyDateTime.fromZonedIso8601String(input);
        expect(actual, expected, reason: input);
        expect(actual.toIso8601String(), expected.toIso8601String());
        expect(actual.toString(), expected.toString());
      }
    });

    test('supports extended-year UTC round-trip', () {
      final dt = EasyDateTime.fromZonedIso8601String(
        '+275760-09-13T00:00:00.000Z[UTC]',
      );
      expect(dt.year, 275760);
      expect(dt.locationName, 'UTC');

      final original = EasyDateTime.utc(275760, 9, 13);
      final restored = EasyDateTime.fromZonedIso8601String(
        original.toZonedIso8601String(),
      );
      expect(restored.microsecondsSinceEpoch, original.microsecondsSinceEpoch);
    });

    test('rejects offset/region conflict, unknown region and extra tags', () {
      expect(
        () => EasyDateTime.fromZonedIso8601String(
          '2025-07-01T12:00:00+00:00[Europe/Paris]',
        ),
        throwsA(isA<InvalidTimeZoneException>()),
      );
      expect(
        () => EasyDateTime.fromZonedIso8601String(
          '2025-07-01T12:00:00+00:00[Mars/Phobos]',
        ),
        throwsA(isA<InvalidTimeZoneException>()),
      );
      expect(
        () => EasyDateTime.fromZonedIso8601String(
          '2025-07-01T12:00:00+00:00[Europe/Paris][u-ca=iso8601]',
        ),
        throwsA(isA<InvalidDateFormatException>()),
      );
      expect(
        () => EasyDateTime.fromZonedIso8601String(
          '2025-07-01T12:00:00+00:00[u-ca=iso8601]',
        ),
        throwsA(isA<InvalidDateFormatException>()),
      );
    });

    test('rejects malformed, invalid dates and non-colon offsets', () {
      for (final input in [
        '',
        '2025-02-30T12:00:00+00:00[UTC]',
        '2025-07-01T12:00:00+0000[Europe/Paris]',
        '2025-07-01 12:00:00+02:00[Europe/Paris]',
        '2025-07-01T24:00:00+02:00[Europe/Paris]',
        '2025-07-01T12:00:00+24:00[UTC]',
        '2025-07-01T12:00:00+02:00[Europe/Paris] ',
        '2025-07-01T12:00:00+02:00[Europe/Paris',
        '2025-07-01T12:00:00+02:00trailing',
        '2025-07-01T12:00:00+02:00[!!Europe/Paris]',
        '2025-07-01T12:00:00+02:00[+2:00]',
        '2025-07-01T12:00:00+02:00[Europe Paris]',
      ]) {
        expect(
          () => EasyDateTime.fromZonedIso8601String(input),
          throwsA(isA<InvalidDateFormatException>()),
          reason: input,
        );
      }
    });

    test('format diagnostics use the fixed strict policy', () {
      expect(
        () => EasyDateTime.fromZonedIso8601String('not-a-zoned-timestamp'),
        throwsA(
          isA<InvalidDateFormatException>()
              .having(
                (e) => e.diagnostics.mode,
                'mode',
                EasyParseMode.isoStrict,
              )
              .having(
                (e) => e.diagnostics.offsetResolution,
                'offsetResolution',
                OffsetResolution.fixed,
              )
              .having(
                (e) => e.diagnostics.localTimeResolution,
                'localTimeResolution',
                isNull,
              )
              .having(
                (e) => e.diagnostics.stage,
                'stage',
                ParseFailureStage.validation,
              ),
        ),
      );
    });

    test('unknown region errors carry fixed-policy diagnostics', () {
      expect(
        () => EasyDateTime.fromZonedIso8601String(
          '2025-07-01T12:00:00+00:00[Mars/Phobos]',
        ),
        throwsA(
          isA<InvalidTimeZoneException>()
              .having(
                (e) => e.diagnostics?.mode,
                'mode',
                EasyParseMode.isoStrict,
              )
              .having(
                (e) => e.diagnostics?.offsetResolution,
                'offsetResolution',
                OffsetResolution.fixed,
              )
              .having(
                (e) => e.diagnostics?.localTimeResolution,
                'localTimeResolution',
                isNull,
              )
              .having(
                (e) => e.diagnostics?.stage,
                'stage',
                ParseFailureStage.offsetResolution,
              ),
        ),
      );
    });

    test('rejects invalid numeric bracket offset and out-of-range dates', () {
      for (final input in [
        '2025-07-01T12:00:00+02:00[+24:00]',
        '275761-09-13T00:00:00Z[UTC]',
        '-271821-04-20T00:00:00+01:00[UTC]',
      ]) {
        expect(
          () => EasyDateTime.fromZonedIso8601String(input),
          throwsA(isA<InvalidDateFormatException>()),
          reason: input,
        );
      }
    });

    test('rejects mismatch between numeric timestamp and numeric bracket', () {
      expect(
        () => EasyDateTime.fromZonedIso8601String(
          '2025-07-01T12:00:00+02:00[+03:00]',
        ),
        throwsA(isA<InvalidTimeZoneException>()),
      );
    });

    test('round-trips representative regions and transitions', () {
      final samples = <EasyDateTime>[
        EasyDateTime(2025, 12, 1, 10, 30, 45, 123, 456, TimeZones.tokyo),
        EasyDateTime(
          2025,
          11,
          2,
          1,
          30,
          0,
          0,
          0,
          TimeZones.newYork,
        ).copyWith(localTimeResolution: LocalTimeResolution.earlier),
        EasyDateTime(
          2025,
          11,
          2,
          1,
          30,
          0,
          0,
          0,
          TimeZones.newYork,
        ).copyWith(localTimeResolution: LocalTimeResolution.later),
        EasyDateTime(
          2025,
          10,
          5,
          2,
          15,
          0,
          0,
          0,
          getLocation('Australia/Lord_Howe'),
        ).copyWith(localTimeResolution: LocalTimeResolution.later),
        EasyDateTime(
          2025,
          4,
          6,
          1,
          45,
          0,
          0,
          0,
          getLocation('Australia/Lord_Howe'),
        ).copyWith(localTimeResolution: LocalTimeResolution.earlier),
        EasyDateTime.fromLocalFields(
          year: 2011,
          month: 12,
          day: 30,
          hour: 12,
          location: getLocation('Pacific/Apia'),
          localTimeResolution: LocalTimeResolution.later,
        ),
        EasyDateTime(1850, 1, 1, 12, 0, 0, 0, 0, TimeZones.paris),
        EasyDateTime.utc(2025, 12, 1, 10, 30),
      ];

      for (final original in samples) {
        final encoded = original.toZonedIso8601String();
        final restored = EasyDateTime.fromZonedIso8601String(encoded);
        expect(restored.locationName, original.locationName, reason: encoded);
        expect(
          restored.microsecondsSinceEpoch,
          original.microsecondsSinceEpoch,
          reason: encoded,
        );
        expect(
          (
            restored.year,
            restored.month,
            restored.day,
            restored.hour,
            restored.minute,
            restored.second,
            restored.millisecond,
            restored.microsecond,
          ),
          (
            original.year,
            original.month,
            original.day,
            original.hour,
            original.minute,
            original.second,
            original.millisecond,
            original.microsecond,
          ),
          reason: encoded,
        );
        expect(restored.toZonedIso8601String(), encoded);
      }
    });
  });
}
