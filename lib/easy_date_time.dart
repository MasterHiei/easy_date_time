/// A timezone-aware DateTime library for Dart.
///
/// This library provides [EasyDateTime], an enhanced [DateTime] implementation
/// with explicit IANA timezone support.
///
/// ## Quick Start
///
/// ```dart
/// import 'package:easy_date_time/easy_date_time.dart';
///
/// void main() {
///   EasyDateTime.initializeTimeZone();  // Required - call once at startup
///
///   final now = EasyDateTime.now();  // Configured local location
///   final tokyo = EasyDateTime.now(location: TimeZones.tokyo);
///
///   // Parse with timezone preserved
///   final dt = EasyDateTime.parse('2025-12-07T10:30:00+08:00');
///   print(dt.hour);  // 10 (not converted!)
/// }
/// ```
///
/// ## Features
///
/// - **Timezone Support**: Any IANA timezone (Asia/Tokyo, America/New_York, etc.)
/// - **Parse Policies**: Resolve numeric offsets and validate calendar dates
/// - **Operators**: `+`, `-`, `<`, `>`, `==` for intuitive operations
/// - **JSON Serialization**: ISO 8601 format, works with json_serializable
/// - **Immutable**: Suitable for value-oriented application state
library;

export 'package:timezone/timezone.dart' show Location, getLocation;

export 'src/date_time_unit.dart';
export 'src/easy_date_time.dart';
export 'src/easy_date_time_config.dart';
export 'src/easy_date_time_init.dart'
    hide internalInitializeTimeZone, internalIsTimeZoneInitialized;
export 'src/exceptions/exceptions.dart';
export 'src/extensions/date_time_extension.dart';
export 'src/extensions/duration_extension.dart';
export 'src/parsing/easy_parse_options.dart';
export 'src/parsing/local_time_resolution.dart';
export 'src/timezones.dart';
