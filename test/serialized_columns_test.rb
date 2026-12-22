# frozen_string_literal: true

require_relative "test_helper"

# Columns declared with `serialize` or `store` hold objects in Ruby, not
# strings. The normalizers only change strings, so these values must reach the
# database unchanged.
class SerializedColumnsTest < Minitest::Test
  def setup
    SerializedRecord.delete_all
  end

  def test_serialized_objects_are_left_alone
    record = SerializedRecord.create!(details: SerializedRecord::Details.new(5))

    assert_equal 5, record.reload.details.amount
  end

  def test_empty_serialized_array_is_not_turned_into_nil
    record = SerializedRecord.new(tags: [])

    assert_equal [], record.tags
    record.tags << "x"
    assert_equal ["x"], record.tags
  end

  def test_empty_store_is_not_turned_into_nil
    assert_equal({}, SerializedRecord.new(prefs: {}).prefs)
  end

  def test_store_values_are_saved
    record = SerializedRecord.create!(colour: "red")

    assert_equal "red", record.reload.colour
  end

  def test_plain_string_columns_on_the_same_model_are_still_normalized
    assert_equal "Alice", SerializedRecord.new(name: " Alice ").name
    assert_nil SerializedRecord.new(name: " ").name
  end
end
