# frozen_string_literal: true

require 'cgi/escape'
require_relative '../interfaces/leaf_node'
require_relative '../modules/variables'
require_relative '../antlers/translations'
require_relative '../support/queries'
require_relative '../support/attribute'

module Antlers
  class VarNode < LeafNode
    include Variables

    # An expression in a symbol's or a string's text, like {@email} in "We've emailed a receipt to {@email}".
    PLACEHOLDER = /(\{[^{}]+\})/

    attr_reader :value

    def initialize(value:, name: :var, raw: false, attribute: nil)
      super(name:)

      @value = value
      @raw = raw
      @attribute = attribute
      @translatable = Queries.translatable?(value.strip)
      @symbol = value.strip.start_with?(':')
    end

    def render(current_binding: nil, parent_binding: nil, slot_node: nil, context: {})
      return Attribute.html(@attribute, result(value: @value, current_binding:)) if @attribute && !@translatable
      return evaluate(value: @value, current_binding:, escape: !@raw).to_s unless @translatable

      text = translated(current_binding:)
      return %( #{@attribute}="#{text}") if @attribute

      text
    end

    # The string or symbol in the locale with its expressions filled in and escaped unless raw.
    def translated(current_binding:)
      result = Translations.translate(result(value: @value, current_binding:)).to_s
      return interpolate(result, current_binding:) if @symbol || result.match?(PLACEHOLDER)

      @raw ? result : CGI.escapeHTML(result)
    end

    # A symbol's text with each expression in it, like {@email}, read in the template's scope and escaped as it would be
    # in the template, and the text around them escaped too.
    def interpolate(text, current_binding:)
      text.split(PLACEHOLDER).map do |part|
        next evaluate(value: part[1..-2].strip, current_binding:, escape: !@raw).to_s if part.match?(/\A#{PLACEHOLDER}\z/)
        next part if @raw

        CGI.escapeHTML(part)
      end.join
    end

    # A translated string or symbol renders itself, as it reads the locale as it renders.
    def compile(compiler)
      return super if @translatable
      return compiler.attribute(@attribute, @value) if @attribute

      compiler.output(@value, raw: @raw)
    end

    class << self
      def match?(segment:)
        segment[:var] || segment[:raw_var]
      end

      def build(segment:, **)
        new(value: segment[:var] || segment[:raw_var], raw: !segment[:raw_var].nil?, attribute: segment[:attribute])
      end
    end
  end
end
