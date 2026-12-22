module ActiveRecordNormalizers
  module NormalizesBlankStringsToNil
    extend ActiveSupport::Concern
    include ActiveRecordNormalizers::StringAndTextAttributes

    # Only strings are changed. A column declared with `serialize` or `store`
    # holds an object in Ruby, which is left alone.
    NORMALIZER = ->(value) { value.is_a?(String) ? value.presence : value }

    class_methods do
      def add_normalization_of_blank_strings_to_nil
        add_string_and_text_normalizer(:blank_strings_to_nil, NORMALIZER)
      end
    end
  end
end
