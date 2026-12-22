# frozen_string_literal: true

require_relative "test_helper"

# StripsLeadingAndTrailingWhitespaceFromStrings on its own, without
# NormalizesBlankStringsToNil.
class StripsLeadingAndTrailingWhitespaceTest < Minitest::Test
  def test_leading_and_trailing_whitespace_is_stripped
    assert_equal "Alice", StripOnlyRecord.new(name: "  Alice  ").name
    assert_equal "Alice", StripOnlyRecord.new(name: "\tAlice\n").name
    assert_equal "Alice", StripOnlyRecord.new(name: "\r\nAlice\r\n").name
  end

  def test_inner_whitespace_is_kept
    assert_equal "Alice  Smith", StripOnlyRecord.new(name: " Alice  Smith ").name
    assert_equal "Alice\u00A0Smith", StripOnlyRecord.new(name: "Alice\u00A0Smith").name
  end

  def test_unicode_whitespace_is_stripped
    {
      "\u00A0Alice\u00A0" => "non-breaking space",
      "\u2003Alice\u2003" => "em space",
      "\u3000Alice\u3000" => "ideographic space",
      "\u0085Alice\u0085" => "next line",
      " \u00A0 Alice \u00A0 " => "mixed ASCII and Unicode whitespace"
    }.each do |value, description|
      assert_equal "Alice", StripOnlyRecord.new(name: value).name, "expected #{description} to be stripped"
    end
  end

  def test_null_bytes_are_stripped_like_string_strip
    assert_equal "Alice", StripOnlyRecord.new(name: "\0Alice\0").name
  end

  def test_zero_width_characters_are_not_treated_as_whitespace
    # Neither Ruby nor ActiveSupport's blank? treats these as whitespace.
    assert_equal "\u200BAlice", StripOnlyRecord.new(name: "\u200BAlice").name
  end

  def test_blank_strings_are_left_unchanged
    # Turning these into nil is NormalizesBlankStringsToNil's job.
    ["", "   ", "\t\n", "\u00A0\u3000"].each do |value|
      assert_equal value, StripOnlyRecord.new(name: value).name, "expected #{value.inspect} to be unchanged"
    end
  end

  def test_nil_stays_nil
    assert_nil StripOnlyRecord.new(name: nil).name
  end

  def test_text_columns_are_stripped
    assert_equal "Likes tea.", StripOnlyRecord.new(bio: "  Likes tea.\n").bio
  end

  def test_query_values_are_stripped
    StripOnlyRecord.delete_all
    StripOnlyRecord.create!(name: "Alice")

    assert_equal 1, StripOnlyRecord.where(name: "\u00A0 Alice ").count
    assert_equal "Alice", StripOnlyRecord.normalize_value_for(:name, "  Alice ")
  end
end
