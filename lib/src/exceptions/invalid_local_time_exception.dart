import '../parsing/local_time_resolution.dart';
import '../parsing/parse_diagnostics.dart';

/// Exception thrown when a local time cannot be resolved in the target
/// timezone with the requested [LocalTimeResolution].
///
/// `EasyDateTime.parse()` throws this directly when the parsed local fields
/// are rejected; [diagnostics] then describes the parse attempt.
/// `EasyDateTime.tryParse()` returns `null`.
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
    this.diagnostics,
  });

  /// Location where resolution failed.
  final String locationName;

  /// Local year field.
  final int year;

  /// Local month field.
  final int month;

  /// Local day field.
  final int day;

  /// Local hour field.
  final int hour;

  /// Local minute field.
  final int minute;

  /// Local second field.
  final int second;

  /// Local millisecond field.
  final int millisecond;

  /// Local microsecond field.
  final int microsecond;

  /// Whether the local time is nonexistent or ambiguous.
  final LocalTimeIssue issue;

  /// Policy that rejected the local time.
  final LocalTimeResolution resolution;

  /// Parse metadata when this exception comes from `EasyDateTime.parse()`.
  ///
  /// `null` when thrown by `EasyDateTime.fromLocalFields()` or a local-field
  /// operation.
  final ParseDiagnostics? diagnostics;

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
