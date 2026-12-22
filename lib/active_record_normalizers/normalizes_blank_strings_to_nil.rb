module ActiveRecordNormalizers
  module NormalizesBlankStringsToNil
    extend ActiveSupport::Concern
    include ActiveRecordNormalizers::StringAndTextAttributes

    NORMALIZER = ->(value) { value.presence }

    class_methods do
      def add_normalization_of_blank_strings_to_nil
        add_string_and_text_normalizer(:blank_strings_to_nil, NORMALIZER)
      end
    end
  end
end
