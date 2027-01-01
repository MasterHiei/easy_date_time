# Contributing to easy_date_time

Bug reports should include the package and SDK versions, platform, steps to reproduce, expected and actual behavior, and a minimal sample. Feature requests should describe the use case and compatibility concerns.

## Pull requests

Create a focused branch from `main` and open a pull request. Add tests for behavior changes and update the documentation and examples affected by public changes. Explain what users will notice and which checks you ran.

Use [Conventional Commits](https://www.conventionalcommits.org/), for example `feat(parser): support basic ISO 8601 dates`. Common types are `feat`, `fix`, `docs`, `style`, `refactor`, `test`, and `chore`.

Keep implementation changes separate from unrelated formatting or cleanup. Follow [Effective Dart](https://dart.dev/effective-dart), keep functions focused, and document public APIs and non-obvious constraints at their defining code. Tests should be deterministic and cover timezone gaps and overlaps when local date or time construction changes.

## Local checks

Use the installed Dart SDK and start with the checks that cover your change. CI runs the checks listed below.

```bash
dart pub get
dart format --output=none --set-exit-if-changed <changed paths>
dart analyze --fatal-infos --fatal-warnings lib test
dart test                              # all VM tests, or pass specific test paths
dart doc --dry-run .                   # public DartDoc changes
```

Format only changed files unless a formatting fix is part of the change.

## CI

`Required CI` is the required check for merging. Pull requests, `main` pushes, manual runs, and release tags run the same checks: formatting, workflow lint, analysis, DartDoc and publish dry-run validation, example validation, VM tests with at least 95% line coverage in `lib/`, host timezone regressions, Chrome, Dart 3.10.0 with the lowest allowed `meta` and `timezone` versions, macOS, and Windows. A failed, canceled, or skipped job blocks `Required CI`.

`Dart Beta` runs VM tests on `main` pushes only.

## Documentation

Use DartDoc for public behavior, constraints, and exceptions. Update README examples, migration guides, and examples when their expected behavior changes. Follow the ownership rules in [doc/README.md](doc/README.md) and do not edit generated API documentation or reports.

## Publishing a release

1. Align the version in `pubspec.yaml`, the README install example, and the top CHANGELOG entry. Add the release date.
2. Merge the release commit into `main`; `Required CI` must pass.
3. Push an immutable `v<version>` tag for that commit. The [release workflow](.github/workflows/release.yml) checks the tag, package version, CHANGELOG, and `main` history, runs full CI on the tagged commit, then publishes the verified archive with the official Dart workflow through the `pub.dev` environment.
4. Confirm that the exact version is available on pub.dev.

## Testing timezone behavior

```dart
setUpAll(() {
  EasyDateTime.initializeTimeZone();
  _originalDefault = EasyDateTime.getDefaultLocation();
});

tearDown(() {
  if (_originalDefault != null) {
    EasyDateTime.setDefaultLocation(_originalDefault!);
  } else {
    EasyDateTime.clearDefaultLocation();
  }
});
```
