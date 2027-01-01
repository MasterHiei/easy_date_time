/// Policy for resolving local date-time fields when they fall in a timezone
/// gap or overlap.
///
/// A gap occurs when clocks jump forward and the requested local time does not
/// exist. An overlap occurs when clocks fall back and the requested local time
/// occurs at two instants.
///
/// `compatible`, `earlier`, `later`, and `reject` match Temporal's modes of the
/// same names. When the requested fields identify a single instant, every
/// policy returns it. For a gap, shifting forward adds the gap duration to the
/// local time and shifting backward subtracts it; in a one-hour gap, 02:30
/// resolves to 03:30 or 01:30. `compatible` therefore matches `later` for a
/// gap and `earlier` for an overlap.
///
/// Resolution uses the transitions recorded in the loaded timezone database.
/// Dates beyond the last recorded transition resolve as ordinary local times
/// because the loaded data does not identify a gap or overlap there.
enum LocalTimeResolution {
  /// Shifts a gap forward and chooses the earlier instant for an overlap.
  ///
  /// This is not the legacy implicit resolution used when no policy is
  /// supplied.
  compatible,

  /// Shifts a gap backward and chooses the earlier instant for an overlap.
  earlier,

  /// Shifts a gap forward and chooses the later instant for an overlap.
  later,

  /// Fails for a gap or an overlap instead of choosing a result.
  ///
  /// `EasyDateTime.fromLocalFields()` and local-field operations throw
  /// `InvalidLocalTimeException`. `EasyDateTime.parse()` throws
  /// `InvalidDateFormatException` with `localTimeIssue` in its diagnostics.
  reject,
}

/// Describes why requested local fields could not be resolved.
enum LocalTimeIssue {
  /// No instant in the location has the requested local fields (a gap).
  nonexistent,

  /// More than one instant in the location has the requested local fields
  /// (an overlap).
  ambiguous,
}
