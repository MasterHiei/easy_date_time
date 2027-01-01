# easy_date_time

[![pub package](https://img.shields.io/pub/v/easy_date_time.svg)](https://pub.dev/packages/easy_date_time)
[![Pub Points](https://img.shields.io/pub/points/easy_date_time)](https://pub.dev/packages/easy_date_time/score)
[![Build Status](https://github.com/MasterHiei/easy_date_time/actions/workflows/ci.yml/badge.svg)](https://github.com/MasterHiei/easy_date_time/actions/workflows/ci.yml)
[![codecov](https://codecov.io/gh/MasterHiei/easy_date_time/branch/main/graph/badge.svg)](https://codecov.io/gh/MasterHiei/easy_date_time)
[![License](https://img.shields.io/badge/license-BSD--2--Clause-blue.svg)](https://opensource.org/licenses/BSD-2-Clause)

An enhanced `DateTime` implementation for Dart and Flutter with explicit IANA
timezone handling and deterministic parse policies.

## Why this package

Dart `DateTime.parse()` normalizes offset inputs to UTC. In timezone-heavy applications, this often changes the wall-clock value that users entered.

```dart
DateTime.parse('2026-01-18T10:30:00+08:00').hour;    // 2
EasyDateTime.parse('2026-01-18T10:30:00+08:00').hour; // 10
```

`EasyDateTime` implements `DateTime`, so its values can be supplied to APIs
that accept `DateTime`, while timezone behavior remains explicit.

## Documentation

- [Migration guide](doc/migration/v0_12_migration_guide.md)
- [API reference](https://pub.dev/documentation/easy_date_time/latest/)
- [Contribution guide](CONTRIBUTING.md)

## Installation

```yaml
dependencies:
  easy_date_time: ^0.12.4
```

## Requirements

- Dart SDK: `>=3.10.0 <4.0.0`
- Initialize timezone data once before timezone-aware operations

```dart
import 'package:easy_date_time/easy_date_time.dart';

void main() {
  EasyDateTime.initializeTimeZone();
}
```

## Quick start

```dart
final source = EasyDateTime.parse(
  '2026-01-18T10:30:00+08:00',
  options: const EasyParseOptions(),
);
final ny = source.inLocation(TimeZones.newYork);

print(source.hour);          // 10
print(source.locationName);  // UTC+08:00 in fixed mode
print(ny.locationName);      // America/New_York
```

When `options` is omitted, `parse()` uses legacy region resolution for offsets
written with hours and minutes.

## Parse policy model

### Parse mode

| Mode | Purpose | Behavior |
|---|---|---|
| `legacy` | Preserve historical behavior | Region-based offset resolution |
| `compatible` | Default when explicit `options` are passed | Permissive parsing with normalization |
| `isoStrict` | Strict calendar validation | Rejects invalid calendar dates; it is not ISO-only parsing |

### Offset resolution

| Strategy | Resulting location | Typical use |
|---|---|---|
| `OffsetResolution.fixed` | Synthetic `UTC±HH:MM` | Preserve exact offset identity |
| `OffsetResolution.region` | IANA location lookup result | Prefer regional timezone semantics |

```dart
final dt = EasyDateTime.parse(
  '2026-01-18T10:30:00+08:00',
  options: const EasyParseOptions(
    mode: EasyParseMode.compatible,
    offsetResolution: OffsetResolution.fixed,
  ),
);
```

### Local-time resolution

Local fields can fall in a gap or overlap when a timezone changes its offset.
In a gap, clocks jump forward and the requested local time does not exist; in
an overlap, clocks fall back and the same local time occurs at two instants.
Pass `LocalTimeResolution` to choose the result explicitly instead of relying
on the timezone's implicit behavior.

```dart
final resolved = EasyDateTime.fromLocalFields(
  year: 2025,
  month: 3,
  day: 9,
  hour: 2,
  minute: 30,
  location: TimeZones.newYork,
  localTimeResolution: LocalTimeResolution.compatible,
);
// 2025-03-09 03:30-04:00: the 02:30 gap shifts forward.
```

| Policy | Gap result | Overlap result |
|---|---|---|
| `compatible` | Shift forward | Earlier instant |
| `earlier` | Shift backward | Earlier instant |
| `later` | Shift forward | Later instant |
| `reject` | Throw `InvalidLocalTimeException` | Throw `InvalidLocalTimeException` |

For new code, `compatible` is a reasonable explicit choice aligned with
Temporal; use `reject` to report nonexistent or ambiguous times. It differs
from the implicit behavior used when no policy is supplied.

Parsing unoffset input in the default location accepts the same policy:

```dart
EasyDateTime.setDefaultLocation(TimeZones.newYork);
final parsed = EasyDateTime.parse(
  '2025-03-09T02:30:00',
  options: const EasyParseOptions(
    localTimeResolution: LocalTimeResolution.compatible,
  ),
);
// 2025-03-09 03:30-04:00
```

With `reject`, `parse()` and local-field operations throw
`InvalidLocalTimeException`. When thrown by `parse()`, the exception includes
`diagnostics`; `tryParse()` returns `null`.

The parse policy applies only to unoffset input parsed without an explicit
`location`. Inputs with a numeric or `Z` offset and explicit `location` keep
their existing behavior. When a policy is set, hour-only offsets such as `+08`
are rejected; write `+08:00` or omit the policy. Resolution uses the timezone
data you loaded; times beyond its last recorded transition are treated as
ordinary local times.

These getters do not accept parameters. Use the explicit methods when you need
to control resolution:

| Getter | Explicit form |
|---|---|
| `dateOnly`, `startOfDay` | `startOf(DateTimeUnit.day, localTimeResolution: ...)` |
| `endOfDay` | `endOf(DateTimeUnit.day, localTimeResolution: ...)` |
| `startOfMonth` | `startOf(DateTimeUnit.month, localTimeResolution: ...)` |
| `endOfMonth` | `endOf(DateTimeUnit.month, localTimeResolution: ...)` |
| `tomorrow` | `addCalendarDays(1, localTimeResolution: ...)` |
| `yesterday` | `subtractCalendarDays(1, localTimeResolution: ...)` |

Operations that preserve the instant, such as `add()`, `subtract()`, and
`inLocation()`, do not rebuild local fields and do not need this policy.

## Common tasks

### Parse dates and times without a timezone

Set a default with `EasyDateTime.setDefaultLocation()`, then call `parse()`
without `location`. Inputs such as `2025-04-01` and `2025-04-01T09:30:00` are
interpreted in that location. If you haven't set a default, parsing uses the
configured local location.

### Create values with an explicit timezone

```dart
final tokyoNow = EasyDateTime.now(location: TimeZones.tokyo);
final meeting = EasyDateTime(
  2026,
  5,
  3,
  9,
  30,
  0,
  0,
  0,
  TimeZones.london,
);
```

### Run calendar arithmetic across DST transitions

```dart
final ny = TimeZones.newYork;
final beforeDst = EasyDateTime(2025, 3, 9, 0, 0, 0, 0, 0, ny);

final wallClock = beforeDst.addCalendarDays(1);       // 2025-03-10 00:00
final physical = beforeDst.add(const Duration(days: 1)); // 2025-03-10 01:00
```

If a result falls in a gap or overlap, the timezone database applies its
implicit resolution. To choose it yourself, see
[Local-time resolution](#local-time-resolution) above.

### Format output

```dart
final formatted = EasyDateTime.now(location: TimeZones.tokyo)
    .format('yyyy-MM-dd HH:mm:ss xxxxx');
```

### Preserve a numeric offset when reading ISO 8601 / JSON data

```dart
final restored = EasyDateTime.fromIso8601String(
  storedValue,
  options: const EasyParseOptions(),
);
```

### Preserve an IANA region in JSON data

`toZonedIso8601String()` writes a zoned ISO 8601 string with a bracketed region
so the location survives a round trip:

```dart
final tokyo = EasyDateTime(2026, 1, 18, 10, 30, 0, 0, 0, TimeZones.tokyo);
final encoded = tokyo.toZonedIso8601String();
// 2026-01-18T10:30:00.000+09:00[Asia/Tokyo]

final restored = EasyDateTime.fromZonedIso8601String(encoded);
// restored.locationName == 'Asia/Tokyo'
```

For standard years and whole-minute offsets, the output conforms to RFC 9557.
See `toZonedIso8601String()` for extended years and sub-minute offsets.

The reader requires a `Z`/`z` or numeric offset and accepts one optional
time-zone suffix. Additional bracketed annotations are rejected rather than
ignored. It does not take `EasyParseOptions`, because the offset and suffix
already determine the instant and location. See `fromZonedIso8601String()` for
the accepted forms and exceptions.

Strings written by `toIso8601String()`, such as `...+0900`, need
`fromIso8601String`. When migrating stored JSON, try the zoned parser first and
fall back to `fromIso8601String(value, options: const EasyParseOptions())` for
old payloads.

## DateTime API mapping

| Existing API | easy_date_time |
|---|---|
| `DateTime.now()` | `EasyDateTime.now()` |
| `DateTime.utc(...)` | `EasyDateTime.utc(...)` |
| `DateTime.parse(String)` | `EasyDateTime.parse(String, options: ...)` |
| `DateTime.tryParse(String)` | `EasyDateTime.tryParse(String, options: ...)` |
| `DateTime.fromMillisecondsSinceEpoch(ms)` | `EasyDateTime.fromMillisecondsSinceEpoch(ms)` |
| `DateTime.toUtc()` | `EasyDateTime.toUtc()` |
| `DateTime.toLocal()` | `EasyDateTime.toLocal()` |
| No IANA location model | `inLocation(TimeZones.xxx)` |
| No global location override | `setDefaultLocation(...)` / `clearDefaultLocation()` |

### Compatibility boundary

`EasyDateTime` can be passed to APIs that accept `DateTime`. Dart extension
methods dispatch from the static receiver type: calling `copyWith()` through a
`DateTime` reference returns a core `DateTime`, so use `EasyDateTime` APIs when
an IANA location must remain available.

## Migration notes for v0.12

- `strict: false` maps to `EasyParseMode.compatible`
- `strict: true` maps to `EasyParseMode.isoStrict`
- `strict` is deprecated in `parse()`, `tryParse()`, and `fromIso8601String()`

```dart
// Before
EasyDateTime.parse(input, strict: true);

// After
EasyDateTime.parse(
  input,
  options: const EasyParseOptions(mode: EasyParseMode.isoStrict),
);
```

For full migration details, see [doc/migration/v0_12_migration_guide.md](doc/migration/v0_12_migration_guide.md).

## Support

- Issues: https://github.com/MasterHiei/easy_date_time/issues
- Pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md)
