# frozen_string_literal: true

require_relative '../interfaces/branch_node'

module Antlers
  # Writing in more than one language that renders in the visitor's. Each <{ translation: 'de' }> starts the next
  # language, like an elsif, and one <{ :translation }> closes them all:
  #   <{ translation: 'en' }> English <{ translation: 'de' }> German <{ :translation }>
  # The one in the visitor's locale renders, or its language for a region like de-AT, or else the first. It's for
  # writing that reads better whole in each language than as separate strings, like a card. Translations don't nest, as
  # a <{ translation: }> inside one starts its next language.
  class TranslationNode < BranchNode
    DEF_KEY = :translation_def
    END_KEY = :translation_end

    def initialize(name:, language:)
      super(name:)

      # Each language's children. The parser adds to the language it's reading, which is @children.
      @languages = { language => @children }
    end

    # Whether a segment starts its next language, rather than opening something inside it.
    def divider?(segment)
      segment.is_a?(Hash) && segment.key?(DEF_KEY)
    end

    def divide(segment)
      @children = @languages[self.class.language_of(segment)] = []
    end

    def render(current_binding: nil, parent_binding: nil, slot_node: nil, context: {})
      @languages.fetch(Translations.choose(@languages.keys)).map do |child|
        child.render(current_binding:, parent_binding:, slot_node:, context:) || ''
      end.join
    end

    def compile(compiler)
      compiler.emit("case Antlers::Translations.choose(#{@languages.keys.inspect})")
      @languages.each do |language, children|
        compiler.emit("when #{language.inspect}")
        children.each { it.compile(compiler) }
      end
      compiler.emit('end')
    end

    class << self
      def match?(segment:)
        segment[DEF_KEY]
      end

      def build(segment:, **)
        language = language_of(segment)
        new(name: language, language:)
      end

      # Its language as written, like 'de', "de" or de.
      def language_of(segment)
        segment[DEF_KEY].to_s.delete(%('")).strip
      end
    end
  end
end
