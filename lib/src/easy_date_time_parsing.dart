part of 'easy_date_time.dart';

// ============================================================
// Parsing Helper Methods
// ============================================================

/// Pattern for timezone offset: +HH:MM, -HH:MM, +HHMM, -HHMM at end of string.
final _timezoneOffsetPattern = RegExp(r'([+-])(\d{2}):?(\d{2})$');
final _hourOnlyOffsetSuffixPattern = RegExp(r'[+-]\d{1,2}$');
final _dateTimeSeparator = RegExp(r'[ T]');
final _timeZoneMarker = RegExp(r'[zZ+-]');

ParseDiagnostics _parseDiagnosticsForStage({
  required EasyParseMode mode,
  required OffsetResolution offsetResolution,
  required ParseFailureStage stage,
  LocalTimeResolution? localTimeResolution,
  LocalTimeIssue? localTimeIssue,
}) {
  return ParseDiagnostics(
    mode: mode,
    offsetResolution: offsetResolution,
    stage: stage,
    localTimeResolution: localTimeResolution,
    localTimeIssue: localTimeIssue,
  );
}

_StagedFormatException _stagedFormatException(
  FormatException error, {
  required String source,
  required EasyParseMode mode,
  required OffsetResolution offsetResolution,
  required ParseFailureStage stage,
  LocalTimeResolution? localTimeResolution,
  LocalTimeIssue? localTimeIssue,
}) {
  return _StagedFormatException(
    message: error.message,
    source: source,
    offset: error.offset,
    diagnostics: _parseDiagnosticsForStage(
      mode: mode,
      offsetResolution: offsetResolution,
      stage: stage,
      localTimeResolution: localTimeResolution,
      localTimeIssue: localTimeIssue,
    ),
  );
}

final class _StagedFormatException implements FormatException {
  const _StagedFormatException({
    required this.message,
    required this.source,
    this.offset,
    required this.diagnostics,
  });

  @override
  final String message;

  @override
  final String source;

  @override
  final int? offset;

  final ParseDiagnostics diagnostics;
}

/// Extracts timezone offset from an ISO 8601 string.
/// Returns the offset as Duration, or null if no offset found.
Duration? _extractTimezoneOffset(String input) {
  if (input.length > 100) return null;
  final match = _timezoneOffsetPattern.firstMatch(input);
  if (match == null) return null;

  final sign = match.group(1) == '+' ? 1 : -1;
  final hours = int.parse(match.group(2)!);
  final minutes = int.parse(match.group(3)!);

  return Duration(hours: sign * hours, minutes: sign * minutes);
}

/// Whether [input] ends in an offset-like suffix after its time component.
///
/// Covers hour-only offsets such as `+08`, which legacy parsing accepts but
/// [_extractTimezoneOffset] does not classify.
bool _hasHourOnlyOffsetSuffix(String input) {
  final timeStart = input.indexOf(_dateTimeSeparator);
  if (timeStart < 0) return false;
  return _hourOnlyOffsetSuffixPattern.hasMatch(input.substring(timeStart + 1));
}

/// Formats a Duration offset as a timezone offset string (e.g., +05:17).
String _formatOffset(Duration offset) {
  final totalMinutes = offset.inMinutes;
  final sign = totalMinutes >= 0 ? '+' : '-';
  final absMinutes = totalMinutes.abs();
  final hours = absMinutes ~/ 60;
  final minutes = absMinutes % 60;

  return '$sign${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}';
}

bool _usesDefaultCompatibleOptions(EasyParseOptions? options) {
  return options?.mode == EasyParseMode.compatible &&
      options?.offsetResolution == OffsetResolution.fixed;
}

EasyParseMode _resolveParseMode(bool? strict, EasyParseOptions? options) {
  if (strict != null) {
    return strict ? EasyParseMode.isoStrict : EasyParseMode.compatible;
  }

  if (options == null) {
    return EasyParseMode.legacy;
  }

  return options.mode;
}

OffsetResolution _resolveOffsetResolution(
  EasyParseMode mode, {
  EasyParseOptions? options,
  bool? strict,
}) {
  if (mode == EasyParseMode.legacy) {
    return OffsetResolution.region;
  }

  final effectiveOptions = options ?? const EasyParseOptions();
  if (strict != null && _usesDefaultCompatibleOptions(effectiveOptions)) {
    return OffsetResolution.region;
  }

  return effectiveOptions.offsetResolution;
}

Location? _resolveLocationForOffset(
  Duration offset, {
  required int utcMs,
  required OffsetResolution resolution,
}) {
  switch (resolution) {
    case OffsetResolution.fixed:
      return fixedOffsetLocation(offset);
    case OffsetResolution.region:
      return _findLocationForOffset(offset, utcMs: utcMs);
  }
}

EasyDateTime _parseDateTimeString(
  String dateTimeString, {
  Location? location,
  bool? strict,
  EasyParseOptions? options,
}) {
  final trimmed = dateTimeString.trim();
  final effectiveMode = _resolveParseMode(strict, options);
  final effectiveResolution = _resolveOffsetResolution(
    effectiveMode,
    options: options,
    strict: strict,
  );
  final effectiveLocalTimeResolution = options?.localTimeResolution;

  if (trimmed.isEmpty) {
    throw _StagedFormatException(
      message: 'Invalid date format',
      source: dateTimeString,
      diagnostics: _parseDiagnosticsForStage(
        mode: effectiveMode,
        offsetResolution: effectiveResolution,
        stage: ParseFailureStage.validation,
      ),
    );
  }

  if (effectiveMode == EasyParseMode.isoStrict) {
    try {
      _validateStrict(trimmed);
    } on FormatException catch (error) {
      throw _stagedFormatException(
        error,
        source: dateTimeString,
        mode: effectiveMode,
        offsetResolution: effectiveResolution,
        stage: ParseFailureStage.validation,
      );
    }
  }

  try {
    final offsetInfo = location == null
        ? _extractTimezoneOffset(trimmed)
        : null;
    var parseInput = trimmed;
    if (location == null && offsetInfo == null) {
      // Parse as UTC so the host timezone can't shift the input fields.
      final timeStart = trimmed.indexOf(_dateTimeSeparator);
      if (timeStart < 0) {
        parseInput = '${trimmed}T00:00:00Z';
      } else if (trimmed.indexOf(_timeZoneMarker, timeStart + 1) < 0) {
        parseInput = '${trimmed}Z';
      }
    }
    final dt = DateTime.parse(parseInput);

    if (location != null) {
      return EasyDateTime.fromDateTime(dt.toUtc(), location: location);
    }

    if (offsetInfo != null) {
      final resolution = effectiveResolution;
      final matchingLocation = _resolveLocationForOffset(
        offsetInfo,
        utcMs: dt.millisecondsSinceEpoch,
        resolution: resolution,
      );

      if (matchingLocation != null) {
        return EasyDateTime._(TZDateTime.from(dt.toUtc(), matchingLocation));
      }

      final offsetStr = _formatOffset(offsetInfo);
      throw InvalidTimeZoneException(
        timeZoneId: offsetStr,
        message:
            'No IANA timezone found for offset $offsetStr. '
            'Valid timezone offsets are defined in the IANA database.',
        diagnostics: _parseDiagnosticsForStage(
          mode: effectiveMode,
          offsetResolution: resolution,
          stage: ParseFailureStage.offsetResolution,
        ),
      );
    }

    if (trimmed.toUpperCase().endsWith('Z')) {
      return EasyDateTime._(
        TZDateTime.utc(
          dt.year,
          dt.month,
          dt.day,
          dt.hour,
          dt.minute,
          dt.second,
          dt.millisecond,
          dt.microsecond,
        ),
      );
    }

    final localTimeResolution = _hasHourOnlyOffsetSuffix(trimmed)
        ? null
        : effectiveLocalTimeResolution;
    return EasyDateTime.fromLocalFields(
      year: dt.year,
      month: dt.month,
      day: dt.day,
      hour: dt.hour,
      minute: dt.minute,
      second: dt.second,
      millisecond: dt.millisecond,
      microsecond: dt.microsecond,
      location: config.effectiveDefaultLocation,
      localTimeResolution: localTimeResolution,
    );
  } on InvalidLocalTimeException catch (error) {
    throw _StagedFormatException(
      message: error.message,
      source: dateTimeString,
      diagnostics: _parseDiagnosticsForStage(
        mode: effectiveMode,
        offsetResolution: effectiveResolution,
        stage: ParseFailureStage.validation,
        localTimeResolution: effectiveLocalTimeResolution,
        localTimeIssue: error.issue,
      ),
    );
  } on FormatException catch (error) {
    final normalized = _tryNormalizeFormat(trimmed);
    if (normalized != null && normalized != trimmed) {
      try {
        return _parseDateTimeString(
          normalized,
          location: location,
          strict: strict,
          options: options,
        );
      } on _StagedFormatException catch (normalizedError) {
        final innerDiagnostics = normalizedError.diagnostics;
        if (innerDiagnostics.stage == ParseFailureStage.validation &&
            innerDiagnostics.localTimeResolution != null) {
          throw _StagedFormatException(
            message: normalizedError.message,
            source: dateTimeString,
            offset: normalizedError.offset,
            diagnostics: _parseDiagnosticsForStage(
              mode: effectiveMode,
              offsetResolution: effectiveResolution,
              stage: ParseFailureStage.validation,
              localTimeResolution: innerDiagnostics.localTimeResolution,
              localTimeIssue: innerDiagnostics.localTimeIssue,
            ),
          );
        }
        throw _stagedFormatException(
          normalizedError,
          source: dateTimeString,
          mode: effectiveMode,
          offsetResolution: effectiveResolution,
          stage: ParseFailureStage.normalization,
        );
      } on FormatException catch (normalizedError) {
        throw _stagedFormatException(
          normalizedError,
          source: dateTimeString,
          mode: effectiveMode,
          offsetResolution: effectiveResolution,
          stage: ParseFailureStage.normalization,
        );
      }
    }

    throw _stagedFormatException(
      error,
      source: dateTimeString,
      mode: effectiveMode,
      offsetResolution: effectiveResolution,
      stage: ParseFailureStage.parsing,
    );
  }
}

/// Common timezone mappings for efficiency (most used offsets).
///
/// When multiple regions share an offset, a representative one is selected.
/// The fallback search will find others if this one doesn't match.
///
/// **Note:** This map optimizes lookup for common offsets to avoid O(n) iteration.
const _commonOffsetMappings = <int, String>{
  // UTC
  0: 'UTC',
  // Europe (Standard + DST)
  60: 'Europe/Paris', // CET (Central European winter)
  120: 'Europe/Paris', // CEST (Central European summer)
  180: 'Europe/Moscow', // MSK
  // Middle East / South Asia
  240: 'Asia/Dubai', // GST (+4)
  270: 'Asia/Kabul', // +4:30
  300: 'Asia/Karachi', // PKT (+5)
  330: 'Asia/Kolkata', // IST (+5:30)
  345: 'Asia/Kathmandu', // +5:45
  360: 'Asia/Dhaka', // BST (+6)
  390: 'Asia/Yangon', // +6:30
  420: 'Asia/Bangkok', // ICT (+7)
  // East Asia
  480: 'Asia/Shanghai', // CST (+8)
  540: 'Asia/Tokyo', // JST (+9)
  570: 'Australia/Adelaide', // ACST (+9:30)
  // Oceania (Standard + DST)
  600: 'Australia/Sydney', // AEST (+10)
  630: 'Australia/Lord_Howe', // +10:30
  660: 'Pacific/Noumea', // +11
  720: 'Pacific/Auckland', // NZST (+12)
  780: 'Pacific/Apia', // +13
  // Americas (Standard + DST)
  -180: 'America/Sao_Paulo', // BRT (-3)
  -240: 'America/New_York', // EDT (summer, -4)
  -300: 'America/New_York', // EST (winter, -5)
  -360: 'America/Chicago', // CST (winter, -6)
  -420: 'America/Denver', // MST (winter, -7)
  -480: 'America/Los_Angeles', // PST (winter, -8)
  -540: 'America/Anchorage', // AKST (-9)
  -600: 'Pacific/Honolulu', // HST (-10)
};

/// Cache for offset to location lookups to improve performance of parsing.
/// Maps offset in minutes -> Location.
final _offsetLocationCache = <int, Location?>{};

/// Finds an IANA timezone matching the given UTC offset at a specific moment.
///
/// [utcMs] is the UTC timestamp (milliseconds since epoch) for verification.
/// Returns `null` if no match found or timezone DB is not initialized.
Location? _findLocationForOffset(Duration offset, {required int utcMs}) {
  if (!init.internalIsTimeZoneInitialized) return null;

  final offsetMinutes = offset.inMinutes;

  // Helper to verify a location uses this offset at the target time
  bool matchesOffset(Location loc) => loc.timeZone(utcMs).offset == offset;

  // 1. Check cache (must re-verify due to DST variations)
  if (_offsetLocationCache.containsKey(offsetMinutes)) {
    final cached = _offsetLocationCache[offsetMinutes]!;
    if (matchesOffset(cached)) return cached;
  }

  // 2. Try common offset mappings
  final mappedName = _commonOffsetMappings[offsetMinutes];
  if (mappedName != null) {
    try {
      final loc = getLocation(mappedName);
      if (matchesOffset(loc)) {
        _offsetLocationCache[offsetMinutes] = loc;

        return loc;
      }
    } catch (_) {
      // Location not found, continue to fallback
    }
  }

  // 3. Fallback: search all locations (O(n), expensive)
  try {
    for (final name in timeZoneDatabase.locations.keys) {
      final loc = getLocation(name);
      if (matchesOffset(loc)) {
        _offsetLocationCache[offsetMinutes] = loc;

        return loc;
      }
    }
  } catch (_) {
    // Database not available
  }

  return null;
}

/// Regex pattern for YYYY-MM-DD format (and dot/slash variants).
///
/// **Enforced Consistency**: Uses backreference `\2` to ensure the same separator
/// is used for both positions. Rejects mixed separators like `2025/01-01`.
///
/// Groups:
/// 1: Year
/// 2: Separator
/// 3: Month
/// 4: Day
/// 5: Time (optional)
final _slashYMDPattern = RegExp(r'^(\d{4})([./-])(\d{1,2})\2(\d{1,2})(.*)$');

/// Attempts to normalize common date formats to ISO 8601.
///
/// Returns null if normalization is not possible or input is too complex.
String? _tryNormalizeFormat(String input) {
  // Limit input length to prevent ReDoS attacks and processing of
  // unreasonably large strings
  if (input.length > 50) {
    return null;
  }

  // Pattern: YYYY/MM/DD or YYYY/MM/DD HH:MM:SS
  // Requires consistent separators.
  final slashMatch = _slashYMDPattern.firstMatch(input);
  if (slashMatch != null) {
    final year = slashMatch.group(1)!;
    // group(2) is separator
    final month = slashMatch.group(3)!.padLeft(2, '0');
    final day = slashMatch.group(4)!.padLeft(2, '0');
    final time = slashMatch.group(5)?.trim() ?? '';

    // Validate logical ranges to fail early on obvious nonsense
    if (int.parse(month) > 12 || int.parse(day) > 31) {
      return null;
    }

    if (time.isEmpty) {
      return '$year-$month-$day';
    }

    // Handle time part: " 10:30:00" -> "T10:30:00"
    // If it already has T, leave it. If it has space, replace with T.
    final timeNormalized = time.startsWith('T') ? time : 'T${time.trim()}';

    return '$year-$month-$day$timeNormalized';
  }

  return null;
}

// ============================================================
// Strict Validation
// ============================================================

/// Validates date components strictly to prevent overflow (e.g., Feb 30).
///
/// Throws [FormatException] if date is invalid.
void _validateStrict(String input) {
  // Enforces consistent separators.
  final match = _slashYMDPattern.firstMatch(input);

  if (match == null) {
    throw FormatException(
      'Strict mode requires standard YYYY-MM-DD format (ISO 8601 or common variants) with consistent separators.',
      input,
    );
  }

  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(3)!);
  final day = int.parse(match.group(4)!);

  if (month < 1 || month > 12) {
    throw FormatException('Invalid month: $month', input);
  }

  final maxDays = _gregorianMonthLength(year, month);
  if (day < 1 || day > maxDays) {
    throw FormatException('Invalid day for month: $day (Max: $maxDays)', input);
  }
}
