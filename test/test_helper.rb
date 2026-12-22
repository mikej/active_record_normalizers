# frozen_string_literal: true

$LOAD_PATH.unshift File.expand_path("../lib", __dir__)

require "active_record"
require "active_record_normalizers"
require "minitest/autorun"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Migration.verbose = false

# Tables have to exist before the models are defined, because the normalizers
# look up a model's columns when they're added.
ActiveRecord::Schema.define do
  create_table :people, force: true do |t|
    t.string :type
    t.string :name
    t.text :bio
    t.integer :age
  end

  create_table :tbl_legacy_things, force: true do |t|
    t.string :name
  end

  create_table :strip_only_records, force: true do |t|
    t.string :name
    t.text :bio
  end

  create_table :blank_only_records, force: true do |t|
    t.string :name
    t.text :bio
  end

  create_table :serialized_records, force: true do |t|
    t.string :name
    t.text :details
    t.text :tags
    t.text :prefs
  end
end

# Mirrors the recommended setup from the README.
class TestRecord < ActiveRecord::Base
  self.abstract_class = true

  include ActiveRecordNormalizers::NormalizesBlankStringsToNil
  include ActiveRecordNormalizers::StripsLeadingAndTrailingWhitespaceFromStrings

  def self.inherited(subclass)
    super
    subclass.add_normalization_of_blank_strings_to_nil
    subclass.add_stripping_of_leading_and_trailing_whitespace_from_strings
  end
end

class Person < TestRecord
end

class Employee < Person
end

class LegacyThing < TestRecord
  self.table_name = "tbl_legacy_things"
end

class Ghost < TestRecord
end

# Models with only one normalizer, so each one's behaviour can be tested on its
# own.
class StripOnlyRecord < ActiveRecord::Base
  include ActiveRecordNormalizers::StripsLeadingAndTrailingWhitespaceFromStrings

  add_stripping_of_leading_and_trailing_whitespace_from_strings
end

class BlankOnlyRecord < ActiveRecord::Base
  include ActiveRecordNormalizers::NormalizesBlankStringsToNil

  add_normalization_of_blank_strings_to_nil
end

# String and text columns whose values are objects in Ruby.
class SerializedRecord < TestRecord
  Details = Struct.new(:amount)

  serialize :details, coder: YAML, type: Details, yaml: {permitted_classes: [Details]}
  serialize :tags, coder: YAML, type: Array
  store :prefs, accessors: [:colour], coder: JSON
end
