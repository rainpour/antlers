# frozen_string_literal: true

require_relative '../../lib/antlers'

# A component that counts how often it's made, kept for a minute.
class CachedCounter
  class << self
    attr_accessor :made

    def cache_seconds = 60
  end

  def initialize(label: nil)
    CachedCounter.made += 1
    @label = label
  end

  def render
    "<b>#{@label} #{CachedCounter.made}</b>"
  end
end

# A component kept for a minute unless what it renders is for one visitor only.
class PersonalCounter < CachedCounter
  def render
    Antlers::ComponentCache.skip!
    super
  end
end

# A component that isn't kept.
class PlainCounter < CachedCounter
  def self.cache_seconds = nil
end

RSpec.describe Antlers::ComponentCache do
  def rendered(template, label: 'a')
    Antlers.render(ast: Antlers.ast(template:), current_binding: binding)
  end

  before do
    described_class.clear
    CachedCounter.made = 0
  end

  it 'makes a cached component once and reuses its HTML' do
    first = rendered('<{ CachedCounter label=label }>')

    expect(rendered('<{ CachedCounter label=label }>')).to eq(first)
    expect(CachedCounter.made).to eq(1)
  end

  it 'keeps each set of props apart' do
    rendered('<{ CachedCounter label=label }>', label: 'a')
    rendered('<{ CachedCounter label=label }>', label: 'b')

    expect(CachedCounter.made).to eq(2)
  end

  it 'keeps each locale apart' do
    Antlers::Translations.with_locale('de') { rendered('<{ CachedCounter }>') }
    Antlers::Translations.with_locale('fr') { rendered('<{ CachedCounter }>') }

    expect(CachedCounter.made).to eq(2)
  end

  it 'keeps each context apart' do
    described_class.with_context('sourdough.com') { rendered('<{ CachedCounter }>') }
    described_class.with_context('sourdough.com.au') { rendered('<{ CachedCounter }>') }
    described_class.with_context('sourdough.com') { rendered('<{ CachedCounter }>') }

    expect(CachedCounter.made).to eq(2)
  end

  it 'makes a component again once its time is up' do
    rendered('<{ CachedCounter }>')
    allow(described_class).to receive(:now).and_return(described_class.now + 61)
    rendered('<{ CachedCounter }>')

    expect(CachedCounter.made).to eq(2)
  end

  it "doesn't keep a component that skips" do
    2.times { rendered('<{ PersonalCounter }>') }

    expect(CachedCounter.made).to eq(2)
  end

  it "doesn't keep a component without cache_seconds" do
    2.times { rendered('<{ PlainCounter }>') }

    expect(CachedCounter.made).to eq(2)
    expect(described_class.size).to eq(0)
  end

  it 'renders again once translations load' do
    rendered('<{ CachedCounter }>')
    Antlers::Translations.load(Antlers::Translations.translations)
    rendered('<{ CachedCounter }>')

    expect(CachedCounter.made).to eq(2)
  end

  it 'skips every component rendering around one that skips' do
    frames = [Antlers::ComponentCache::Frame.new, Antlers::ComponentCache::Frame.new]
    described_class.frames.push(*frames)
    described_class.skip!
    described_class.frames.clear

    expect(frames.map(&:skipped)).to eq([true, true])
  end
end
