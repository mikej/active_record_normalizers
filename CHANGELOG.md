# Changelog

All notable changes to this project are documented in this file. Releases are Git tags; see the
[README](README.md#installation) for how to install a specific version.

## [Unreleased]

- Documentation: fuller README (usage, API, behaviour, the Rake task, caveats, release process) and this changelog.

## [v0.1.3]

- Also rescue `ActiveRecord::StatementInvalid` and `ActiveRecord::ConnectionNotEstablished` when reading a model's
  columns, so models can load when a table doesn't exist yet or there's no database connection.

## [v0.1.2]

- Handle the database not existing yet (`ActiveRecord::NoDatabaseError`) when reading a model's columns, so
  `db:create` and similar tasks work.
- Note: `ActiveRecordNormalizers::VERSION` wasn't bumped for this tag and still reports `0.1.1`.

## [v0.1.1]

- Add the `db:normalize_existing_records` Rake task, loaded through a Railtie, for applying normalizations to rows
  that are already stored.

## [v0.1.0]

- Initial release, extracted from an application:
  - `ActiveRecordNormalizers::NormalizesBlankStringsToNil`
  - `ActiveRecordNormalizers::StripsLeadingAndTrailingWhitespaceFromStrings`

[Unreleased]: https://github.com/mikej/active_record_normalizers/compare/v0.1.3...HEAD
[v0.1.3]: https://github.com/mikej/active_record_normalizers/compare/v0.1.2...v0.1.3
[v0.1.2]: https://github.com/mikej/active_record_normalizers/compare/v0.1.1...v0.1.2
[v0.1.1]: https://github.com/mikej/active_record_normalizers/compare/v0.1.0...v0.1.1
[v0.1.0]: https://github.com/mikej/active_record_normalizers/releases/tag/v0.1.0
