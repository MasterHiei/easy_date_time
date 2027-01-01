part of 'easy_date_time.dart';

const _maxDateTimeMicroseconds = 8640000000000000000;

typedef _LocalFields = ({
  int year,
  int month,
  int day,
  int hour,
  int minute,
  int second,
  int millisecond,
  int microsecond,
});

TZDateTime _createLocalTzDateTime(
  Location location,
  _LocalFields fields,
  LocalTimeResolution? resolution,
) {
  final (
    :year,
    :month,
    :day,
    :hour,
    :minute,
    :second,
    :millisecond,
    :microsecond,
  ) = fields;

  if (resolution == null) {
    return TZDateTime(
      location,
      year,
      month,
      day,
      hour,
      minute,
      second,
      millisecond,
      microsecond,
    );
  }

  final wall = DateTime.utc(
    year,
    month,
    day,
    hour,
    minute,
    second,
    millisecond,
    microsecond,
  );
  final wallUs = wall.microsecondsSinceEpoch;
  final candidates = <int>{};
  var hasOutOfRangeCandidate = false;

  for (final offset in _locationOffsets(location)) {
    final instantUs = wallUs - offset.inMicroseconds;
    if (!_isValidInstantMicroseconds(instantUs)) {
      hasOutOfRangeCandidate = true;
      continue;
    }

    if (_offsetAtInstant(location, instantUs) == offset) {
      candidates.add(instantUs);
    }
  }

  final sortedCandidates = candidates.toList()..sort();

  if (sortedCandidates.length == 1) {
    return _tzDateTimeAt(location, sortedCandidates.single);
  }

  if (sortedCandidates.length > 1) {
    final selected = switch (resolution) {
      LocalTimeResolution.earlier ||
      LocalTimeResolution.compatible => sortedCandidates.first,
      LocalTimeResolution.later => sortedCandidates.last,
      LocalTimeResolution.reject => null,
    };
    if (selected != null) {
      return _tzDateTimeAt(location, selected);
    }
    _throwInvalidLocalTime(
      wall,
      location,
      resolution,
      LocalTimeIssue.ambiguous,
    );
  }

  final gap = _findForwardGap(location, wallUs);
  if (gap != null) {
    if (resolution == LocalTimeResolution.reject) {
      _throwInvalidLocalTime(
        wall,
        location,
        resolution,
        LocalTimeIssue.nonexistent,
      );
    }

    final offset = resolution == LocalTimeResolution.earlier
        ? gap.after
        : gap.before;
    final instantUs = wallUs - offset.inMicroseconds;
    if (!_isValidInstantMicroseconds(instantUs)) {
      throw _inRangeError(wall, location);
    }
    return _tzDateTimeAt(location, instantUs);
  }

  if (hasOutOfRangeCandidate) {
    throw _inRangeError(wall, location);
  }

  _throwInvalidLocalTime(
    wall,
    location,
    resolution,
    LocalTimeIssue.nonexistent,
  );
}

Iterable<Duration> _locationOffsets(Location location) sync* {
  final seen = <int>{};
  for (final zone in location.zones) {
    if (seen.add(zone.offset.inMicroseconds)) {
      yield zone.offset;
    }
  }
  if (seen.add(0)) {
    yield Duration.zero;
  }
}

bool _isValidInstantMicroseconds(int microseconds) =>
    microseconds >= -_maxDateTimeMicroseconds &&
    microseconds <= _maxDateTimeMicroseconds;

int _floorDivBy1000(int microseconds) {
  final quotient = microseconds ~/ 1000;
  return microseconds < 0 && microseconds % 1000 != 0 ? quotient - 1 : quotient;
}

Duration _offsetAtInstant(Location location, int microsecondsSinceEpoch) {
  return location.timeZone(_floorDivBy1000(microsecondsSinceEpoch)).offset;
}

TZDateTime _tzDateTimeAt(Location location, int microsecondsSinceEpoch) {
  return TZDateTime.from(
    DateTime.fromMicrosecondsSinceEpoch(microsecondsSinceEpoch, isUtc: true),
    location,
  );
}

({Duration before, Duration after})? _findForwardGap(
  Location location,
  int wallMicroseconds,
) {
  for (final transitionMs in location.transitionAt) {
    final transitionUs = transitionMs * 1000;
    final before = location.timeZone(transitionMs - 1).offset;
    final after = location.timeZone(transitionMs).offset;
    if (after.inMicroseconds <= before.inMicroseconds) continue;

    final gapStart = transitionUs + before.inMicroseconds;
    final gapEnd = transitionUs + after.inMicroseconds;
    if (wallMicroseconds >= gapStart && wallMicroseconds < gapEnd) {
      return (before: before, after: after);
    }
  }

  return null;
}

RangeError _inRangeError(DateTime wall, Location location) {
  return RangeError(
    'Local time ${wall.toIso8601String()} in "${location.name}" is outside '
    'the supported DateTime range.',
  );
}

Never _throwInvalidLocalTime(
  DateTime wall,
  Location location,
  LocalTimeResolution resolution,
  LocalTimeIssue issue,
) {
  throw InvalidLocalTimeException(
    locationName: location.name,
    year: wall.year,
    month: wall.month,
    day: wall.day,
    hour: wall.hour,
    minute: wall.minute,
    second: wall.second,
    millisecond: wall.millisecond,
    microsecond: wall.microsecond,
    issue: issue,
    resolution: resolution,
  );
}
