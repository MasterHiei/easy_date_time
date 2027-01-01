library;

import 'easy_parse_options.dart';
import 'local_time_resolution.dart';

/// Identifies where parsing failed.
enum ParseFailureStage {
  /// Input-level validation failed, or local fields could not be resolved
  /// under the configured local-time resolution policy.
  validation,

  /// Input normalization failed before parsing could continue.
  normalization,

  /// The input reached parsing but could not be parsed successfully.
  parsing,

  /// Offset resolution failed after parsing produced a timestamp.
  offsetResolution,
}

/// Structured metadata attached to parse failures.
final class ParseDiagnostics {
  /// Creates immutable parse diagnostics.
  const ParseDiagnostics({
    required this.mode,
    required this.offsetResolution,
    required this.stage,
    this.localTimeResolution,
    this.localTimeIssue,
  });

  /// The effective parse mode used for the attempt.
  final EasyParseMode mode;

  /// The effective offset resolution policy used for the attempt.
  final OffsetResolution offsetResolution;

  /// The local-time resolution policy applied when the failure occurred while
  /// resolving local fields.
  ///
  /// `null` when local-time resolution was not used, such as syntax failures,
  /// explicit `location` projection, or inputs carrying an offset.
  final LocalTimeResolution? localTimeResolution;

  /// Why local-time resolution rejected the parsed local fields.
  ///
  /// `null` unless the parse failed because the local fields fell in a gap or
  /// overlap under [LocalTimeResolution.reject].
  final LocalTimeIssue? localTimeIssue;

  /// The stage where the parse attempt failed.
  final ParseFailureStage stage;
}
