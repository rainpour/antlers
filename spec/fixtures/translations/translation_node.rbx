# frozen_string_literal: true

require 'lownode'

module RBX
  class TranslationNode < LowNode
    def render
      <div>
        <{ translation: 'en' }>
          <p>Flour, water, salt and time.</p>
        <{ translation: 'de' }>
          <p>Mehl, Wasser, Salz und Zeit.</p>
          <{ if: true }><em>Gut</em><{ :if }>
        <{ :translation }>
      </div>
      <{ translation: 'fr' }><p>Seulement</p><{ :translation }>
    end
  end
end
