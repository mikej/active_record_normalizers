# frozen_string_literal: true

require_relative "test_helper"

# Which columns get normalized. Both normalizers determine the columns
# using StringAndTextAttributes.
class ColumnSelectionTest < Minitest::Test
  def setup
    Person.delete_all
  end

  def test_string_and_text_columns_are_normalized
    assert_equal "Alice", Person.new(name: " Alice ").name
    assert_equal "Likes tea.", Person.new(bio: "  Likes tea.\n").bio
  end

  def test_non_string_columns_are_not_normalized
    Person.load_schema # need to load the schema as the gem's normalizations are only added when the schema loads
    assert_equal [:bio, :name], Person.normalized_attributes.to_a.sort
    assert_equal 42, Person.new(age: " 42 ").age
  end

  def test_sti_inheritance_column_is_not_normalized
    Person.load_schema
    assert_includes Person.normalized_attributes.to_a, :name
    refute_includes Person.normalized_attributes.to_a, :type
  end

  def test_sti_subclasses_are_normalized
    employee = Employee.create!(name: "  Bob ")

    assert_equal "Bob", employee.reload.name
    assert_equal "Employee", employee.type
  end

  def test_abstract_class_is_left_alone
    assert_empty TestRecord.normalized_attributes
  end

  def test_model_without_a_table_does_not_raise
    assert_empty Ghost.normalized_attributes
  end

  def test_custom_table_name_set_in_the_class_body_is_used
    thing = LegacyThing.new(name: "\u00A0Widget ")

    assert_equal "Widget", thing.name
    assert_nil LegacyThing.new(name: " ").name
  end
end
