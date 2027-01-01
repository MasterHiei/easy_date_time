import 'package:timezone/timezone.dart';

import 'date_time_unit.dart';
import 'easy_date_time_config.dart' as config;
import 'easy_date_time_init.dart' as init;
import 'exceptions/exceptions.dart';
import 'parsing/easy_parse_options.dart';
import 'parsing/fixed_offset_location.dart';
import 'parsing/local_time_resolution.dart';
import 'timezones.dart';

part 'easy_date_time_formatting.dart';
part 'easy_date_time_local_resolution.dart';
part 'easy_date_time_parsing.dart';
part 'easy_date_time_utilities.dart';
part 'easy_date_time_zoned_iso8601.dart';

/// A timezone-aware DateTime implementation.
///
/// [EasyDateTime] implements Dart's [DateTime] interface and adds full IANA
/// timezone support. Its values can be supplied to APIs that accept [DateTime].
/// This does not change static extension dispatch: extension members use the
/// receiver's static type and can return a core [DateTime].
///
/// **Key characteristics:**
/// - Implements [DateTime] and can be supplied to [DateTime]-typed parameters
/// - Supports any IANA timezone (Asia/Tokyo, America/New_York, etc.)
/// - Parses date and time fields with explicit timezone policies
/// - Immutable and safe to pass between isolates
///
/// ## Creating instances
///
/// ```dart
/// // Current time (uses the global default or configured local location)
/// final now = EasyDateTime.now();
///
/// // Current time in a specific timezone
/// final shanghai = EasyDateTime.now(location: TimeZones.shanghai);
///
/// // Specific date/time (uses the global default or configured local location)
/// final meeting = EasyDateTime(2025, 12, 1, 14, 30);
///
/// // Specific date/time in a timezone
/// final chinaTime = EasyDateTime(
///   2025,
///   12,
///   1,
///   14,
///   30,
///   0,
///   0,
///   0,
///   TimeZones.shanghai,
/// );
/// ```
///
/// ## Global timezone setting
///
/// ```dart
/// // Set global default timezone to China
/// EasyDateTime.setDefaultLocation(TimeZones.shanghai);
///
/// // All operations now default to China time (UTC+8)
/// final now = EasyDateTime.now(); // Shanghai time
/// ```
///
/// ## Timezone conversion
///
/// ```dart
/// final shanghai = EasyDateTime.now(location: TimeZones.shanghai);
/// final utc = shanghai.toUtc();
/// final newYork = shanghai.inLocation(TimeZones.newYork);
/// // Shanghai 20:00 = UTC 12:00 = New York 07:00
/// ```
///
/// ## Arithmetic operations
///
/// ```dart
/// final now = EasyDateTime.now();
/// final tomorrow = now + Duration(days: 1);
/// final lastWeek = now - Duration(days: 7);
/// final diff = tomorrow.difference(now); // Duration(days: 1)
/// ```
/// {@template easyDateTime}
/// This class is immutable and can be safely used as a value object.
/// {@endtemplate}
class EasyDateTime implements DateTime {
  /// The underlying TZDateTime from the timezone package.
  final TZDateTime _tzDateTime;

  /// Validates that [isUtc] and [location] are mutually exclusive.
  ///
  /// Throws [ArgumentError] if both are specified.
  static void _validateUtcLocation(bool isUtc, Location? location) {
    if (isUtc && location != null) {
      throw ArgumentError.value(
        location,
        'location',
        'Cannot specify location when isUtc is true',
      );
    }
  }

  /// Creates an [EasyDateTime] from the given components.
  ///
  /// If [location] is not provided, uses the global default timezone
  /// (set via [setDefaultLocation]) or the configured local location.
  ///
  /// ## DST Boundary Behavior
  ///
  /// The underlying timezone database resolves local times in DST gaps and
  /// overlaps, and its choice can differ by region. Use
  /// [EasyDateTime.fromLocalFields] with [LocalTimeResolution] when you need a
  /// specific policy.
  ///
  /// **Throws [TimeZoneNotInitializedException]** if [EasyDateTime.initializeTimeZone]
  /// has not been called at app startup.
  ///
  /// ```dart
  /// // Uses the global default or configured local location
  /// final dt = EasyDateTime(2025, 12, 25, 10, 30);
  ///
  /// // Explicitly specify timezone
  /// final dt = EasyDateTime(
  ///   2025,
  ///   12,
  ///   25,
  ///   10,
  ///   30,
  ///   0,
  ///   0,
  ///   0,
  ///   getLocation('Asia/Shanghai'),
  /// );
  /// ```
  EasyDateTime(
    int year, [
    int month = 1,
    int day = 1,
    int hour = 0,
    int minute = 0,
    int second = 0,
    int millisecond = 0,
    int microsecond = 0,
    Location? location,
  ]) : _tzDateTime = TZDateTime(
         location ?? config.effectiveDefaultLocation,
         year,
         month,
         day,
         hour,
         minute,
         second,
         millisecond,
         microsecond,
       );

  /// Creates an [EasyDateTime] from local calendar and clock fields.
  ///
  /// Pass [localTimeResolution] to resolve a gap or overlap explicitly; see
  /// [LocalTimeResolution] for the available policies. Passing `null` keeps
  /// the legacy implicit resolution. If [location] is omitted, the configured
  /// default or local location is used.
  ///
  /// **Throws [InvalidLocalTimeException]** when [localTimeResolution] rejects
  /// a gap or overlap.
  ///
  /// **Throws [TimeZoneNotInitializedException]** if the timezone database has
  /// not been initialized and a location from the database is required.
  ///
  /// ```dart
  /// final ny = TimeZones.newYork;
  /// final shifted = EasyDateTime.fromLocalFields(
  ///   year: 2025,
  ///   month: 3,
  ///   day: 9,
  ///   hour: 2,
  ///   minute: 30,
  ///   location: ny,
  ///   localTimeResolution: LocalTimeResolution.compatible,
  /// );
  /// // 2025-03-09 03:30-04:00; LocalTimeResolution.reject throws
  /// // InvalidLocalTimeException for the same fields.
  /// ```
  factory EasyDateTime.fromLocalFields({
    required int year,
    int month = 1,
    int day = 1,
    int hour = 0,
    int minute = 0,
    int second = 0,
    int millisecond = 0,
    int microsecond = 0,
    Location? location,
    LocalTimeResolution? localTimeResolution,
  }) {
    return EasyDateTime._(
      _createLocalTzDateTime(location ?? config.effectiveDefaultLocation, (
        year: year,
        month: month,
        day: day,
        hour: hour,
        minute: minute,
        second: second,
        millisecond: millisecond,
        microsecond: microsecond,
      ), localTimeResolution),
    );
  }

  /// Creates an [EasyDateTime] from an existing [TZDateTime].
  EasyDateTime._(this._tzDateTime);

  /// Creates an [EasyDateTime] representing the current time.
  ///
  /// If [location] is not provided, uses the global default timezone
  /// (set via [setDefaultLocation]) or the configured local location.
  ///
  /// **Important**: Call [initializeTimeZone] before using this method
  /// if you need proper timezone support.
  ///
  /// **Throws [TimeZoneNotInitializedException]** if [EasyDateTime.initializeTimeZone]
  /// has not been called at app startup.
  ///
  /// ```dart
  /// // Uses the global default or configured local location
  /// final now = EasyDateTime.now();
  ///
  /// // Explicitly specify timezone
  /// final nowInTokyo = EasyDateTime.now(location: getLocation('Asia/Tokyo'));
  /// ```
  factory EasyDateTime.now({Location? location}) {
    return EasyDateTime._(
      TZDateTime.now(location ?? config.effectiveDefaultLocation),
    );
  }

  /// Creates a UTC [EasyDateTime] representing the current moment.
  ///
  /// This is equivalent to `EasyDateTime.now(location: TimeZones.utc)`.
  ///
  /// Unlike [now] which uses the global default timezone, this method
  /// always returns UTC time. This is useful for timestamps that should
  /// be timezone-agnostic.
  ///
  /// This method provides equivalent functionality to [DateTime.timestamp].
  ///
  /// ```dart
  /// final utcNow = EasyDateTime.timestamp();
  /// print(utcNow.locationName); // 'UTC'
  /// print(utcNow.timeZoneOffset); // Duration.zero
  /// ```
  factory EasyDateTime.timestamp() {
    return EasyDateTime._(TZDateTime.now(getLocation('UTC')));
  }

  /// Creates an [EasyDateTime] in UTC from the given components.
  ///
  /// ```dart
  /// final utc = EasyDateTime.utc(2025, 12, 25, 10, 30);
  /// ```
  factory EasyDateTime.utc(
    int year, [
    int month = 1,
    int day = 1,
    int hour = 0,
    int minute = 0,
    int second = 0,
    int millisecond = 0,
    int microsecond = 0,
  ]) {
    return EasyDateTime._(
      TZDateTime.utc(
        year,
        month,
        day,
        hour,
        minute,
        second,
        millisecond,
        microsecond,
      ),
    );
  }

  /// Creates an [EasyDateTime] from a standard [DateTime].
  ///
  /// The [dateTime] is interpreted as a moment in time, and the resulting
  /// [EasyDateTime] represents that same moment in the specified [location].
  ///
  /// If [location] is not provided, uses the global default or configured local
  /// location.
  ///
  /// ```dart
  /// final dt = DateTime.utc(2025, 12, 25, 10, 0);
  /// final tokyo = EasyDateTime.fromDateTime(dt,
  ///   location: getLocation('Asia/Tokyo'),
  /// );
  /// print(tokyo.hour); // 19 (UTC+9)
  /// ```
  factory EasyDateTime.fromDateTime(DateTime dateTime, {Location? location}) {
    return EasyDateTime._(
      TZDateTime.from(dateTime, location ?? config.effectiveDefaultLocation),
    );
  }

  /// Creates an [EasyDateTime] from milliseconds since Unix epoch.
  ///
  /// The [milliseconds] value is interpreted as the number of milliseconds
  /// since January 1, 1970 00:00:00 UTC (Unix epoch).
  ///
  /// ## Parameters
  ///
  /// - [location]: The timezone to display the result in. If not provided,
  ///   uses the global default (set via [setDefaultLocation]) or configured
  ///   local location.
  /// - [isUtc]: If `true`, returns a UTC datetime. This is provided for
  ///   compatibility with [DateTime.fromMillisecondsSinceEpoch].
  ///
  /// **Note**: [isUtc] and [location] are mutually exclusive. Specifying both
  /// throws an [ArgumentError].
  ///
  /// ## Examples
  ///
  /// ```dart
  /// const milliseconds = 1735689600000;
  /// // Basic usage (uses default or configured local location)
  /// final dt = EasyDateTime.fromMillisecondsSinceEpoch(milliseconds);
  ///
  /// // With explicit UTC (matching DateTime UTC construction)
  /// final utc = EasyDateTime.fromMillisecondsSinceEpoch(
  ///   milliseconds,
  ///   isUtc: true,
  /// );
  ///
  /// // With explicit timezone
  /// final tokyo = EasyDateTime.fromMillisecondsSinceEpoch(
  ///   milliseconds,
  ///   location: TimeZones.tokyo,
  /// );
  /// ```
  factory EasyDateTime.fromMillisecondsSinceEpoch(
    int milliseconds, {
    Location? location,
    bool isUtc = false,
  }) {
    _validateUtcLocation(isUtc, location);
    if (isUtc) {
      return EasyDateTime._(
        TZDateTime.fromMillisecondsSinceEpoch(getLocation('UTC'), milliseconds),
      );
    }

    return EasyDateTime._(
      TZDateTime.fromMillisecondsSinceEpoch(
        location ?? config.effectiveDefaultLocation,
        milliseconds,
      ),
    );
  }

  /// Creates an [EasyDateTime] from seconds since Unix epoch.
  ///
  /// This is useful for parsing Unix timestamps from backend APIs that return
  /// seconds (common in Python, Go, Rust, and Unix-based systems).
  ///
  /// ## Parameters
  ///
  /// - [location]: The timezone to display the result in. If not provided,
  ///   uses the global default (set via [setDefaultLocation]) or configured
  ///   local location.
  /// - [isUtc]: If `true`, returns a UTC datetime. This is provided for
  ///   compatibility with [DateTime.fromMillisecondsSinceEpoch].
  ///
  /// **Note**: [isUtc] and [location] are mutually exclusive. Specifying both
  /// throws an [ArgumentError].
  ///
  /// ## Examples
  ///
  /// ```dart
  /// // Basic usage (uses default or configured local location)
  /// final dt = EasyDateTime.fromSecondsSinceEpoch(1733644200);
  ///
  /// // With explicit UTC
  /// final utc = EasyDateTime.fromSecondsSinceEpoch(1733644200, isUtc: true);
  ///
  /// // With explicit timezone
  /// final tokyo = EasyDateTime.fromSecondsSinceEpoch(
  ///   1733644200,
  ///   location: TimeZones.tokyo,
  /// );
  /// ```
  factory EasyDateTime.fromSecondsSinceEpoch(
    int seconds, {
    Location? location,
    bool isUtc = false,
  }) {
    _validateUtcLocation(isUtc, location);
    if (isUtc) {
      return EasyDateTime._(
        TZDateTime.fromMillisecondsSinceEpoch(
          getLocation('UTC'),
          seconds * 1000,
        ),
      );
    }

    return EasyDateTime.fromMillisecondsSinceEpoch(
      seconds * 1000,
      location: location,
    );
  }

  /// Creates an [EasyDateTime] from microseconds since Unix epoch.
  ///
  /// ## Parameters
  ///
  /// - [location]: The timezone to display the result in. If not provided,
  ///   uses the global default (set via [setDefaultLocation]) or configured
  ///   local location.
  /// - [isUtc]: If `true`, returns a UTC datetime. This is provided for
  ///   compatibility with [DateTime.fromMicrosecondsSinceEpoch].
  ///
  /// **Note**: [isUtc] and [location] are mutually exclusive. Specifying both
  /// throws an [ArgumentError].
  ///
  /// ## Examples
  ///
  /// ```dart
  /// // Basic usage (uses default or configured local location)
  /// final dt = EasyDateTime.fromMicrosecondsSinceEpoch(1733644200000000);
  ///
  /// // With explicit UTC
  /// final utc = EasyDateTime.fromMicrosecondsSinceEpoch(
  ///   1733644200000000,
  ///   isUtc: true,
  /// );
  ///
  /// // With explicit timezone
  /// final tokyo = EasyDateTime.fromMicrosecondsSinceEpoch(
  ///   1733644200000000,
  ///   location: TimeZones.tokyo,
  /// );
  /// ```
  factory EasyDateTime.fromMicrosecondsSinceEpoch(
    int microseconds, {
    Location? location,
    bool isUtc = false,
  }) {
    _validateUtcLocation(isUtc, location);
    if (isUtc) {
      return EasyDateTime._(
        TZDateTime.fromMicrosecondsSinceEpoch(getLocation('UTC'), microseconds),
      );
    }

    return EasyDateTime._(
      TZDateTime.fromMicrosecondsSinceEpoch(
        location ?? config.effectiveDefaultLocation,
        microseconds,
      ),
    );
  }

  /// Parses an ISO 8601 string or a supported common date format.
  ///
  /// Without [location], [options] controls how offsets in `±HH:MM` or
  /// `±HHMM` form are resolved. Omitting [options] uses legacy region
  /// resolution. A trailing `Z` or `z` means UTC.
  ///
  /// When neither the input nor the call specifies a timezone, the calendar
  /// and clock fields are interpreted in [effectiveDefaultLocation]. Date-only
  /// input starts at midnight. The location's rules resolve any gap or overlap.
  ///
  /// When [options] sets [EasyParseOptions.localTimeResolution], unoffset
  /// input without an explicit [location] uses that policy. A rejected local
  /// time is thrown as [InvalidDateFormatException]; [tryParse] returns `null`.
  /// See [EasyParseOptions.localTimeResolution] for the inputs that use the
  /// policy and the available diagnostics.
  ///
  /// If you pass [location], the result represents the instant returned by
  /// [DateTime.parse] in that location. For input without a timezone, Dart
  /// uses the host's local timezone to determine the instant.
  ///
  /// ## Examples
  ///
  /// ```dart
  /// final dt = EasyDateTime.parse('2025-12-01T10:30:00+08:00');
  /// print(dt.hour); // 10
  ///
  /// final inNY = EasyDateTime.parse(
  ///   '2025-12-01T10:30:00Z',
  ///   location: TimeZones.newYork,
  /// );
  /// print(inNY.hour); // 5
  /// print(inNY.minute); // 30
  /// ```
  ///
  /// **Throws [TimeZoneNotInitializedException]** if [EasyDateTime.initializeTimeZone]
  /// has not been called at app startup.
  ///
  /// Use [EasyParseMode.isoStrict] in [options] to reject invalid calendar
  /// dates with an [InvalidDateFormatException]. The legacy and compatible
  /// modes allow supported overflow dates, such as February 30 normalizing to
  /// March 2 in a common year.
  ///
  /// See also:
  /// - [tryParse] for safe parsing of user input.
  factory EasyDateTime.parse(
    String dateTimeString, {
    Location? location,
    @Deprecated('Use options.mode instead.') bool? strict,
    EasyParseOptions? options,
  }) {
    try {
      return _parseDateTimeString(
        dateTimeString,
        location: location,
        strict: strict,
        options: options,
      );
    } on _StagedFormatException catch (e) {
      throw InvalidDateFormatException(
        source: dateTimeString,
        message: e.message,
        offset: e.offset,
        diagnostics: e.diagnostics,
      );
    } on FormatException catch (e) {
      // Defensive fallback if a future parse path throws a raw FormatException.
      throw InvalidDateFormatException(
        source: dateTimeString,
        message: e.message,
        offset: e.offset,
      );
    }
  }

  /// Tries to parse a date/time string, returning `null` if parsing fails.
  ///
  /// This method first attempts ISO 8601 parsing. If that fails, it tries
  /// common alternative formats.
  ///
  /// ## Supported Formats
  ///
  /// **ISO 8601 (primary):**
  /// - `2025-12-01T10:30:00Z`
  /// - `2025-12-01T10:30:00+09:00`
  /// - `2025-12-01 10:30:00`
  /// - `2025-12-01`
  ///
  /// **Common alternatives (fallback):**
  /// - `2025/12/01 10:30:00` (slash separator)
  /// - `2025/12/01` (slash separator, date only)
  ///
  /// ## Examples
  ///
  /// ```dart
  /// // Returns EasyDateTime for valid input
  /// final dt = EasyDateTime.tryParse('2025-12-01T10:30:00Z');
  ///
  /// // Returns null for invalid input
  /// final invalid = EasyDateTime.tryParse('not-a-date'); // null
  ///
  /// // Handles common formats
  /// final slashFormat = EasyDateTime.tryParse('2025/12/01 10:30:00');
  /// ```
  ///
  /// See [parse] for timezone and parse-policy behavior.
  static EasyDateTime? tryParse(
    String dateTimeString, {
    Location? location,
    @Deprecated('Use options.mode instead.') bool? strict,
    EasyParseOptions? options,
  }) {
    try {
      return _parseDateTimeString(
        dateTimeString,
        location: location,
        strict: strict,
        options: options,
      );
    } catch (_) {
      return null;
    }
  }

  // ============================================================
  // Properties
  // ============================================================

  /// The year component.
  @override
  int get year => _tzDateTime.year;

  /// The month component (1-12).
  @override
  int get month => _tzDateTime.month;

  /// The day of the month component (1-31).
  @override
  int get day => _tzDateTime.day;

  /// The hour component (0-23).
  @override
  int get hour => _tzDateTime.hour;

  /// The minute component (0-59).
  @override
  int get minute => _tzDateTime.minute;

  /// The second component (0-59).
  @override
  int get second => _tzDateTime.second;

  /// The millisecond component (0-999).
  @override
  int get millisecond => _tzDateTime.millisecond;

  /// The microsecond component (0-999).
  @override
  int get microsecond => _tzDateTime.microsecond;

  /// The day of the week (1 = Monday, 7 = Sunday).
  @override
  int get weekday => _tzDateTime.weekday;

  /// The timezone [Location] of this datetime.
  Location get location => _tzDateTime.location;

  /// The name of the timezone (e.g., 'Asia/Tokyo').
  ///
  /// UTC values retain the package's canonical `UTC` name even when the
  /// underlying timezone database uses `Etc/UTC` for its UTC singleton.
  String get locationName => isUtc ? 'UTC' : _tzDateTime.location.name;

  /// Whether this datetime is in UTC.
  @override
  bool get isUtc => _tzDateTime.isUtc || location.name == 'UTC';

  /// The timezone offset from UTC.
  @override
  Duration get timeZoneOffset => _tzDateTime.timeZoneOffset;

  /// The timezone name abbreviation (e.g., 'JST', 'EST').
  @override
  String get timeZoneName => _tzDateTime.timeZoneName;

  /// Milliseconds since Unix epoch (January 1, 1970 UTC).
  @override
  int get millisecondsSinceEpoch => _tzDateTime.millisecondsSinceEpoch;

  /// Microseconds since Unix epoch (January 1, 1970 UTC).
  @override
  int get microsecondsSinceEpoch => _tzDateTime.microsecondsSinceEpoch;

  /// Returns `true` if daylight saving time is in effect at this datetime.
  ///
  /// This property checks the DST flag of the timezone at this specific moment.
  /// Returns `false` for locations that do not observe DST (e.g., UTC, most
  /// of Asia, Africa).
  ///
  /// ```dart
  /// // New York, Summer (EDT = UTC-4, DST active)
  /// final summer = EasyDateTime(
  ///   2025,
  ///   7,
  ///   15,
  ///   12,
  ///   0,
  ///   0,
  ///   0,
  ///   0,
  ///   TimeZones.newYork,
  /// );
  /// print(summer.isDst);  // true
  ///
  /// // New York, Winter (EST = UTC-5, no DST)
  /// final winter = EasyDateTime(
  ///   2025,
  ///   1,
  ///   15,
  ///   12,
  ///   0,
  ///   0,
  ///   0,
  ///   0,
  ///   TimeZones.newYork,
  /// );
  /// print(winter.isDst);  // false
  ///
  /// // Shanghai (no DST)
  /// final shanghai = EasyDateTime.now(location: TimeZones.shanghai);
  /// print(shanghai.isDst);  // false
  /// ```
  bool get isDst => _tzDateTime.timeZone.isDst;

  // ============================================================
  // Timezone Conversion
  // ============================================================

  /// Returns this datetime converted to the specified [location].
  ///
  /// ```dart
  /// final tokyo = EasyDateTime.now(location: getLocation('Asia/Tokyo'));
  /// final newYork = tokyo.inLocation(getLocation('America/New_York'));
  /// ```
  EasyDateTime inLocation(Location location) {
    return EasyDateTime._(TZDateTime.from(_tzDateTime, location));
  }

  /// Returns this datetime converted to UTC.
  ///
  /// This is consistent with [DateTime.toUtc].
  @override
  EasyDateTime toUtc() {
    return EasyDateTime._(
      TZDateTime.from(_tzDateTime.toUtc(), getLocation('UTC')),
    );
  }

  /// Returns this datetime converted to the configured local location.
  ///
  /// This uses the `timezone` package's configured local location.
  @override
  EasyDateTime toLocal() {
    return EasyDateTime._(TZDateTime.from(_tzDateTime.toLocal(), local));
  }

  /// Converts to a standard [DateTime].
  DateTime toDateTime() => _tzDateTime;

  // ============================================================
  // Arithmetic Operations
  // ============================================================

  /// Returns a new [EasyDateTime] with the [duration] added.
  @override
  EasyDateTime add(Duration duration) {
    return EasyDateTime._(_tzDateTime.add(duration));
  }

  /// Returns a new [EasyDateTime] with the [duration] subtracted.
  @override
  EasyDateTime subtract(Duration duration) {
    return EasyDateTime._(_tzDateTime.subtract(duration));
  }

  /// Returns the [Duration] between this and [other].
  @override
  Duration difference(DateTime other) {
    return _tzDateTime.difference(other);
  }

  // ============================================================
  // Operators
  // ============================================================

  /// Adds [duration] to this datetime.
  ///
  /// ```dart
  /// final tomorrow = now + Duration(days: 1);
  /// ```
  EasyDateTime operator +(Duration duration) => add(duration);

  /// Subtracts [duration] from this datetime.
  ///
  /// ```dart
  /// final yesterday = now - Duration(days: 1);
  /// ```
  EasyDateTime operator -(Duration duration) => subtract(duration);

  /// Returns `true` if this is before [other].
  bool operator <(DateTime other) =>
      microsecondsSinceEpoch < other.microsecondsSinceEpoch;

  /// Returns `true` if this is after [other].
  bool operator >(DateTime other) =>
      microsecondsSinceEpoch > other.microsecondsSinceEpoch;

  /// Returns `true` if this is before or at the same moment as [other].
  bool operator <=(DateTime other) =>
      microsecondsSinceEpoch <= other.microsecondsSinceEpoch;

  /// Returns `true` if this is after or at the same moment as [other].
  bool operator >=(DateTime other) =>
      microsecondsSinceEpoch >= other.microsecondsSinceEpoch;

  // ============================================================
  // Comparison
  // ============================================================

  /// Returns `true` if this is before [other].
  @override
  bool isBefore(DateTime other) =>
      microsecondsSinceEpoch < other.microsecondsSinceEpoch;

  /// Returns `true` if this is after [other].
  @override
  bool isAfter(DateTime other) =>
      microsecondsSinceEpoch > other.microsecondsSinceEpoch;

  /// Returns `true` if this and [other] represent the same moment in time.
  ///
  /// Two [EasyDateTime]s can be at the same moment even if they are in
  /// different timezones.
  ///
  /// This is consistent with [DateTime.isAtSameMomentAs].
  @override
  bool isAtSameMomentAs(DateTime other) =>
      microsecondsSinceEpoch == other.microsecondsSinceEpoch;

  @override
  int compareTo(DateTime other) {
    return microsecondsSinceEpoch.compareTo(other.microsecondsSinceEpoch);
  }

  // ============================================================
  // Formatting
  // ============================================================

  /// Returns an ISO 8601 string representation.
  ///
  /// ```dart
  /// print(dt.toIso8601String()); // '2025-12-01T10:30:00.000+0900'
  /// ```
  @override
  String toIso8601String() => _tzDateTime.toIso8601String();

  /// Returns an RFC 9557-style zoned ISO 8601 string preserving the IANA
  /// location.
  ///
  /// For years in the four-digit standard range and whole-minute offsets, the
  /// output conforms to RFC 9557 and includes a colon-formatted offset and a
  /// bracketed region, such as `2025-12-01T10:30:00.000+09:00[Asia/Tokyo]`.
  /// UTC values use `Z[UTC]`, and synthetic fixed offsets use a numeric suffix
  /// such as `[+05:45]`.
  ///
  /// For IANA locations whose historical offset has sub-minute precision, the
  /// result uses `Z[region]` so the instant remains exact. Years outside
  /// `0000-9999` use the signed six-digit form shared with Dart's [DateTime]
  /// (`+010000`, `-012345`), an extension beyond RFC 3339/RFC 9557.
  ///
  /// **Throws [UnsupportedError]** for a synthetic fixed-offset location with
  /// a sub-minute offset.
  String toZonedIso8601String() => _formatZonedIso8601(this);

  @override
  String toString() => _tzDateTime.toString();

  // ============================================================
  // Parsing from Zoned ISO 8601
  // ============================================================

  /// Creates an [EasyDateTime] from an RFC 9557-style zoned ISO 8601 string.
  ///
  /// Supported forms include:
  /// - `2025-12-01T10:30:00+09:00[Asia/Tokyo]`
  /// - `2025-07-01T12:00:00Z[Europe/Paris]`
  /// - `2026-01-18T10:30:00+05:45[+05:45]`
  /// - Offset-only strings, which restore fixed offset or UTC locations.
  ///
  /// Parsing checks calendar fields strictly and retains explicit numeric
  /// offsets as fixed locations. It requires a `Z`/`z` or numeric offset,
  /// accepts `T`/`t`, truncates fractional seconds beyond microseconds, and
  /// allows one optional time-zone suffix (`[Region]`, `[+05:45]`, or
  /// `[!Region]`). Extra bracketed tags such as `[u-ca=iso8601]` are rejected.
  /// Years may have four to six digits with an optional sign; formatting uses
  /// the signed six-digit form outside `0000-9999`.
  ///
  /// For a named region with a known numeric offset, the offset must match the
  /// region at that instant and selects the occurrence during an overlap.
  /// `Z`, `z`, and `-00:00` mark the local offset as unknown: with a region
  /// suffix they give a UTC instant displayed in that region, and without a
  /// suffix they map to UTC. Unknown regions or offsets that do not match the
  /// suffix throw [InvalidTimeZoneException]; malformed input, invalid suffix
  /// syntax, or invalid calendar fields throw [InvalidDateFormatException].
  ///
  /// Region suffixes require the timezone database; `Z`, UTC, and numeric
  /// fixed-offset forms do not. When the database is required but not
  /// initialized, [TimeZoneNotInitializedException] is thrown.
  factory EasyDateTime.fromZonedIso8601String(String dateTimeString) {
    return _parseZonedIso8601(dateTimeString);
  }

  // ============================================================
  // Parsing from ISO 8601
  // ============================================================

  /// Creates an [EasyDateTime] from an ISO 8601 formatted string.
  ///
  /// This is equivalent to [parse] but with a more explicit name.
  ///
  /// Pass [options] to retain an exact numeric offset as a fixed offset
  /// location when deserializing ISO 8601 data.
  ///
  /// ```dart
  /// final dt = EasyDateTime.fromIso8601String('2025-12-01T10:30:00+0900');
  /// ```
  factory EasyDateTime.fromIso8601String(
    String dateTimeString, {
    Location? location,
    @Deprecated('Use options.mode instead.') bool? strict,
    EasyParseOptions? options,
  }) {
    return EasyDateTime.parse(
      dateTimeString,
      location: location,
      // Preserve the deprecated argument as part of the legacy factory API.
      // ignore: deprecated_member_use_from_same_package
      strict: strict,
      options: options,
    );
  }

  // ============================================================
  // Equality
  // ============================================================

  /// Returns `true` if [other] represents the same moment and timezone type.
  ///
  /// Compares [microsecondsSinceEpoch] and [isUtc], consistent with [DateTime.==].
  ///
  /// ```dart
  /// final utc = EasyDateTime.utc(2025, 1, 1, 0, 0);
  /// final local = EasyDateTime.parse('2025-01-01T08:00:00+08:00');
  ///
  /// utc == local;                  // false (different isUtc)
  /// utc.isAtSameMomentAs(local);   // true (same instant)
  /// ```
  ///
  /// **Cross-type note**: `==` works with DateTime, but hashCode differs.
  /// Do not mix types in Set/Map. Use [isAtSameMomentAs] for instant comparison.
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    if (other is EasyDateTime) {
      return microsecondsSinceEpoch == other.microsecondsSinceEpoch &&
          isUtc == other.isUtc;
    }

    return other is DateTime &&
        microsecondsSinceEpoch == other.microsecondsSinceEpoch &&
        isUtc == other.isUtc;
  }

  /// The hash code for this [EasyDateTime].
  ///
  /// Consistent with [operator ==] for [EasyDateTime] comparisons.
  ///
  /// **Note**: When comparing with [DateTime], [hashCode] may differ even if
  /// `==` returns true. Avoid mixing types in [Set] or [Map].
  @override
  int get hashCode => Object.hash(microsecondsSinceEpoch, isUtc);

  // ============================================================
  // Utility Methods
  // ============================================================

  /// Creates a copy of this [EasyDateTime] with the specified fields replaced.
  ///
  /// **Note:** This method follows Dart's [DateTime] overflow behavior.
  /// If the resulting date is invalid (e.g., February 31), it will overflow
  /// to the next valid date.
  ///
  /// ```dart
  /// final jan31 = EasyDateTime.utc(2025, 1, 31);
  /// final feb = jan31.copyWith(month: 2);
  /// print(feb);  // 2025-03-03 (Feb 31 overflows to Mar 3)
  /// ```
  ///
  /// For month/year changes that should clamp to valid dates, use
  /// [copyWithClamped] instead.
  ///
  /// Pass [localTimeResolution] to resolve a resulting gap or overlap
  /// explicitly; `reject` throws [InvalidLocalTimeException]. Passing `null`
  /// keeps the legacy implicit resolution. When the receiver is statically typed as [DateTime], Dart
  /// selects its `copyWith()` extension and returns a core [DateTime]. Keep
  /// the receiver typed as [EasyDateTime] when its [location] must remain
  /// available.
  EasyDateTime copyWith({
    Location? location,
    int? year,
    int? month,
    int? day,
    int? hour,
    int? minute,
    int? second,
    int? millisecond,
    int? microsecond,
    LocalTimeResolution? localTimeResolution,
  }) {
    return EasyDateTime.fromLocalFields(
      year: year ?? this.year,
      month: month ?? this.month,
      day: day ?? this.day,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      second: second ?? this.second,
      millisecond: millisecond ?? this.millisecond,
      microsecond: microsecond ?? this.microsecond,
      location: location ?? this.location,
      localTimeResolution: localTimeResolution,
    );
  }

  /// Creates a copy with the day clamped to the valid range for the target month.
  ///
  /// Unlike [copyWith], this method ensures the resulting date is always valid
  /// by clamping the day to the last day of the target month if necessary.
  ///
  /// ```dart
  /// final jan31 = EasyDateTime.utc(2025, 1, 31);
  ///
  /// // copyWith overflows
  /// print(jan31.copyWith(month: 2));        // 2025-03-03
  ///
  /// // copyWithClamped clamps to month end
  /// print(jan31.copyWithClamped(month: 2)); // 2025-02-28
  /// print(jan31.copyWithClamped(month: 4)); // 2025-04-30
  /// ```
  ///
  /// This is useful for month/year arithmetic where you want to stay within
  /// the target month:
  ///
  /// ```dart
  /// final date = EasyDateTime.utc(2025, 1, 31);
  /// final nextMonth = date.copyWithClamped(month: date.month + 1);
  /// print(nextMonth);  // 2025-02-28 (not March!)
  /// ```
  ///
  /// Pass [localTimeResolution] to resolve a resulting gap or overlap
  /// explicitly; `reject` throws [InvalidLocalTimeException]. Passing `null`
  /// keeps the legacy implicit resolution.
  EasyDateTime copyWithClamped({
    Location? location,
    int? year,
    int? month,
    int? day,
    int? hour,
    int? minute,
    int? second,
    int? millisecond,
    int? microsecond,
    LocalTimeResolution? localTimeResolution,
  }) {
    final targetYear = year ?? this.year;
    final targetMonth = month ?? this.month;
    final targetDay = day ?? this.day;

    // Calculate the last day of the target month
    final lastDayOfMonth = _gregorianMonthLength(targetYear, targetMonth);

    // Clamp the day to valid range
    final clampedDay = targetDay > lastDayOfMonth ? lastDayOfMonth : targetDay;

    return EasyDateTime.fromLocalFields(
      year: targetYear,
      month: targetMonth,
      day: clampedDay,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      second: second ?? this.second,
      millisecond: millisecond ?? this.millisecond,
      microsecond: microsecond ?? this.microsecond,
      location: location ?? this.location,
      localTimeResolution: localTimeResolution,
    );
  }

  /// Returns a new [EasyDateTime] set to the start of the specified [unit].
  ///
  /// Pass [localTimeResolution] to resolve a resulting gap or overlap
  /// explicitly; `reject` throws [InvalidLocalTimeException]. Passing `null`
  /// keeps the legacy implicit resolution.
  ///
  /// ```dart
  /// final dt = EasyDateTime(2025, 6, 15, 14, 30, 45);
  ///
  /// dt.startOf(DateTimeUnit.day);   // 2025-06-15 00:00:00
  /// dt.startOf(DateTimeUnit.month); // 2025-06-01 00:00:00
  /// dt.startOf(DateTimeUnit.year);  // 2025-01-01 00:00:00
  /// ```
  EasyDateTime startOf(
    DateTimeUnit unit, {
    LocalTimeResolution? localTimeResolution,
  }) {
    return switch (unit) {
      DateTimeUnit.year => copyWith(
        month: 1,
        day: 1,
        hour: 0,
        minute: 0,
        second: 0,
        millisecond: 0,
        microsecond: 0,
        localTimeResolution: localTimeResolution,
      ),
      DateTimeUnit.month => copyWith(
        day: 1,
        hour: 0,
        minute: 0,
        second: 0,
        millisecond: 0,
        microsecond: 0,
        localTimeResolution: localTimeResolution,
      ),
      DateTimeUnit.week => _startOfWeek(localTimeResolution),
      DateTimeUnit.day => copyWith(
        hour: 0,
        minute: 0,
        second: 0,
        millisecond: 0,
        microsecond: 0,
        localTimeResolution: localTimeResolution,
      ),
      DateTimeUnit.hour => copyWith(
        minute: 0,
        second: 0,
        millisecond: 0,
        microsecond: 0,
        localTimeResolution: localTimeResolution,
      ),
      DateTimeUnit.minute => copyWith(
        second: 0,
        millisecond: 0,
        microsecond: 0,
        localTimeResolution: localTimeResolution,
      ),
      DateTimeUnit.second => copyWith(
        millisecond: 0,
        microsecond: 0,
        localTimeResolution: localTimeResolution,
      ),
    };
  }

  /// Returns a new [EasyDateTime] set to the end of the specified [unit].
  ///
  /// Pass [localTimeResolution] to resolve a resulting gap or overlap
  /// explicitly; `reject` throws [InvalidLocalTimeException]. Passing `null`
  /// keeps the legacy implicit resolution.
  ///
  /// ```dart
  /// final dt = EasyDateTime(2025, 6, 15, 14, 30, 45);
  ///
  /// dt.endOf(DateTimeUnit.day);   // 2025-06-15 23:59:59.999999
  /// dt.endOf(DateTimeUnit.month); // 2025-06-30 23:59:59.999999
  /// dt.endOf(DateTimeUnit.year);  // 2025-12-31 23:59:59.999999
  /// ```
  EasyDateTime endOf(
    DateTimeUnit unit, {
    LocalTimeResolution? localTimeResolution,
  }) {
    return switch (unit) {
      DateTimeUnit.year => copyWith(
        month: 12,
        day: 31,
        hour: 23,
        minute: 59,
        second: 59,
        millisecond: 999,
        microsecond: 999,
        localTimeResolution: localTimeResolution,
      ),
      DateTimeUnit.month => copyWith(
        month: month + 1,
        day: 0,
        hour: 23,
        minute: 59,
        second: 59,
        millisecond: 999,
        microsecond: 999,
        localTimeResolution: localTimeResolution,
      ),
      DateTimeUnit.week => _endOfWeek(localTimeResolution),
      DateTimeUnit.day => copyWith(
        hour: 23,
        minute: 59,
        second: 59,
        millisecond: 999,
        microsecond: 999,
        localTimeResolution: localTimeResolution,
      ),
      DateTimeUnit.hour => copyWith(
        minute: 59,
        second: 59,
        millisecond: 999,
        microsecond: 999,
        localTimeResolution: localTimeResolution,
      ),
      DateTimeUnit.minute => copyWith(
        second: 59,
        millisecond: 999,
        microsecond: 999,
        localTimeResolution: localTimeResolution,
      ),
      DateTimeUnit.second => copyWith(
        millisecond: 999,
        microsecond: 999,
        localTimeResolution: localTimeResolution,
      ),
    };
  }

  /// Returns the Monday of the current week at 00:00:00.000000.
  EasyDateTime _startOfWeek(LocalTimeResolution? localTimeResolution) {
    final daysToSubtract = weekday - DateTime.monday;

    return copyWith(
      day: day - daysToSubtract,
      hour: 0,
      minute: 0,
      second: 0,
      millisecond: 0,
      microsecond: 0,
      localTimeResolution: localTimeResolution,
    );
  }

  /// Returns the Sunday of the current week at 23:59:59.999999.
  EasyDateTime _endOfWeek(LocalTimeResolution? localTimeResolution) {
    final daysToAdd = DateTime.sunday - weekday;

    return copyWith(
      day: day + daysToAdd,
      hour: 23,
      minute: 59,
      second: 59,
      millisecond: 999,
      microsecond: 999,
      localTimeResolution: localTimeResolution,
    );
  }

  // ============================================================
  // DateTime-Aligned Constants
  // ============================================================

  /// Weekday constants matching [DateTime].
  ///
  /// These values follow ISO 8601 standard:
  /// - [monday] = 1
  /// - [sunday] = 7
  static const int monday = DateTime.monday;

  /// See [monday] for weekday constant documentation.
  static const int tuesday = DateTime.tuesday;

  /// See [monday] for weekday constant documentation.
  static const int wednesday = DateTime.wednesday;

  /// See [monday] for weekday constant documentation.
  static const int thursday = DateTime.thursday;

  /// See [monday] for weekday constant documentation.
  static const int friday = DateTime.friday;

  /// See [monday] for weekday constant documentation.
  static const int saturday = DateTime.saturday;

  /// See [monday] for weekday constant documentation.
  static const int sunday = DateTime.sunday;

  /// Number of days per week.
  static const int daysPerWeek = DateTime.daysPerWeek;

  /// Month constants matching [DateTime].
  ///
  /// Values range from 1 ([january]) to 12 ([december]).
  static const int january = DateTime.january;

  /// See [january] for month constant documentation.
  static const int february = DateTime.february;

  /// See [january] for month constant documentation.
  static const int march = DateTime.march;

  /// See [january] for month constant documentation.
  static const int april = DateTime.april;

  /// See [january] for month constant documentation.
  static const int may = DateTime.may;

  /// See [january] for month constant documentation.
  static const int june = DateTime.june;

  /// See [january] for month constant documentation.
  static const int july = DateTime.july;

  /// See [january] for month constant documentation.
  static const int august = DateTime.august;

  /// See [january] for month constant documentation.
  static const int september = DateTime.september;

  /// See [january] for month constant documentation.
  static const int october = DateTime.october;

  /// See [january] for month constant documentation.
  static const int november = DateTime.november;

  /// See [january] for month constant documentation.
  static const int december = DateTime.december;

  /// Number of months per year.
  static const int monthsPerYear = DateTime.monthsPerYear;

  // These static methods provide convenient class-level access to the global timezone
  // configuration functions. Using `EasyDateTime.setDefaultLocation()` instead of the
  // global `setDefaultLocation()` makes it clearer which package the functionality
  // belongs to, improving code readability and maintainability.

  /// Sets the global default timezone for all [EasyDateTime] operations.
  ///
  /// This is **optional**. If not set, [EasyDateTime] uses the configured
  /// local location.
  ///
  /// ```dart
  /// EasyDateTime.setDefaultLocation(TimeZones.shanghai);
  /// final now = EasyDateTime.now(); // Shanghai time
  /// ```
  static void setDefaultLocation(Location? location) =>
      config.internalSetDefaultLocation(location);

  /// Gets the current global default timezone.
  ///
  /// Returns `null` if no default has been set.
  static Location? getDefaultLocation() => config.internalGetDefaultLocation();

  /// Clears the global default timezone.
  ///
  /// After calling this, [EasyDateTime] will use the configured local location.
  static void clearDefaultLocation() => config.internalClearDefaultLocation();

  /// Gets the effective default location for EasyDateTime operations.
  ///
  /// Priority:
  /// 1. User-set global default (via [setDefaultLocation])
  /// 2. Configured local location
  ///
  /// **Throws [TimeZoneNotInitializedException]** if [initializeTimeZone]
  /// has not been called.
  static Location get effectiveDefaultLocation =>
      config.effectiveDefaultLocation;

  /// Initializes the IANA timezone database.
  ///
  /// **Must be called before using [EasyDateTime].**
  ///
  /// Call once at app startup:
  /// ```dart
  /// void main() {
  ///   EasyDateTime.initializeTimeZone();
  ///   runApp(MyApp());
  /// }
  /// ```
  static void initializeTimeZone() => init.internalInitializeTimeZone();

  /// Checks if the IANA timezone database has been initialized.
  ///
  /// Returns `true` if [EasyDateTime.initializeTimeZone] has been called successfully.
  ///
  ///
  static bool get isTimeZoneInitialized => init.internalIsTimeZoneInitialized;
}
