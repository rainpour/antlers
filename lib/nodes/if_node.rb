# frozen_string_literal: true

require_relative '../interfaces/branch_node'
require_relative '../modules/props'
require_relative '../modules/variables'

module Antlers
  # Shows its children when its value is true, like <{ if: @user }> ... <{ :if }>. An <{ else: }> in it starts what
  # shows when it's false instead.
  class IfNode < BranchNode
    include Props
    include Variables

    DEF_KEY = :if_def
    END_KEY = :if_end
    ELSE_KEY = :if_else

    def initialize(name:, value:, props: [], children: [])
      super(name:, props:, children:)

      @value = value
      @shown = @children
      @otherwise = nil
    end

    # An <{ else: }> starts what shows when it's false, rather than opening anything.
    def divider?(segment)
      segment.is_a?(Hash) && segment.key?(ELSE_KEY)
    end

    def divide(_segment)
      raise Parser::ParserError, 'An if has one else at most' if @otherwise

      @children = @otherwise = []
    end

    def render(current_binding: nil, parent_binding: nil, slot_node: nil, context: {})
      children = @shown
      children = @otherwise || [] unless shown?(evaluate(value: @value, current_binding:, escape: false))

      children.map { |child| child.render(current_binding:, parent_binding:, slot_node:, context:) || '' }.join
    end

    def compile(compiler)
      compiler.emit("if Antlers::Compiler::Runtime.shown?(#{compiler.expression(@value)})")
      @shown.each { it.compile(compiler) }
      if @otherwise
        compiler.emit('else')
        @otherwise.each { it.compile(compiler) }
      end
      compiler.emit('end')
    end

    private

    # Whether its value shows its children: like Ruby's truthiness, except that a blank string, like '' or ' ', is false.
    def shown?(value)
      return value.strip != '' if value.is_a?(String)

      value
    end

    class << self
      def match?(segment:)
        segment[DEF_KEY]
      end

      def build(segment:, **)
        new(name: segment[DEF_KEY], value: segment[DEF_KEY])
      end
    end
  end
end
