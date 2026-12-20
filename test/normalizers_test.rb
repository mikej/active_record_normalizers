# frozen_string_literal: true

require_relative "test_helper"

class NormalizersTest < Minitest::Test
  def setup
    Person.delete_all
  end

  def test_blank_strings_become_nil
    ["", " ", "   ", "\t\n", "\r\n"].each do |value|
      assert_nil Person.new(name: value).name, "expected #{value.inspect} to become nil"
    end
  end

  def test_nil_stays_nil
    assert_nil Person.new(name: nil).name
  end

  def test_leading_and_trailing_whitespace_is_stripped
    assert_equal "Alice", Person.new(name: "  Alice  ").name
    assert_equal "Alice", Person.new(name: "\tAlice\n").name
  end

  def test_inner_whitespace_is_kept
    assert_equal "Alice  Smith", Person.new(name: " Alice  Smith ").name
    assert_equal "Alice\u00A0Smith", Person.new(name: "Alice\u00A0Smith").name
  end

  def test_unicode_whitespace_is_stripped
    {
      "\u00A0Alice\u00A0" => "non-breaking space",
      "\u2003Alice\u2003" => "em space",
      "\u3000Alice\u3000" => "ideographic space",
      "\u0085Alice\u0085" => "next line",
      " \u00A0 Alice \u00A0 " => "mixed ASCII and Unicode whitespace"
    }.each do |value, description|
      assert_equal "Alice", Person.new(name: value).name, "expected #{description} to be stripped"
    end
  end

  def test_strings_of_only_unicode_whitespace_become_nil
    assert_nil Person.new(name: "\u00A0\u3000").name
  end

  def test_null_bytes_are_stripped_like_string_strip
    assert_equal "Alice", Person.new(name: "\0Alice\0").name
  end

  def test_zero_width_characters_are_not_treated_as_whitespace
    # Neither Ruby nor ActiveSupport's blank? treats these as whitespace.
    assert_equal "\u200BAlice", Person.new(name: "\u200BAlice").name
  end

  def test_text_columns_are_normalized
    assert_equal "Likes tea.", Person.new(bio: "  Likes tea.\n").bio
    assert_nil Person.new(bio: "  \n ").bio
  end

  def test_non_string_columns_are_not_normalized
    assert_equal [:bio, :name], Person.normalized_attributes.to_a.sort
    assert_equal 42, Person.new(age: " 42 ").age
  end

  def test_sti_inheritance_column_is_not_normalized
    refute_includes Person.normalized_attributes.to_a, :type
  end

  def test_sti_subclasses_are_normalized
    employee = Employee.create!(name: "  Bob ")

    assert_equal "Bob", employee.reload.name
    assert_equal "Employee", employee.type
  end

  def test_normalized_value_is_saved
    person = Person.create!(name: "  Alice ", bio: " ")
    person.reload

    assert_equal "Alice", person.name
    assert_nil person.bio
  end

  def test_query_values_are_normalized
    Person.create!(name: "Alice")

    assert_equal "Alice", Person.find_by(name: "\u00A0 Alice ")&.name
    assert_equal 1, Person.where(name: "  Alice  ").count
    assert_equal "Alice", Person.normalize_value_for(:name, "  Alice ")
  end

  def test_abstract_class_is_left_alone
    assert_empty TestRecord.normalized_attributes
  end

  def test_model_without_a_table_does_not_raise
    assert_empty Ghost.normalized_attributes
  end

  def test_custom_table_name_works_when_methods_are_called_in_the_class_body
    thing = LegacyThing.new(name: "\u00A0Widget ")

    assert_equal "Widget", thing.name
    assert_nil LegacyThing.new(name: " ").name
  end

  def test_strip_only_leaves_whitespace_only_strings_unchanged
    assert_equal "Alice", StripOnlyRecord.new(name: "\u00A0Alice ").name
    assert_equal "   ", StripOnlyRecord.new(name: "   ").name
  end

  def test_blank_only_does_not_strip
    assert_equal " Alice ", BlankOnlyRecord.new(name: " Alice ").name
    assert_nil BlankOnlyRecord.new(name: " ").name
  end
end
