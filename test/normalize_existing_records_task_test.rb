# frozen_string_literal: true

require_relative "test_helper"
require "rake"

# The task is written for a Rails app: it depends on :environment and calls
# Rails.application.eager_load!. Stand in for both so it can run here.
module Rails
  def self.application
    @application ||= Object.new.tap { |app| app.define_singleton_method(:eager_load!) {} }
  end
end

class NormalizeExistingRecordsTaskTest < Minitest::Test
  def setup
    Person.delete_all
    @rake = Rake::Application.new
    Rake.application = @rake
    Rake::Task.define_task(:environment)
    load File.expand_path("../lib/tasks/normalize_existing_records.rake", __dir__)
  end

  def test_normalizes_values_already_in_the_database
    # Every Active Record write path normalizes (update_columns and update_all
    # included), so store the unnormalized values with raw SQL.
    person = Person.create!(name: "Alice", bio: "Bio")
    write_raw(person, name: "\u00A0 Alice ", bio: "   ")
    untouched = Person.create!(name: "Bob")

    out, _err = capture_io { @rake["db:normalize_existing_records"].invoke }

    person.reload
    assert_equal "Alice", person.name
    assert_nil person.bio
    assert_equal "Bob", untouched.reload.name
    assert_match(/Processing Person\.\.\. Done\. Updated 1 records\./, out)
    assert_match(/Normalization complete\./, out)
  end

  private

  def write_raw(record, values)
    sql = ActiveRecord::Base.sanitize_sql_array(
      ["UPDATE people SET name = ?, bio = ? WHERE id = ?", values[:name], values[:bio], record.id]
    )
    ActiveRecord::Base.connection.execute(sql)
  end
end
