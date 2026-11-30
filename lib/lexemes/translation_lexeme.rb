# frozen_string_literal: true

require_relative '../interfaces/lexeme'

module Antlers
  # A block of a template in one language, like <{ translation: 'de' }> ... <{ :translation }>.
  module TranslationLexeme
    include Lexeme
    extend self

    KEYWORDS = ['translation:', ':translation'].freeze

    def match?(keywords:, **)
      KEYWORDS.include?(keywords.keys.first)
    end

    def lexeme(keywords:, **)
      return { translation_def: keywords['translation:'] } if keywords.key?('translation:')

      { translation_end: NAMELESS_END }
    end
  end
end
