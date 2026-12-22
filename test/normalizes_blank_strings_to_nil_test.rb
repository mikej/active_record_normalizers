# frozen_string_literal: true

require_relative "test_helper"

# NormalizesBlankStringsToNil on its own, without
# StripsLeadingAndTrailingWhitespaceFromStrings.
class NormalizesBlankStringsToNilTest < Minitest::Test
  def test_blank_strings_become_nil
    ["", " ", "   ", "\t\n", "\r\n"].each do |value|
      assert_nil BlankOnlyRecord.new(name: value).name, "expected #{value.inspect} to become nil"
    end
  end

  def test_strings_of_only_unicode_whitespace_become_nil
    # ActiveSupport's blank? recognises Unicode whitespace.
    assert_nil BlankOnlyRecord.new(name: "\u00A0\u3000").name
  end

  def test_nil_stays_nil
    assert_nil BlankOnlyRecord.new(name: nil).name
  end

  def test_non_blank_strings_are_left_unchanged
    # Stripping is StripsLeadingAndTrailingWhitespaceFromStrings's job.
    [" Alice ", "\u00A0Alice\u00A0", "\0", "\u200B"].each do |value|
      assert_equal value, BlankOnlyRecord.new(name: value).name, "expected #{value.inspect} to be unchanged"
    end
  end

  def test_text_columns_are_normalized
    assert_nil BlankOnlyRecord.new(bio: "  \n ").bio
  end

  def test_query_values_are_normalized
    BlankOnlyRecord.delete_all
    BlankOnlyRecord.create!(name: nil)

    assert_equal (NORMALIZED_NIL_QUERIES_MATCH_NULL ? 1 : 0), BlankOnlyRecord.where(name: " ").count
    assert_nil BlankOnlyRecord.normalize_value_for(:name, " ")
  end
end
