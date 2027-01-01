library;

import 'package:easy_date_time/easy_date_time.dart';
import 'package:test/test.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as timezone;

EasyDateTime local(
  int year,
  int month,
  int day,
  int hour,
  int minute,
  Location location,
  LocalTimeResolution resolution, {
  int second = 0,
  int millisecond = 0,
  int microsecond = 0,
}) {
  return EasyDateTime.fromLocalFields(
    year: year,
    month: month,
    day: day,
    hour: hour,
    minute: minute,
    second: second,
    millisecond: millisecond,
    microsecond: microsecond,
    location: location,
    localTimeResolution: resolution,
  );
}

void main() {
  setUpAll(() {
    tz.initializeTimeZones();
    EasyDateTime.initializeTimeZone();
  });

  tearDown(() {
    EasyDateTime.clearDefaultLocation();
  });

  group('LocalTimeResolution constructor semantics', () {
    test('unique local times are unchanged for every resolution', () {
      for (final resolution in LocalTimeResolution.values) {
        final dt = local(
          2026,
          1,
          18,
          10,
          30,
          TimeZones.tokyo,
          resolution,
          second: 45,
          millisecond: 123,
          microsecond: 456,
        );
        expect(dt.locationName, 'Asia/Tokyo');
        expect(
          (
            dt.year,
            dt.month,
            dt.day,
            dt.hour,
            dt.minute,
            dt.second,
            dt.millisecond,
            dt.microsecond,
          ),
          (2026, 1, 18, 10, 30, 45, 123, 456),
        );
      }
    });

    test('New York spring gap resolves per policy', () {
      final earlier = local(
        2025,
        3,
        9,
        2,
        30,
        TimeZones.newYork,
        LocalTimeResolution.earlier,
      );
      final later = local(
        2025,
        3,
        9,
        2,
        30,
        TimeZones.newYork,
        LocalTimeResolution.later,
      );
      final compatible = local(
        2025,
        3,
        9,
        2,
        30,
        TimeZones.newYork,
        LocalTimeResolution.compatible,
      );

      expect((earlier.hour, earlier.minute), (1, 30));
      expect(earlier.timeZoneOffset, const Duration(hours: -5));
      expect((later.hour, later.minute), (3, 30));
      expect(later.timeZoneOffset, const Duration(hours: -4));
      expect(compatible.isAtSameMomentAs(later), isTrue);
    });

    test('New York fall overlap resolves per policy', () {
      final earlier = local(
        2025,
        11,
        2,
        1,
        30,
        TimeZones.newYork,
        LocalTimeResolution.earlier,
      );
      final later = local(
        2025,
        11,
        2,
        1,
        30,
        TimeZones.newYork,
        LocalTimeResolution.later,
      );
      final compatible = local(
        2025,
        11,
        2,
        1,
        30,
        TimeZones.newYork,
        LocalTimeResolution.compatible,
      );

      expect(earlier.timeZoneOffset, const Duration(hours: -4));
      expect(later.timeZoneOffset, const Duration(hours: -5));
      expect(earlier.isAtSameMomentAs(compatible), isTrue);
      expect(later.difference(earlier), const Duration(hours: 1));
    });

    test('compatible overlap is region-independent (London and Sydney)', () {
      final londonEarlier = local(
        2025,
        10,
        26,
        1,
        30,
        TimeZones.london,
        LocalTimeResolution.earlier,
      );
      final londonCompatible = local(
        2025,
        10,
        26,
        1,
        30,
        TimeZones.london,
        LocalTimeResolution.compatible,
      );
      final londonLater = local(
        2025,
        10,
        26,
        1,
        30,
        TimeZones.london,
        LocalTimeResolution.later,
      );
      expect(londonEarlier.timeZoneOffset, const Duration(hours: 1));
      expect(londonCompatible.isAtSameMomentAs(londonEarlier), isTrue);
      expect(londonLater.timeZoneOffset, Duration.zero);

      final sydneyEarlier = local(
        2025,
        4,
        6,
        2,
        30,
        TimeZones.sydney,
        LocalTimeResolution.earlier,
      );
      final sydneyCompatible = local(
        2025,
        4,
        6,
        2,
        30,
        TimeZones.sydney,
        LocalTimeResolution.compatible,
      );
      final sydneyLater = local(
        2025,
        4,
        6,
        2,
        30,
        TimeZones.sydney,
        LocalTimeResolution.later,
      );
      expect(sydneyEarlier.timeZoneOffset, const Duration(hours: 11));
      expect(sydneyCompatible.isAtSameMomentAs(sydneyEarlier), isTrue);
      expect(sydneyLater.timeZoneOffset, const Duration(hours: 10));
    });

    test('reject throws typed exception for gaps and overlaps', () {
      expect(
        () => local(
          2025,
          3,
          9,
          2,
          30,
          TimeZones.newYork,
          LocalTimeResolution.reject,
        ),
        throwsA(
          isA<InvalidLocalTimeException>()
              .having((e) => e.issue, 'issue', LocalTimeIssue.nonexistent)
              .having(
                (e) => e.resolution,
                'resolution',
                LocalTimeResolution.reject,
              )
              .having((e) => e.locationName, 'locationName', 'America/New_York')
              .having((e) => e.hour, 'hour', 2)
              .having((e) => e.minute, 'minute', 30)
              .having(
                (e) => e.message,
                'message',
                'Local time 2025-03-09 02:30:00.000000 does not exist in '
                    '"America/New_York"',
              )
              .having(
                (e) => e.toString(),
                'toString',
                'InvalidLocalTimeException: Local time 2025-03-09 '
                    '02:30:00.000000 does not exist in "America/New_York"',
              ),
        ),
      );

      expect(
        () => local(
          2025,
          11,
          2,
          1,
          30,
          TimeZones.newYork,
          LocalTimeResolution.reject,
        ),
        throwsA(
          isA<InvalidLocalTimeException>()
              .having((e) => e.issue, 'issue', LocalTimeIssue.ambiguous)
              .having((e) => e.year, 'year', 2025)
              .having((e) => e.month, 'month', 11)
              .having((e) => e.day, 'day', 2)
              .having(
                (e) => e.message,
                'message',
                'Local time 2025-11-02 01:30:00.000000 is ambiguous in '
                    '"America/New_York"',
              )
              .having(
                (e) => e.toString(),
                'toString',
                contains('2025-11-02 01:30:00.000000 is ambiguous'),
              ),
        ),
      );
    });

    test('handles 30-minute transition (Lord Howe)', () {
      final lordHowe = getLocation('Australia/Lord_Howe');
      final earlier = local(
        2025,
        10,
        5,
        2,
        15,
        lordHowe,
        LocalTimeResolution.earlier,
      );
      final later = local(
        2025,
        10,
        5,
        2,
        15,
        lordHowe,
        LocalTimeResolution.later,
      );

      expect((earlier.hour, earlier.minute), (1, 45));
      expect(earlier.timeZoneOffset, const Duration(hours: 10, minutes: 30));
      expect((later.hour, later.minute), (2, 45));
      expect(later.timeZoneOffset, const Duration(hours: 11));
    });

    test('handles a skipped calendar day (Pacific/Apia 2011-12-30)', () {
      final apia = getLocation('Pacific/Apia');
      final earlier = local(
        2011,
        12,
        30,
        12,
        0,
        apia,
        LocalTimeResolution.earlier,
      );
      final later = local(2011, 12, 30, 12, 0, apia, LocalTimeResolution.later);

      expect(
        (earlier.year, earlier.month, earlier.day, earlier.hour),
        (2011, 12, 29, 12),
      );
      expect(earlier.timeZoneOffset, const Duration(hours: -10));
      expect(
        (later.year, later.month, later.day, later.hour),
        (2011, 12, 31, 12),
      );
      expect(later.timeZoneOffset, const Duration(hours: 14));
    });

    test('handles Los Angeles gap and overlap policies', () {
      final la = TimeZones.losAngeles;
      final springEarlier = local(
        2025,
        3,
        9,
        2,
        30,
        la,
        LocalTimeResolution.earlier,
      );
      final springLater = local(
        2025,
        3,
        9,
        2,
        30,
        la,
        LocalTimeResolution.later,
      );
      expect((springEarlier.hour, springEarlier.minute), (1, 30));
      expect((springLater.hour, springLater.minute), (3, 30));

      final fallEarlier = local(
        2025,
        11,
        2,
        1,
        30,
        la,
        LocalTimeResolution.earlier,
      );
      final fallLater = local(
        2025,
        11,
        2,
        1,
        30,
        la,
        LocalTimeResolution.later,
      );
      expect(fallEarlier.timeZoneOffset, const Duration(hours: -7));
      expect(fallLater.timeZoneOffset, const Duration(hours: -8));
    });

    test('preserves microseconds through gap and overlap policies', () {
      final gap = local(
        2025,
        3,
        9,
        2,
        30,
        TimeZones.newYork,
        LocalTimeResolution.later,
        second: 45,
        millisecond: 123,
        microsecond: 456,
      );
      expect(
        (gap.hour, gap.minute, gap.second, gap.millisecond, gap.microsecond),
        (3, 30, 45, 123, 456),
      );

      final overlap = local(
        2025,
        11,
        2,
        1,
        30,
        TimeZones.newYork,
        LocalTimeResolution.later,
        second: 45,
        millisecond: 123,
        microsecond: 456,
      );
      expect(
        (
          overlap.hour,
          overlap.minute,
          overlap.second,
          overlap.millisecond,
          overlap.microsecond,
        ),
        (1, 30, 45, 123, 456),
      );
    });

    test('applies policies unchanged to fixed-offset locations', () {
      final fixed = EasyDateTime.parse(
        '2026-01-18T10:30:00+05:45',
        options: const EasyParseOptions(),
      ).location;
      final dt = local(2026, 1, 18, 10, 30, fixed, LocalTimeResolution.reject);
      expect(dt.locationName, 'UTC+05:45');
      expect(dt.timeZoneOffset, const Duration(hours: 5, minutes: 45));
    });

    test('reports an out-of-range instant as RangeError, not a gap', () {
      expect(
        () => local(
          275760,
          9,
          13,
          0,
          0,
          TimeZones.newYork,
          LocalTimeResolution.reject,
        ),
        throwsA(isA<RangeError>()),
      );
      expect(
        () => local(
          -271821,
          4,
          20,
          0,
          0,
          TimeZones.tokyo,
          LocalTimeResolution.compatible,
        ),
        throwsA(isA<RangeError>()),
      );
    });

    test('null resolution preserves legacy implicit behavior', () {
      final legacy = EasyDateTime(
        2025,
        11,
        2,
        1,
        30,
        0,
        0,
        0,
        TimeZones.london,
      );
      final expected = timezone.TZDateTime(
        TimeZones.london,
        2025,
        11,
        2,
        1,
        30,
      );

      expect(legacy.isAtSameMomentAs(expected), isTrue);
      expect(legacy.timeZoneOffset, Duration.zero);
    });
  });

  group('LocalTimeResolution on local-field relocation', () {
    late timezone.Location ny;

    setUp(() {
      ny = TimeZones.newYork;
    });

    test('copyWith re-resolves an overlap occurrence with the policy', () {
      final overlap = local(2025, 11, 2, 1, 30, ny, LocalTimeResolution.later);
      expect(overlap.timeZoneOffset, const Duration(hours: -5));

      final copied = overlap.copyWith(
        minute: 45,
        localTimeResolution: LocalTimeResolution.earlier,
      );
      expect(copied.timeZoneOffset, const Duration(hours: -4));
    });

    test('copyWithClamped applies the policy when landing on an overlap', () {
      final october = EasyDateTime(2025, 10, 2, 1, 30, 0, 0, 0, ny);

      expect(
        () => october.copyWithClamped(
          month: 11,
          localTimeResolution: LocalTimeResolution.reject,
        ),
        throwsA(
          isA<InvalidLocalTimeException>().having(
            (e) => e.issue,
            'issue',
            LocalTimeIssue.ambiguous,
          ),
        ),
      );
      expect(
        october
            .copyWithClamped(
              month: 11,
              localTimeResolution: LocalTimeResolution.earlier,
            )
            .timeZoneOffset,
        const Duration(hours: -4),
      );
      expect(
        october
            .copyWithClamped(
              month: 11,
              localTimeResolution: LocalTimeResolution.later,
            )
            .timeZoneOffset,
        const Duration(hours: -5),
      );
    });

    test('calendar day arithmetic applies policies at a gap', () {
      final beforeGap = EasyDateTime(2025, 3, 8, 2, 30, 0, 0, 0, ny);
      expect(
        () => beforeGap.addCalendarDays(
          1,
          localTimeResolution: LocalTimeResolution.reject,
        ),
        throwsA(isA<InvalidLocalTimeException>()),
      );

      final earlierGap = beforeGap.addCalendarDays(
        1,
        localTimeResolution: LocalTimeResolution.earlier,
      );
      expect((earlierGap.month, earlierGap.day, earlierGap.hour), (3, 9, 1));

      final afterGap = EasyDateTime(2025, 3, 10, 2, 30, 0, 0, 0, ny);
      expect(
        () => afterGap.subtractCalendarDays(
          1,
          localTimeResolution: LocalTimeResolution.reject,
        ),
        throwsA(isA<InvalidLocalTimeException>()),
      );
    });

    test('startOf handles a midnight gap while endOf remains valid', () {
      final saoPaulo = getLocation('America/Sao_Paulo');
      final dstDay = EasyDateTime(2018, 11, 4, 12, 0, 0, 0, 0, saoPaulo);
      expect(
        () => dstDay.startOf(
          DateTimeUnit.day,
          localTimeResolution: LocalTimeResolution.reject,
        ),
        throwsA(isA<InvalidLocalTimeException>()),
      );
      final midnight = dstDay.startOf(
        DateTimeUnit.day,
        localTimeResolution: LocalTimeResolution.compatible,
      );
      expect((midnight.year, midnight.month, midnight.day), (2018, 11, 4));
      expect(midnight.hour, 1);
      expect(midnight.locationName, 'America/Sao_Paulo');

      final end = dstDay.endOf(
        DateTimeUnit.day,
        localTimeResolution: LocalTimeResolution.reject,
      );
      expect((end.hour, end.minute), (23, 59));
    });

    test('startOf hour and endOf hour resolve overlap occurrences', () {
      final overlap = local(2025, 11, 2, 1, 30, ny, LocalTimeResolution.later);

      final start = overlap.startOf(
        DateTimeUnit.hour,
        localTimeResolution: LocalTimeResolution.earlier,
      );
      expect(start.timeZoneOffset, const Duration(hours: -4));
      expect((start.hour, start.minute), (1, 0));

      final end = overlap.endOf(
        DateTimeUnit.hour,
        localTimeResolution: LocalTimeResolution.later,
      );
      expect(end.timeZoneOffset, const Duration(hours: -5));
      expect((end.hour, end.minute), (1, 59));
    });

    test('explicit calendar methods match legacy getters', () {
      final dt = EasyDateTime(
        2025,
        6,
        15,
        14,
        30,
        15,
        200,
        300,
        TimeZones.newYork,
      );
      final pairs = [
        (
          dt.dateOnly,
          dt.startOf(
            DateTimeUnit.day,
            localTimeResolution: LocalTimeResolution.reject,
          ),
        ),
        (
          dt.startOfDay,
          dt.startOf(
            DateTimeUnit.day,
            localTimeResolution: LocalTimeResolution.reject,
          ),
        ),
        (
          dt.endOfDay,
          dt.endOf(
            DateTimeUnit.day,
            localTimeResolution: LocalTimeResolution.reject,
          ),
        ),
        (
          dt.startOfMonth,
          dt.startOf(
            DateTimeUnit.month,
            localTimeResolution: LocalTimeResolution.reject,
          ),
        ),
        (
          dt.endOfMonth,
          dt.endOf(
            DateTimeUnit.month,
            localTimeResolution: LocalTimeResolution.reject,
          ),
        ),
        (
          dt.tomorrow,
          dt.addCalendarDays(
            1,
            localTimeResolution: LocalTimeResolution.reject,
          ),
        ),
        (
          dt.yesterday,
          dt.subtractCalendarDays(
            1,
            localTimeResolution: LocalTimeResolution.reject,
          ),
        ),
      ];

      for (final (legacy, explicit) in pairs) {
        expect(explicit.microsecondsSinceEpoch, legacy.microsecondsSinceEpoch);
        expect(explicit.locationName, legacy.locationName);
      }
    });
  });

  group('LocalTimeResolution parsing', () {
    test('EasyParseOptions defaults localTimeResolution to null', () {
      const options = EasyParseOptions();
      expect(options.localTimeResolution, isNull);
      expect(
        const EasyParseOptions(
          localTimeResolution: LocalTimeResolution.reject,
        ).localTimeResolution,
        LocalTimeResolution.reject,
      );
    });

    test('parse throws the local-time exception at a gap', () {
      EasyDateTime.setDefaultLocation(TimeZones.newYork);
      const options = EasyParseOptions(
        mode: EasyParseMode.isoStrict,
        localTimeResolution: LocalTimeResolution.reject,
      );

      expect(
        () => EasyDateTime.parse('2025-03-09T02:30:00', options: options),
        throwsA(
          isA<InvalidLocalTimeException>()
              .having((e) => e.issue, 'issue', LocalTimeIssue.nonexistent)
              .having(
                (e) => e.resolution,
                'resolution',
                LocalTimeResolution.reject,
              )
              .having(
                (e) => e.diagnostics?.stage,
                'diagnostics.stage',
                ParseFailureStage.validation,
              )
              .having(
                (e) => e.diagnostics?.mode,
                'diagnostics.mode',
                EasyParseMode.isoStrict,
              )
              .having(
                (e) => e.diagnostics?.offsetResolution,
                'diagnostics.offsetResolution',
                OffsetResolution.fixed,
              )
              .having(
                (e) => e.message,
                'message',
                'Local time 2025-03-09 02:30:00.000000 does not exist in '
                    '"America/New_York"',
              ),
        ),
      );
      expect(
        EasyDateTime.tryParse('2025-03-09T02:30:00', options: options),
        isNull,
      );
    });

    test('parse throws the local-time exception at an overlap', () {
      EasyDateTime.setDefaultLocation(TimeZones.newYork);
      const options = EasyParseOptions(
        localTimeResolution: LocalTimeResolution.reject,
      );

      expect(
        () => EasyDateTime.parse('2025-11-02T01:30:00', options: options),
        throwsA(
          isA<InvalidLocalTimeException>()
              .having((e) => e.issue, 'issue', LocalTimeIssue.ambiguous)
              .having(
                (e) => e.diagnostics?.stage,
                'diagnostics.stage',
                ParseFailureStage.validation,
              ),
        ),
      );
      expect(
        EasyDateTime.tryParse('2025-11-02T01:30:00', options: options),
        isNull,
      );
    });

    test('normalized input still throws the local-time exception', () {
      EasyDateTime.setDefaultLocation(TimeZones.newYork);
      const options = EasyParseOptions(
        localTimeResolution: LocalTimeResolution.reject,
      );

      expect(
        () => EasyDateTime.parse('2025/03/09 02:30:00', options: options),
        throwsA(
          isA<InvalidLocalTimeException>()
              .having((e) => e.issue, 'issue', LocalTimeIssue.nonexistent)
              .having(
                (e) => e.diagnostics?.stage,
                'diagnostics.stage',
                ParseFailureStage.validation,
              ),
        ),
      );
      expect(
        EasyDateTime.tryParse('2025/03/09 02:30:00', options: options),
        isNull,
      );
    });

    test('hour-only input offsets are rejected when a policy is set', () {
      EasyDateTime.setDefaultLocation(TimeZones.newYork);
      const options = EasyParseOptions(
        localTimeResolution: LocalTimeResolution.reject,
      );

      for (final input in ['2025-03-09T02:30+00', '2025-06-01T12:00+08']) {
        final legacy = EasyDateTime.parse(input);
        expect(legacy.locationName, 'America/New_York', reason: input);
        expect(
          () => EasyDateTime.parse(input, options: options),
          throwsA(
            isA<InvalidDateFormatException>().having(
              (e) => e.diagnostics.stage,
              'diagnostics.stage',
              ParseFailureStage.validation,
            ),
          ),
          reason: input,
        );
        expect(EasyDateTime.tryParse(input, options: options), isNull);
      }
    });

    test('hour-only offsets remain supported with a policy and location', () {
      const input = '2025-06-01T12:00+08';
      final expected = EasyDateTime.parse(input, location: TimeZones.tokyo);
      final actual = EasyDateTime.parse(
        input,
        location: TimeZones.tokyo,
        options: const EasyParseOptions(
          localTimeResolution: LocalTimeResolution.reject,
        ),
      );

      expect(actual.locationName, 'Asia/Tokyo');
      expect(actual.microsecondsSinceEpoch, expected.microsecondsSinceEpoch);
    });

    test('complete offsets and Z still bypass local-time policy', () {
      EasyDateTime.setDefaultLocation(TimeZones.newYork);
      const options = EasyParseOptions(
        localTimeResolution: LocalTimeResolution.reject,
      );

      for (final input in [
        '2025-06-01T12:00+08:00',
        '2025-06-01T12:00-0330',
        '2025-06-01T12:00Z',
      ]) {
        final actual = EasyDateTime.parse(input, options: options);
        expect(actual.isAtSameMomentAs(DateTime.parse(input)), isTrue);
      }
    });

    test('parse resolves gap and overlap according to policy', () {
      EasyDateTime.setDefaultLocation(TimeZones.newYork);

      final earlierGap = EasyDateTime.parse(
        '2025-03-09T02:30:00',
        options: const EasyParseOptions(
          localTimeResolution: LocalTimeResolution.earlier,
        ),
      );
      expect(
        (earlierGap.hour, earlierGap.minute, earlierGap.timeZoneOffset),
        (1, 30, const Duration(hours: -5)),
      );

      final compatibleGap = EasyDateTime.parse(
        '2025-03-09T02:30:00',
        options: const EasyParseOptions(),
      );
      expect(
        (
          compatibleGap.hour,
          compatibleGap.minute,
          compatibleGap.timeZoneOffset,
        ),
        (3, 30, const Duration(hours: -4)),
      );

      final laterOverlap = EasyDateTime.parse(
        '2025-11-02T01:30:00',
        options: const EasyParseOptions(
          localTimeResolution: LocalTimeResolution.later,
        ),
      );
      expect(
        (laterOverlap.hour, laterOverlap.timeZoneOffset),
        (1, const Duration(hours: -5)),
      );
    });

    test('explicit location parse keeps host-projection semantics', () {
      const input = '2025-03-09T02:30:00';
      final expected = timezone.TZDateTime.from(
        DateTime.parse(input),
        TimeZones.tokyo,
      );
      final result = EasyDateTime.parse(
        input,
        location: TimeZones.tokyo,
        options: const EasyParseOptions(
          localTimeResolution: LocalTimeResolution.reject,
        ),
      );
      expect(result.locationName, 'Asia/Tokyo');
      expect(result.isAtSameMomentAs(expected), isTrue);
      expect(result.toIso8601String(), expected.toIso8601String());
    });

    test('format failures remain invalid date format exceptions', () {
      const options = EasyParseOptions(
        localTimeResolution: LocalTimeResolution.reject,
      );
      for (final call in [
        () => EasyDateTime.parse('not-a-date', options: options),
        () => EasyDateTime.parse(
          'not-a-date',
          location: TimeZones.tokyo,
          options: options,
        ),
      ]) {
        expect(call, throwsA(isA<InvalidDateFormatException>()));
      }
    });
  });
}
