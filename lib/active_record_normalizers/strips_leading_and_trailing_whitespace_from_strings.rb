module ActiveRecordNormalizers
  module StripsLeadingAndTrailingWhitespaceFromStrings
    extend ActiveSupport::Concern
    include ActiveRecordNormalizers::StringAndTextAttributes

    LEADING_OR_TRAILING_WHITESPACE = /\A[[:space:]\0]+|[[:space:]\0]+\z/

    # use a regex instead of String#strip so we can remove Unicode whitespace characters
    # matched by [[:space:]] in addition to ASCII whitespace.
    NORMALIZER = ->(value) { value.present? ? value.gsub(LEADING_OR_TRAILING_WHITESPACE, "") : value }

    class_methods do
      def add_stripping_of_leading_and_trailing_whitespace_from_strings
        add_string_and_text_normalizer(:strip_leading_and_trailing_whitespace, NORMALIZER)
      end
    end
  end
end
