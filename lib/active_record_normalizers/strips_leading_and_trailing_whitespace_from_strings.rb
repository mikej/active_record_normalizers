module ActiveRecordNormalizers
  module StripsLeadingAndTrailingWhitespaceFromStrings
    extend ActiveSupport::Concern
    include ActiveRecordNormalizers::StringAndTextAttributes

    # Unlike String#strip, which only removes ASCII whitespace and null bytes,
    # [[:space:]] also matches Unicode whitespace such as non-breaking spaces
    # (U+00A0). It's the same character class ActiveSupport's blank? uses.
    LEADING_OR_TRAILING_WHITESPACE = /\A[[:space:]\0]+|[[:space:]\0]+\z/

    class_methods do
      def add_stripping_of_leading_and_trailing_whitespace_from_strings
        return if abstract_class?

        attributes = string_and_text_column_names
        return if attributes.empty?

        normalizes(
          *attributes,
          with: ->(value) { value.present? ? value.gsub(LEADING_OR_TRAILING_WHITESPACE, "") : value }
        )
      end
    end
  end
end
