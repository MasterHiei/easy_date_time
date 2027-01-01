import '../parsing/parse_diagnostics.dart';

/// Exception thrown when a timezone identifier is unknown or does not match a
/// timestamp.
///
/// `getLocation()` throws this for identifiers missing from the IANA timezone
/// database. `fromZonedIso8601String()` also throws it when a numeric offset
/// does not match the named region or the bracketed offset suffix.
///
/// **Solution**: Use [getLocation()] with a valid IANA timezone identifier, or
/// make the offset and time-zone suffix agree:
///
/// ```dart
/// // Valid
/// final tokyo = getLocation('Asia/Tokyo');
///
/// // Invalid - will throw
/// final invalid = getLocation('Invalid/Timezone');
/// ```
final class InvalidTimeZoneException implements Exception {
  /// The unknown or conflicting timezone identifier.
  final String timeZoneId;

  /// The error message explaining why the timezone is invalid.
  final String message;

  /// Structured metadata describing the failed parse attempt when available.
  final ParseDiagnostics? diagnostics;

  /// Creates a new [InvalidTimeZoneException].
  InvalidTimeZoneException({
    required this.timeZoneId,
    required this.message,
    this.diagnostics,
  });

  @override
  String toString() => 'InvalidTimeZoneException: "$timeZoneId" - $message';
}
