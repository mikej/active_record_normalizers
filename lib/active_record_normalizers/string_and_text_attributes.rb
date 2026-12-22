module ActiveRecordNormalizers
  # Common code for normalizers that apply to every string and text column.
  #
  # Adding a normalizer only registers that the model should use that normalization.
  # The columns are looked up when Active Record loads the model's schema, which happens
  # lazily the first time it's needed or when Model.load_schema is called explicitly.
  # By then the class body has run, so a custom `self.table_name` or `self.ignored_columns`
  # is taken into account. The schema is loaded again after `reset_column_information`,
  # so new columns are picked up too.
  module StringAndTextAttributes
    extend ActiveSupport::Concern

    ERRORS_READING_COLUMNS = [
      ActiveRecord::NoDatabaseError,
      ActiveRecord::StatementInvalid,
      ActiveRecord::ConnectionNotEstablished
    ].freeze

    included do
      # [[key, normalizer], ...] in the order they were added.
      class_attribute :string_and_text_normalizers, instance_accessor: false, instance_predicate: false, default: []
      # { key => [column names already registered with `normalizes`] }
      class_attribute :normalized_string_and_text_columns, instance_accessor: false, instance_predicate: false, default: {}
    end

    class_methods do
      private

      def add_string_and_text_normalizer(key, normalizer)
        return if abstract_class?
        return if string_and_text_normalizers.any? { |existing_key, _| existing_key == key }

        self.string_and_text_normalizers = string_and_text_normalizers + [[key, normalizer]]

        # If the schema has already been loaded, don't wait for it to load again.
        apply_string_and_text_normalizers if schema_loaded?
      end

      def load_schema!
        # Adding normalizations via `normalizes` clears any loaded schema (the
        # schema includes how each attribute converts values, which is what
        # `normalizes` changes), and `load_schema` in Rails marks the schema as
        # loaded as soon as `load_schema!` returns. So call
        # `apply_string_and_text_normalizers`, which uses `normalizes`, before
        # super loads the schema, not after. Done in the other order, calls to
        # `normalizes` would wipe the schema that super has just loaded, leaving
        # the model marked as loaded but with no schema.
        apply_string_and_text_normalizers
        super
      end

      def apply_string_and_text_normalizers
        return if string_and_text_normalizers.empty?

        column_names = string_and_text_column_names
        return if column_names.empty?

        string_and_text_normalizers.each do |key, normalizer|
          already_normalized = normalized_string_and_text_columns.fetch(key, [])
          new_column_names = column_names - already_normalized
          next if new_column_names.empty?

          normalizes(*new_column_names, with: normalizer)
          self.normalized_string_and_text_columns =
            normalized_string_and_text_columns.merge(key => already_normalized + new_column_names)
        end
      end

      # Reads the columns from the schema cache rather than `columns`, which
      # would try to load the schema again while it's being loaded.
      def string_and_text_column_names
        return [] if table_name.nil?

        connection_pool.with_connection { |connection| connection.schema_cache.columns_hash(table_name) }
          .values
          .select { |column| column.type.in?([:string, :text]) }
          .reject { |column| column.name == inheritance_column } # avoids STI column
          .reject { |column| ignored_columns.include?(column.name) }
          .map(&:name)
      rescue *ERRORS_READING_COLUMNS
        []
      end
    end
  end
end
