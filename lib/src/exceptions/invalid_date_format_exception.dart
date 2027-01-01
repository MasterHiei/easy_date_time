import '../parsing/easy_parse_options.dart';
import '../parsing/parse_diagnostics.dart';

/// Exception thrown when a date string cannot be parsed or fails validation.
///
/// `parse()` throws this for malformed input, invalid calendar or offset
/// values, and input forms not supported by the configured options. Local
/// times rejected by [EasyParseOptions.localTimeResolution] throw
/// `InvalidLocalTimeException` instead. Check [diagnostics] to see which stage
/// failed.
///
/// **Solution**: Use `tryParse()` when a `null` result is enough:
///
/// ```dart
/// final dateStr = getUserInput();
/// final parsed = EasyDateTime.tryParse(dateStr);
/// if (parsed == null) {
///   print('Could not parse date');
/// }
/// ```
final class InvalidDateFormatException implements FormatException {
  /// The input string that couldn't be parsed.
  @override
  final String source;

  /// The error message describing the parsing failure.
  @override
  final String message;

  /// The offset in the string where parsing failed (if available).
  @override
  final int? offset;

  /// Structured metadata describing the failed parse attempt.
  final ParseDiagnostics diagnostics;

  /// Creates a new [InvalidDateFormatException].
  InvalidDateFormatException({
    required this.source,
    required this.message,
    this.offset,
    ParseDiagnostics? diagnostics,
  }) : diagnostics =
           diagnostics ??
           const ParseDiagnostics(
             mode: EasyParseMode.legacy,
             offsetResolution: OffsetResolution.region,
             stage: ParseFailureStage.parsing,
           );

  @override
  String toString() {
    final offsetStr = offset != null ? ' at offset $offset' : '';

    return 'InvalidDateFormatException: $message in "$source"$offsetStr';
  }
}
