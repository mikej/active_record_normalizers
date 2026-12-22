# frozen_string_literal: true

require_relative "test_helper"

# Both normalizers together, as set up in the README.
class CombinedNormalizersTest < Minitest::Test
  def setup
    Person.delete_all
  end

  def test_blank_strings_become_nil_and_others_are_stripped
    assert_nil Person.new(name: "   ").name
    assert_nil Person.new(name: "\u00A0\u3000").name
    assert_equal "Alice", Person.new(name: "\u00A0Alice ").name
  end

  def test_normalized_values_are_saved
    person = Person.create!(name: "  Alice ", bio: " ")
    person.reload

    assert_equal "Alice", person.name
    assert_nil person.bio
  end

  def test_query_values_are_normalized
    Person.create!(name: "Alice")
    Person.create!(name: nil)

    assert_equal "Alice", Person.find_by(name: "\u00A0 Alice ")&.name
    assert_equal (NORMALIZED_NIL_QUERIES_MATCH_NULL ? 1 : 0), Person.where(name: " ").count
    assert_equal "Alice", Person.normalize_value_for(:name, "  Alice ")
    assert_nil Person.normalize_value_for(:name, "  ")
  end
end
