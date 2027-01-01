import 'local_time_resolution.dart';

/// Parsing behavior modes for [EasyDateTime] string parsing.
enum EasyParseMode {
  /// Preserve the legacy parsing behavior.
  legacy,

  /// Preserve the current permissive parsing behavior.
  compatible,

  /// Apply strict calendar validation with consistent date separators.
  ///
  /// This mode is not limited to ISO 8601 input.
  isoStrict,
}

/// How timezone offsets should be resolved during parsing.
enum OffsetResolution {
  /// Preserve the numeric offset as a synthetic `UTC±HH:MM` location.
  fixed,

  /// Infer an IANA region from the numeric offset when possible.
  region,
}

/// Configures how [EasyDateTime] parsing should behave.
final class EasyParseOptions {
  /// Creates parsing options.
  const EasyParseOptions({
    this.mode = EasyParseMode.compatible,
    this.offsetResolution = OffsetResolution.fixed,
    this.localTimeResolution,
  });

  /// Parsing mode to use.
  final EasyParseMode mode;

  /// How timezone offsets should be resolved.
  final OffsetResolution offsetResolution;

  /// Policy for resolving local fields in timezone gaps or overlaps.
  ///
  /// `null` preserves the legacy implicit resolution. The policy applies only
  /// to unoffset input parsed without an explicit `location`. Inputs with a
  /// numeric or `Z` offset bypass it. Hour-only offsets such as `+08` also
  /// keep the legacy field-parsing behavior and bypass this policy.
  ///
  /// `EasyDateTime.parse()` reports a rejection as
  /// `InvalidDateFormatException`, with `localTimeResolution` and
  /// `localTimeIssue` set in `ParseDiagnostics` and stage `validation`;
  /// `EasyDateTime.tryParse()` returns `null`.
  /// `EasyDateTime.fromLocalFields()` and local-field operations throw
  /// `InvalidLocalTimeException` directly.
  final LocalTimeResolution? localTimeResolution;
}
