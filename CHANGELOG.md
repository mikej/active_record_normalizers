# Changelog

All notable changes to this project are documented in this file. Releases are Git tags; see the
[README](README.md#installation) for how to install a specific version.

## [Unreleased]

### Changed

- Whitespace stripping now also removes leading and trailing Unicode whitespace such as non-breaking spaces (`U+00A0`). Previously only the ASCII characters treated as whitespace by `String#strip` were removed. Values already in the database aren't changed until they're assigned again; run `bin/rails db:normalize_existing_records` after upgrading to update them.
- A model's string and text columns are now looked up when Active Record loads its schema, instead of when the class is defined. This fixes several problems with the `inherited` hook setup:
  - `self.table_name` set in the class body is now respected. Previously these models used the table name Rails guessed from the class name, so they were normalized against the wrong table or not at all.
  - Columns in `ignored_columns` are no longer normalized.
  - String and text columns added later are picked up when the schema reloads (e.g. after `reset_column_information`).
  - Defining a model no longer queries the database, so apps can eager load without one.
  - Anonymous subclasses (`Class.new(ApplicationRecord)`) no longer raise `ArgumentError`.

  The gem's normalizations are now missing from `normalized_attributes` until the model's schema has loaded. `db:normalize_existing_records` loads it for each model.
- Require Active Record 7.2 or later. `normalizes` was introduced in 7.1, but on 7.1 a query value that normalizes to `nil` (e.g. `where(name: " ")`) generates `= NULL` instead of `IS NULL`, so it matches nothing. Rather than support 7.1 with that caveat, the minimum is 7.2, where such queries are correctly generated as `IS NULL`.

### Added

- Test suite (Minitest with an in-memory SQLite database). `bundle exec rake` now runs the tests as well as Standard.
  CI runs the tests on Active Record 8.1 and 7.2.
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
