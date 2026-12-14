# frozen_string_literal: true

require_relative '../../../lib/antlers'

RSpec.describe 'A string with variables in it' do
  before do
    Antlers::Translations.load({ 'de' => { 'How {@domain} answers bots' => 'Wie {@domain} auf Bots antwortet' } })
  end

  after { Antlers::Translations.load({}) }

  def rendered(locale)
    holder = Object.new.tap { it.instance_variable_set(:@domain, 'a<b.com') }
    template = '<h3>{"How {@domain} answers bots"}</h3>'
    Antlers::Translations.with_locale(locale) do
      Antlers.render(ast: Antlers.ast(template:), current_binding: holder.instance_eval { binding })
    end
  end

  it 'fills in its variables escaped' do
    expect(rendered(nil)).to eq('<h3>How a&lt;b.com answers bots</h3>')
  end

  it 'keeps the attribute a translated string fills' do
    holder = Object.new.tap { it.instance_variable_set(:@domain, 'a.com') }
    template = '<a aria-label="{"How {@domain} answers bots"}" title="{"Docs"}">x</a>'
    html = Antlers::Translations.with_locale('de') do
      Antlers.render(ast: Antlers.ast(template:), current_binding: holder.instance_eval { binding })
    end
    expect(html).to eq('<a aria-label="Wie a.com auf Bots antwortet" title="Docs">x</a>')
  end

  it 'translates the whole sentence so a language can move the variable' do
    expect(rendered('de')).to eq('<h3>Wie a&lt;b.com auf Bots antwortet</h3>')
  end
end
