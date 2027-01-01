part of 'easy_date_time.dart';

final _zonedIsoTimestampPattern = RegExp(
  r'^([+-]?\d{4,6})-(\d{2})-(\d{2})[Tt](\d{2}):(\d{2}):(\d{2})'
  r'(?:\.(\d+))?(Z|z|([+-])(\d{2}):(\d{2}))$',
);
final _numericOffsetTextPattern = RegExp(r'^[+-](\d{2}):(\d{2})$');
final _ianaTimeZoneNamePattern = RegExp(r'^[A-Za-z][A-Za-z0-9_+./-]*$');
final _fixedOffsetNamePattern = RegExp(r'^UTC[+-]\d{2}:\d{2}$');

String _formatZonedIso8601(EasyDateTime value) {
  if (value.isUtc) {
    return '${_formatZonedLocalFields(value)}Z[UTC]';
  }

  final location = value.location;
  final offset = value.timeZoneOffset;
  final isFixedOffset = _isFixedOffsetLocation(location);
  final isWholeMinute =
      offset.inMicroseconds.remainder(Duration.microsecondsPerMinute) == 0;

  if (!isWholeMinute) {
    if (isFixedOffset) {
      throw UnsupportedError(
        'Fixed-offset locations with sub-minute offsets cannot be represented '
        'in RFC 9557 zoned ISO strings.',
      );
    }
    final utcInstant = DateTime.fromMicrosecondsSinceEpoch(
      value.microsecondsSinceEpoch,
      isUtc: true,
    );
    return '${_formatZonedLocalFields(utcInstant)}Z[${location.name}]';
  }

  final offsetText = _formatOffset(offset);
  final suffix = isFixedOffset ? offsetText : location.name;

  return '${_formatZonedLocalFields(value)}$offsetText[$suffix]';
}

String _formatZonedLocalFields(DateTime value) {
  final yearText = _formatIsoYear(value.year);
  final microsecond = value.microsecond == 0
      ? ''
      : value.microsecond.toString().padLeft(3, '0');

  return '$yearText-${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}T'
      '${value.hour.toString().padLeft(2, '0')}:'
      '${value.minute.toString().padLeft(2, '0')}:'
      '${value.second.toString().padLeft(2, '0')}.'
      '${value.millisecond.toString().padLeft(3, '0')}$microsecond';
}

String _formatIsoYear(int year) {
  if (year >= -9999 && year <= 9999) {
    final sign = year < 0 ? '-' : '';
    return '$sign${year.abs().toString().padLeft(4, '0')}';
  }
  final sign = year < 0 ? '-' : '+';
  return '$sign${year.abs().toString().padLeft(6, '0')}';
}

bool _isFixedOffsetLocation(Location location) {
  if (_fixedOffsetNamePattern.hasMatch(location.name)) return true;
  if (location.transitionAt.isNotEmpty || location.zones.length != 1) {
    return false;
  }
  if (!init.internalIsTimeZoneInitialized) return true;
  return TimeZones.tryGet(location.name) != location;
}

EasyDateTime _parseZonedIso8601(String input) {
  Never formatError(String message) {
    throw InvalidDateFormatException(
      source: input,
      message: message,
      diagnostics: _parseDiagnosticsForStage(
        mode: EasyParseMode.isoStrict,
        offsetResolution: OffsetResolution.fixed,
        stage: ParseFailureStage.validation,
      ),
    );
  }

  Never zoneError(String zoneId, String message) {
    throw InvalidTimeZoneException(
      timeZoneId: zoneId,
      message: message,
      diagnostics: _parseDiagnosticsForStage(
        mode: EasyParseMode.isoStrict,
        offsetResolution: OffsetResolution.fixed,
        stage: ParseFailureStage.offsetResolution,
      ),
    );
  }

  var timestampPart = input;
  String? suffixContent;

  final bracketIndex = input.indexOf('[');
  if (bracketIndex != -1) {
    if (input.indexOf('[', bracketIndex + 1) != -1 ||
        !input.endsWith(']') ||
        input.indexOf(']') != input.length - 1) {
      formatError('Malformed or multiple time zone suffixes');
    }

    suffixContent = input.substring(bracketIndex + 1, input.length - 1);
    if (suffixContent.startsWith('!')) {
      suffixContent = suffixContent.substring(1);
    }
    if (suffixContent.isEmpty ||
        suffixContent.contains('=') ||
        suffixContent.contains('[') ||
        suffixContent.contains(']')) {
      formatError('Unsupported time zone suffix');
    }
    final isNumericSuffix =
        suffixContent.startsWith('+') || suffixContent.startsWith('-');
    if (isNumericSuffix) {
      if (!_numericOffsetTextPattern.hasMatch(suffixContent)) {
        formatError('Invalid numeric offset time zone suffix');
      }
    } else if (!_ianaTimeZoneNamePattern.hasMatch(suffixContent)) {
      formatError('Invalid time zone suffix');
    }
    timestampPart = input.substring(0, bracketIndex);
  }

  final match = _zonedIsoTimestampPattern.firstMatch(timestampPart);
  if (match == null) {
    formatError('Invalid zoned ISO 8601 timestamp');
  }

  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final hour = int.parse(match.group(4)!);
  final minute = int.parse(match.group(5)!);
  final second = int.parse(match.group(6)!);
  final fraction = match.group(7);

  if (month < 1 ||
      month > 12 ||
      day < 1 ||
      day > _gregorianMonthLength(year, month) ||
      hour < 0 ||
      hour > 23 ||
      minute < 0 ||
      minute > 59 ||
      second < 0 ||
      second > 59) {
    formatError('Invalid calendar or clock field');
  }

  var millisecond = 0;
  var microsecond = 0;
  if (fraction != null) {
    final truncated = fraction.length > 6 ? fraction.substring(0, 6) : fraction;
    final padded = truncated.padRight(6, '0');
    millisecond = int.parse(padded.substring(0, 3));
    microsecond = int.parse(padded.substring(3, 6));
  }

  final DateTime wallUtc;
  try {
    wallUtc = DateTime.utc(
      year,
      month,
      day,
      hour,
      minute,
      second,
      millisecond,
      microsecond,
    );
  } on ArgumentError {
    formatError('Date is outside the supported range');
  }

  final offsetText = match.group(8)!;
  final isZulu = offsetText == 'Z' || offsetText == 'z';
  final isUnknownOffset = isZulu || offsetText == '-00:00';
  final Duration offset;
  if (isUnknownOffset) {
    offset = Duration.zero;
  } else {
    final sign = match.group(9) == '+' ? 1 : -1;
    final parsedOffset = _offsetFromFields(
      sign,
      int.parse(match.group(10)!),
      int.parse(match.group(11)!),
    );
    if (parsedOffset == null) {
      formatError('Invalid UTC offset');
    }
    offset = parsedOffset;
  }

  final instantMicroseconds =
      wallUtc.microsecondsSinceEpoch - offset.inMicroseconds;
  if (!_isValidInstantMicroseconds(instantMicroseconds)) {
    formatError('Instant is outside the supported range');
  }

  final instantUtc = DateTime.fromMicrosecondsSinceEpoch(
    instantMicroseconds,
    isUtc: true,
  );

  if (suffixContent == null) {
    if (isUnknownOffset) {
      return EasyDateTime._(TZDateTime.from(instantUtc, UTC));
    }
    return EasyDateTime._(
      TZDateTime.from(instantUtc, fixedOffsetLocation(offset)),
    );
  }

  if (_numericOffsetTextPattern.hasMatch(suffixContent)) {
    final offsetMatch = _numericOffsetTextPattern.firstMatch(suffixContent)!;
    final sign = suffixContent[0] == '+' ? 1 : -1;
    final suffixOffset = _offsetFromFields(
      sign,
      int.parse(offsetMatch.group(1)!),
      int.parse(offsetMatch.group(2)!),
    );
    if (suffixOffset == null) {
      formatError('Invalid offset time zone suffix');
    }
    if (suffixOffset != offset) {
      zoneError(
        suffixContent,
        'Offset "$offsetText" does not match time zone suffix '
        '"$suffixContent".',
      );
    }
    return EasyDateTime._(
      TZDateTime.from(instantUtc, fixedOffsetLocation(offset)),
    );
  }

  final location = suffixContent == 'UTC'
      ? UTC
      : TimeZones.tryGet(suffixContent);
  if (location == null) {
    zoneError(suffixContent, 'Unknown IANA time zone "$suffixContent".');
  }

  if (!isUnknownOffset) {
    if (_offsetAtInstant(location, instantMicroseconds) != offset) {
      zoneError(
        suffixContent,
        'Offset "$offsetText" does not match $suffixContent at this instant.',
      );
    }
  }

  return EasyDateTime._(TZDateTime.from(instantUtc, location));
}

Duration? _offsetFromFields(int sign, int hours, int minutes) {
  if (hours > 23 || minutes > 59) return null;
  return Duration(hours: sign * hours, minutes: sign * minutes);
}
