# frozen_string_literal: true

require_relative '../lexemes/var_lexeme'

module Antlers
  class LexerError < StandardError; end

  class Lexer
    # Only matches when the rest of the segment has balanced quotes, so title='A title = good' isn't split inside its quotes.
    OUTSIDE_QUOTES = /(?=(?:[^'"]|'[^']*'|"[^"]*")*\z)/
    PROPS = /(=)#{OUTSIDE_QUOTES}|\s+#{OUTSIDE_QUOTES}/
    DELIMITERS = /(#{Regexp.union('<{', '}>')})/
    # A string with a variable in it, like {"How {@domain} answers bots"}, is kept whole so it translates as one.
    STRING_WITH_VARIABLES = /\{"[^"]*\{[^"]*"\}/
    VAR_DELIMITERS = /(#{STRING_WITH_VARIABLES}|#{Regexp.union('<{', '}>', '{', '}')})/
    # Keywords are compiled once for each set of lexemes, as a lexer's made for each template.
    KEYWORDS = Hash.new { |keywords, words| keywords[words] = /(?<!\S)(#{Regexp.union(words)})(?!\S)#{OUTSIDE_QUOTES}/ }
    # The start of an attribute whose whole value is a variable, like ' disabled="' in <input disabled="{@locked}">.
    ATTRIBUTE_START = /\s([a-zA-Z_:][-\w:.]*)="\z/

    def initialize(lexeme_types:)
      @lexeme_types = lexeme_types.to_a
      @var_lexeme = @lexeme_types.find { it == VarLexeme }

      @delimiters = DELIMITERS
      @delimiters = VAR_DELIMITERS if @var_lexeme
      @keywords = KEYWORDS[@lexeme_types.flat_map { |lexeme| lexeme.const_get(:KEYWORDS) }]
      @cursor = 0
    end

    def parse(template:)
      @cursor = 0
      sequence = []

      # Split on delimiters and retain capture groups.
      # Whitespace inside the template is kept, but not around it, like the indentation of a template in a method body.
      segments = template.strip.split(@delimiters)

      until segments[@cursor].nil?
        if @var_lexeme && segments[@cursor].match?(/\A#{STRING_WITH_VARIABLES}\z/)
          sequence << @var_lexeme.lexeme(segment: segments[@cursor][1..-2], raw: false)
          @cursor += 1
        elsif (segment = antlers_segment(segments:))
          sequence << antlers_lexeme(segment:, segments:)
          # Skipping: ['{', 'expression', '}']
          # Skipping: ['<{', 'name + props + keywords', '}>']
          @cursor += 3
        else
          segment = segments[@cursor]
          sequence << segment unless segment.empty?
          @cursor += 1
        end
      end

      fold_attributes(sequence)
    end

    private

    # Turns name="{var}" into one attribute so it can be left out when the variable is nil or false.
    def fold_attributes(sequence)
      sequence.each_index do |index|
        before, variable, after = sequence[index, 3]
        name = whole_value?(variable, after) && before.is_a?(String) && before[ATTRIBUTE_START, 1]
        next unless name

        variable[:attribute] = name
        sequence[index] = before.sub(ATTRIBUTE_START, '')
        sequence[index + 2] = after.delete_prefix('"')
      end
      sequence.reject { it.is_a?(String) && it.empty? }
    end

    # A variable that fills an attribute's quotes, so the text after it starts with the closing quote.
    def whole_value?(variable, after)
      variable.is_a?(Hash) && variable[:var] && after.is_a?(String) && after.start_with?('"')
    end

    def antlers_segment(segments:)
      next_segment = segments[@cursor + 1]
      return nil unless next_segment && (segments[@cursor] == '<{' || brackets?(segments:))

      next_segment
    end

    def antlers_lexeme(segment:, segments:)
      segment = segment.strip
      return @var_lexeme.lexeme(segment:, raw: false) if @var_lexeme && brackets?(segments:)

      name, props, keywords = parse_antlers_segment(segment:)

      # The segment is the directive as it's written, for a lexeme that reads it its own way.
      lexeme = @lexeme_types.find { it.match?(name:, keywords:, segment:) }
      return lexeme.lexeme(name:, props:, keywords:, segment:) if lexeme

      return @var_lexeme.lexeme(segment:, raw: true) if @var_lexeme && deerheads?(segments:)

      raise LexerError, "Unrecognised syntax: '#{segment}'"
    end

    # Keywords are whole words, so a name like "Plain::Card" isn't split on the "in:" in it.
    # Props are split into tokens like ['title', '=', "'A title'", 'size', '=', '2'].
    def parse_antlers_segment(segment:)
      name_and_props, *keywords = segment.split(@keywords)
      name, *props = name_and_props.split(PROPS).reject(&:empty?)
      [name, props, parse_keywords(keywords:)]
    end

    def parse_keywords(keywords:)
      key_values = {}

      while (keyword = keywords.shift)
        keyword.strip!
        value = keyword.end_with?(':') && value?(keywords.first) ? keywords.shift.strip : nil
        key_values[keyword] = value
      end

      key_values
    end

    def value?(string)
      # Support keywords without a value like "<{ form: }>" whose value will become an empty string.
      string = string.to_s.strip
      !string.empty? && !(string.start_with?(':') || string.end_with?(':'))
    end

    def brackets?(segments:)
      first, _, last = segments[@cursor..@cursor + 3].map(&:strip)
      first == '{' && last == '}'
    end

    def deerheads?(segments:)
      first, _, last = segments[@cursor..@cursor + 3].map(&:strip)
      first == '<{' && last == '}>'
    end
  end
end
