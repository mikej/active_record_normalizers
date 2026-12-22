# Active Record Normalizers

A small collection of reusable [`normalizes`](https://api.rubyonrails.org/classes/ActiveRecord/Normalization/ClassMethods.html) helpers for Active Record models, extracted into a gem so they can be shared across projects.

Currently there are two normalizations that can be applied to every string and text column of a model without needing to list the columns by hand:

| Normalization | Effect |
| --- | --- |
| Blank strings to `nil` | `""`, `"   "`, `"\t\n"` and other blank values are stored as `nil` |
| Strip whitespace | Leading and trailing whitespace, including Unicode whitespace such as non-breaking spaces, is removed, e.g. `"  Alice\u00A0"` becomes `"Alice"` |

Used together, these mean "no value" is always stored as `nil` (never `""`), and values pasted into forms will have any stray leading or trailing spaces removed.

## Requirements

- Ruby 3.2 or later
- Rails / Active Record 7.2 or later. The gem is built on `ActiveRecord::Base.normalizes`, which was added in 7.1, but on 7.1 querying with a value that normalizes to `nil` generates `= NULL` and matches nothing.

## Installation

The gem isn't published to RubyGems. Install it from GitHub, pinned to a release tag:

```ruby
# Gemfile
gem "active_record_normalizers", git: "https://github.com/mikej/active_record_normalizers", tag: "v0.2.1"
```

Then run `bundle install`. See [CHANGELOG.md](CHANGELOG.md) for the available versions.

## Usage

### Apply to Every Model (Recommended)

Include a module for each normalizer in `ApplicationRecord`, and use `inherited` to apply them to each model as it's defined:

```ruby
# app/models/application_record.rb
class ApplicationRecord < ActiveRecord::Base
  self.abstract_class = true

  include ActiveRecordNormalizers::NormalizesBlankStringsToNil
  include ActiveRecordNormalizers::StripsLeadingAndTrailingWhitespaceFromStrings

  def self.inherited(subclass)
    super
    subclass.add_normalization_of_blank_strings_to_nil
    subclass.add_stripping_of_leading_and_trailing_whitespace_from_strings
  end
end
```

Every model that inherits from `ApplicationRecord` now normalizes all its string and text columns:

```ruby
user = User.new(name: "  Alice  ", nickname: "   ")
user.name      # => "Alice"
user.nickname  # => nil
```

Call `super` first in `inherited` so Active Record finishes setting up the subclass before the normalizers are registered.

### Apply to Individual Models

Alternatively you can include the modules in a single model and call the class methods in the model’s body:

```ruby
class Contact < ApplicationRecord
  include ActiveRecordNormalizers::NormalizesBlankStringsToNil
  include ActiveRecordNormalizers::StripsLeadingAndTrailingWhitespaceFromStrings

  add_normalization_of_blank_strings_to_nil
  add_stripping_of_leading_and_trailing_whitespace_from_strings
end
```

The two normalizations are independent, so you can use either one on its own. Note that the whitespace stripper on its own leaves whitespace-only strings unchanged (`"   "` stays `"   "`), so use both if you want those to become `nil`.

## API

### `ActiveRecordNormalizers::NormalizesBlankStringsToNil`

Adds the class method `add_normalization_of_blank_strings_to_nil`, which registers a `normalizes` for every string and text column that turns blank strings into `nil`.

### `ActiveRecordNormalizers::StripsLeadingAndTrailingWhitespaceFromStrings`

Adds the class method `add_stripping_of_leading_and_trailing_whitespace_from_strings`, which registers a `normalizes` for every string and text column that removes leading and trailing whitespace.

Whitespace here means the `[[:space:]]` character class plus null bytes: everything `String#strip` removes, plus Unicode whitespace such as non-breaking spaces (`U+00A0`). This is the same definition ActiveSupport's `blank?` uses, so the two normalizations agree on what counts as whitespace. Zero-width characters such as `U+200B` are kept, and whitespace inside a value is never changed.

### Column Detection

Calling either method as part of the class definition only registers that the model should use that normalization. The columns are determined when Active Record loads the model's schema, which happens the first time it's needed (building a record, running a query etc.), not when the class is defined. By then the whole class body has run, so settings such as `self.table_name` and `self.ignored_columns` are respected wherever they appear in the class.

- Every `string` and `text` column is included.
- Columns declared with `serialize` or `store` are included, but their values are objects rather than strings, so they're left unchanged.
- The single table inheritance column (`type` by default) is skipped. STI subclasses use their parent's normalizations.
- Columns in `ignored_columns` are skipped.
- On an abstract class (such as `ApplicationRecord` itself) the methods do nothing.
- Defining a model doesn't touch the database, so the app boots and eager loads even when the database isn't available. That means tasks like `db:create`, `db:migrate` and `assets:precompile` work before the schema exists.
- When the schema is reloaded (for example after `reset_column_information`), any new string or text columns are picked up.

Note: Because the gem only adds its normalizations once the columns are known they aren't included in a model's `normalized_attributes` until the schema has loaded. Ensure `Model.load_schema` has been called first if you need the full list of normalized attributes for a model.

## Behaviour

Because this is built on Rails' `normalizes`, the standard
[normalization rules](https://api.rubyonrails.org/classes/ActiveRecord/Normalization/ClassMethods.html) apply:

- Normalisation is applied when an attribute is assigned or updated, so you'll see the normalized value straight away, before the record is saved or validated.
- Finders are normalized too. `User.where(name: "  Alice ")` and `User.find_by(name: "  Alice ")` look
  up `"Alice"`. You can call `User.normalize_value_for(:name, "  Alice ")` to see what a value would become.
- Existing rows are only normalized when an attribute is assigned again. To clean up data that's already stored, use the [Rake task](#normalizing-existing-records) below.

## Normalizing Existing Records

Adding the gem doesn't change rows that are already in your database. The gem includes a Rake task that goes through every
model with normalized attributes and saves any values that would change:

```bash
bin/rails db:normalize_existing_records
```

The task:

- eager loads the app and processes each concrete model whose table exists, in alphabetical order
- applies **every** normalization registered on each model, including ones your app declares with `normalizes`, not only the ones from this gem
- writes changes with `update_columns`, so validations and callbacks don't run and `updated_at` isn't touched
- loads records in batches with `find_each`, and prints a count of updated records for each model

## Caveats and Limitations

- **Database defaults.** Column defaults (for example Devise's `email` and `encrypted_password`, which default to `""`)
  aren't normalized when a record is built. A new `User` still starts with `email == ""` until a value is assigned.
- **Required columns.** Assigning `""` to a `null: false` column now gives `nil`, so the database rejects it if
  nothing else catches it first. Pair such columns with a `presence` validation, which Devise already does for its
  own columns, to get a validation error rather than a `NOT NULL` exception.
- **No per-column opt-out.** The methods always cover every string and text column. To leave a model out completely,
  inherit it from a class that doesn't call them, or don't use the `inherited` hook and call the methods in each
  model that needs them.
- **Raw SQL.** Values written with SQL strings (`connection.execute`, or a string passed to `update_all`) aren't
  normalized. Writes that pass a hash of values are, because Rails also normalizes values as it serializes them
  for the database. That includes `update_columns`, `update_column`, `update_all`, `insert_all` and `upsert_all`.

## Development

After checking out the repo, run `bin/setup` to install dependencies, and `bin/console` for an interactive prompt.

`bundle exec rake` runs the tests and then [Standard](https://github.com/standardrb/standard) linting. CI runs the same task on every push and every pull request. To run them separately, use `bundle exec rake test` and `bundle exec rake standard`.

The tests use Minitest with an in-memory SQLite database, so they don't need a Rails app or a database server.

CI also runs the tests against the oldest supported Active Record version, 7.2. To do the same locally:

```bash
BUNDLE_GEMFILE=gemfiles/rails_7_2.gemfile bundle install
BUNDLE_GEMFILE=gemfiles/rails_7_2.gemfile bundle exec rake test
```

### Releasing a New Version

The gem is installed from Git tags, not RubyGems. The release process is:

1. Update `ActiveRecordNormalizers::VERSION` in `lib/active_record_normalizers/version.rb`.
2. Add an entry to [CHANGELOG.md](CHANGELOG.md).
3. Commit, then tag the commit, e.g. `git tag v0.1.4 && git push origin main --tags`.
4. Update the `tag:` in the Gemfile of each app using the gem, and run `bundle update active_record_normalizers`.

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/mikej/active_record_normalizers.

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).
