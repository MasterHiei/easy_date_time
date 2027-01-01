import '../parsing/local_time_resolution.dart';

/// Exception thrown when a local time cannot be resolved in the target
/// timezone with the requested [LocalTimeResolution].
final class InvalidLocalTimeException implements Exception {
  /// Creates a new [InvalidLocalTimeException].
  InvalidLocalTimeException({
    required this.locationName,
    required this.year,
    required this.month,
    required this.day,
    required this.hour,
    required this.minute,
    required this.second,
    required this.millisecond,
    required this.microsecond,
    required this.issue,
    required this.resolution,
  });

  /// Name of the location in which resolution failed.
  final String locationName;

  /// Local year field that could not be resolved.
  final int year;

  /// Local month field that could not be resolved.
  final int month;

  /// Local day field that could not be resolved.
  final int day;

  /// Local hour field that could not be resolved.
  final int hour;

  /// Local minute field that could not be resolved.
  final int minute;

  /// Local second field that could not be resolved.
  final int second;

  /// Local millisecond field that could not be resolved.
  final int millisecond;

  /// Local microsecond field that could not be resolved.
  final int microsecond;

  /// Whether the local time is nonexistent or ambiguous.
  final LocalTimeIssue issue;

  /// Policy that rejected the local time.
  final LocalTimeResolution resolution;

  /// Human-readable description of the unresolved local time without the
  /// exception class prefix.
  String get message {
    final issueText = switch (issue) {
      LocalTimeIssue.nonexistent => 'does not exist',
      LocalTimeIssue.ambiguous => 'is ambiguous',
    };
    final yearText = year < 0
        ? '-${(-year).toString().padLeft(4, '0')}'
        : year.toString().padLeft(4, '0');
    final local =
        '$yearText-'
        '${month.toString().padLeft(2, '0')}-'
        '${day.toString().padLeft(2, '0')} '
        '${hour.toString().padLeft(2, '0')}:'
        '${minute.toString().padLeft(2, '0')}:'
        '${second.toString().padLeft(2, '0')}.'
        '${millisecond.toString().padLeft(3, '0')}'
        '${microsecond.toString().padLeft(3, '0')}';

    return 'Local time $local $issueText in "$locationName"';
  }

  @override
  String toString() => 'InvalidLocalTimeException: $message';
}
