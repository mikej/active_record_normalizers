# Changelog

All notable changes to this project are documented in this file. Releases are Git tags; see the
[README](README.md#installation) for how to install a specific version.

## [Unreleased]

### Changed

- Whitespace stripping now also removes leading and trailing Unicode whitespace such as non-breaking spaces (`U+00A0`). Previously only the ASCII characters treated as whitespace by `String#strip` were removed. Values already in the database aren't changed until they're assigned again; run `bin/rails db:normalize_existing_records` after upgrading to update them.
- Declare the `activerecord >= 7.1` dependency in the gemspec. The gem already needed it (it relies on `normalizes`).

### Added

- Test suite (Minitest with an in-memory SQLite database). `bundle exec rake` now runs the tests as well as Standard.
  CI runs the tests on Active Record 8.1 and 7.1.
- Documentation: fuller README (usage, API, behaviour, the Rake task, caveats, release process) and this changelog.

## [v0.1.3]

- Also rescue `ActiveRecord::StatementInvalid` and `ActiveRecord::ConnectionNotEstablished` when reading a model's
  columns so models can load when a table doesn't exist yet or when there's no database connection.

## [v0.1.2]

- Handle the database not existing yet (`ActiveRecord::NoDatabaseError`) when reading a model's columns, so
  `db:create` and similar tasks work.
- Note: `ActiveRecordNormalizers::VERSION` wasn't bumped for this tag and still reports `0.1.1`.

## [v0.1.1]

- Add the `db:normalize_existing_records` Rake task, loaded through a Railtie, for applying normalizations to rows that are already stored.

## [v0.1.0]

- Initial release, extracted from an application:
  - `ActiveRecordNormalizers::NormalizesBlankStringsToNil`
  - `ActiveRecordNormalizers::StripsLeadingAndTrailingWhitespaceFromStrings`

[Unreleased]: https://github.com/mikej/active_record_normalizers/compare/v0.1.3...HEAD
[v0.1.3]: https://github.com/mikej/active_record_normalizers/compare/v0.1.2...v0.1.3
[v0.1.2]: https://github.com/mikej/active_record_normalizers/compare/v0.1.1...v0.1.2
[v0.1.1]: https://github.com/mikej/active_record_normalizers/compare/v0.1.0...v0.1.1
[v0.1.0]: https://github.com/mikej/active_record_normalizers/releases/tag/v0.1.0
