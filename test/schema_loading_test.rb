# frozen_string_literal: true

require_relative "test_helper"

# Normalizers look up a model's columns when Active Record loads its schema,
# not when the class is defined. These tests define fresh models so they can
# check what happens before and after the schema loads.
class SchemaLoadingTest < Minitest::Test
  def setup
    @defined_constants = []
    @created_tables = []
  end

  def teardown
    @defined_constants.each { |name| Object.send(:remove_const, name) }
    @created_tables.each { |table| connection.drop_table(table, if_exists: true) }
  end

  def test_defining_a_model_does_not_query_the_database
    create_table(:quiet_models) { |t| t.string :name }

    queries = capture_queries do
      define_model(:QuietModel) {}
    end

    assert_empty queries
    assert_equal "Quiet", QuietModel.new(name: " Quiet ").name
  end

  def test_table_name_set_in_the_class_body_is_used_even_if_the_guessed_table_exists
    create_table(:renamed_models) { |t| t.string :guessed_column }
    create_table(:actual_table) { |t| t.string :name }

    define_model(:RenamedModel) { self.table_name = "actual_table" }

    assert_equal "Alice", RenamedModel.new(name: " Alice ").name
    assert_equal ["id", "name"], RenamedModel.attribute_names
  end

  def test_columns_added_later_are_picked_up_after_reset_column_information
    create_table(:growing_models) { |t| t.string :name }
    define_model(:GrowingModel) {}
    assert_equal "a", GrowingModel.new(name: " a ").name

    connection.add_column(:growing_models, :colour, :string)
    GrowingModel.reset_column_information

    assert_equal "red", GrowingModel.new(colour: " red ").colour
    assert_equal "a", GrowingModel.new(name: " a ").name
  end

  def test_reloading_the_schema_does_not_register_normalizations_twice
    create_table(:reloaded_models) { |t| t.string :name }
    define_model(:ReloadedModel) {}
    ReloadedModel.load_schema
    registered = ReloadedModel.normalized_string_and_text_columns

    3.times { ReloadedModel.reset_column_information && ReloadedModel.load_schema }

    assert_equal registered, ReloadedModel.normalized_string_and_text_columns
    assert_equal({blank_strings_to_nil: ["name"], strip_leading_and_trailing_whitespace: ["name"]}, registered)
  end

  def test_ignored_columns_are_not_normalized
    create_table(:ignoring_models) do |t|
      t.string :name
      t.string :legacy
    end

    define_model(:IgnoringModel) { self.ignored_columns = ["legacy"] }

    assert_equal [:name], IgnoringModel.tap(&:load_schema).normalized_attributes.to_a
    refute_includes IgnoringModel.attribute_names, "legacy"
  end

  def test_abstract_class_declared_in_the_class_body_passes_normalizers_to_its_subclasses
    create_table(:concrete_models) { |t| t.string :name }

    define_model(:IntermediateRecord) { self.abstract_class = true }
    define_constant(:ConcreteModel, Class.new(IntermediateRecord))

    assert_equal "x", ConcreteModel.new(name: " x ").name
    assert_nil ConcreteModel.new(name: " ").name
  end

  def test_sti_subclasses_reuse_the_parents_normalizations
    create_table(:vehicles) do |t|
      t.string :type
      t.string :name
    end
    define_model(:Vehicle) {}
    define_constant(:Car, Class.new(Vehicle))

    assert_equal "Mini", Car.new(name: " Mini ").name
    assert_equal Vehicle.normalized_string_and_text_columns, Car.normalized_string_and_text_columns
  end

  def test_normalizers_added_after_the_schema_has_loaded_still_apply
    create_table(:late_models) { |t| t.string :name }
    define_constant(:LateModel, Class.new(ActiveRecord::Base) {
      include ActiveRecordNormalizers::NormalizesBlankStringsToNil
    })
    LateModel.load_schema

    LateModel.add_normalization_of_blank_strings_to_nil

    assert_nil LateModel.new(name: " ").name
  end

  def test_anonymous_subclasses_can_be_defined
    create_table(:anonymous_records) { |t| t.string :name }

    klass = Class.new(TestRecord) { self.table_name = "anonymous_records" }

    assert_equal "x", klass.new(name: " x ").name
  end

  def test_missing_table_still_raises_the_usual_error_when_used
    define_model(:NoTableModel) {}

    assert_raises(ActiveRecord::StatementInvalid) { NoTableModel.new }
  end

  private

  def connection
    ActiveRecord::Base.connection
  end

  def create_table(name, &block)
    connection.create_table(name, force: true, &block)
    @created_tables << name
  end

  # Defines `class Name < TestRecord` the way app code does, so the inherited
  # hook runs before the class body.
  def define_model(name, &body)
    Object.class_eval("class #{name} < TestRecord; end", __FILE__, __LINE__)
    @defined_constants << name
    klass = Object.const_get(name)
    klass.class_eval(&body)
    klass
  end

  def define_constant(name, value)
    Object.const_set(name, value)
    @defined_constants << name
    value
  end

  def capture_queries(&block)
    queries = []
    callback = ->(*, payload) { queries << payload[:sql] unless payload[:name] == "SCHEMA" && payload[:sql].nil? }
    ActiveSupport::Notifications.subscribed(callback, "sql.active_record", &block)
    queries
  end
end
