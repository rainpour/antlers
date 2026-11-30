# frozen_string_literal: true

require 'lownode'

module RBX
  class IfElseNode < LowNode
    def initialize(event:, boolean:, inner: true)
      @boolean = boolean
      @inner = inner
    end

    def render
      <{ if: @boolean }>
        <p>Yes</p>
      <{ else: }>
        <{ if: @inner }><p>No</p><{ else: }><p>Not at all</p><{ :if }>
      <{ :if }>
    end
  end
end
