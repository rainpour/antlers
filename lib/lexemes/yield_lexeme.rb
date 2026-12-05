# frozen_string_literal: true

require_relative '../interfaces/lexeme'

module Antlers
  module YieldLexeme
    include Lexeme
    extend self

    # So the lexer reads <{ :slot }> as a keyword rather than a name, which another element could claim.
    KEYWORDS = [':slot'].freeze

    def match?(keywords:, **)
      keywords.keys.include?(':slot')
    end

    def lexeme(**)
      { slot: :default }
    end
  end
end
