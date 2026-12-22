module ActiveRecordNormalizers
  module StripsLeadingAndTrailingWhitespaceFromStrings
    extend ActiveSupport::Concern
    include ActiveRecordNormalizers::StringAndTextAttributes

    LEADING_OR_TRAILING_WHITESPACE = /\A[[:space:]\0]+|[[:space:]\0]+\z/

    class_methods do
      def add_stripping_of_leading_and_trailing_whitespace_from_strings
        return if abstract_class?

        attributes = string_and_text_column_names
        return if attributes.empty?

        # use a regex instead of String#strip so we can remove Unicode whitespace characters
        # matched by [[:space:]] in addition to ASCII whitespace.
        normalizes(
          *attributes,
          with: ->(value) { value.present? ? value.gsub(LEADING_OR_TRAILING_WHITESPACE, "") : value }
        )
      end
    end
  end
end
