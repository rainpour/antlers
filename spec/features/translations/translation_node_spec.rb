# frozen_string_literal: true

require_relative '../../../lib/antlers'

dirload('spec/fixtures/translations/translation_node.rbx')

RSpec.describe RBX::TranslationNode do
  def rendered(locale)
    Antlers::Translations.with_locale(locale) { described_class.render.response.body.read.squish }
  end

  describe '<{ translation: }>' do
    it 'renders the first language without a locale' do
      expect(rendered(nil)).to eq('<div><p>Flour, water, salt and time.</p></div><p>Seulement</p>')
    end

    it "renders the one in the visitor's locale" do
      expect(rendered('de')).to eq('<div><p>Mehl, Wasser, Salz und Zeit.</p><em>Gut</em></div><p>Seulement</p>')
    end

    it "renders the one in a region's language" do
      expect(rendered('de-AT')).to include('Mehl, Wasser')
      expect(rendered('de-AT')).not_to include('Flour')
    end

    it 'renders the first for a locale none is in' do
      expect(rendered('pt')).to include('Flour, water')
      expect(rendered('pt')).not_to include('Mehl')
    end

    it 'keeps each translation apart, so one with a single language always renders' do
      expect(rendered('de')).to include('Seulement')
    end

    it 'needs one end tag to close all its languages' do
      template = "<{ translation: 'en' }>English<{ translation: 'de' }>Deutsch"

      expect { Antlers.ast(template:) }.to raise_error(Antlers::Parser::ParserError, /Missing end tag/)
    end

    it 'renders the same HTML compiled as walking the nodes' do
      node = described_class.new
      current_binding = node.instance_eval { binding }
      ast = described_class.template.ast

      %w[en de pt].each do |locale|
        Antlers::Translations.with_locale(locale) do
          expect(ast.render(current_binding:)).to eq(ast.interpret(current_binding:))
        end
      end
    end
  end
end
