# frozen_string_literal: true

require_relative '../../lib/antlers'

RSpec.describe 'An attribute whose whole value is a variable' do
  def rendered(template, **values)
    holder = Object.new
    values.each { |name, value| holder.instance_variable_set("@#{name}", value) }
    Antlers.render(ast: Antlers.ast(template:), current_binding: holder.instance_eval { binding })
  end

  it 'is left out when the value is nil or false' do
    expect(rendered('<input disabled="{@off}" checked="{@no}">', off: nil, no: false)).to eq('<input>')
  end

  it 'is written alone when the value is true' do
    expect(rendered('<input disabled="{@on}">', on: true)).to eq('<input disabled>')
  end

  it 'keeps any other value escaped' do
    expect(rendered('<p class="{@kind}">x</p>', kind: 'a<b')).to eq('<p class="a&lt;b">x</p>')
  end

  it 'keeps an empty string so alt="" still means a decorative image' do
    expect(rendered('<img alt="{@alt}">', alt: '')).to eq('<img alt="">')
  end

  it 'leaves a value mixed with text as it was' do
    expect(rendered('<p class="card {@kind}">x</p>', kind: nil)).to eq('<p class="card ">x</p>')
  end

  it 'renders the same way when a node renders itself without compiling' do
    node = Antlers::VarNode.new(value: '@off', attribute: 'hidden')
    holder = Object.new.tap { it.instance_variable_set(:@off, false) }
    expect(node.render(current_binding: holder.instance_eval { binding })).to eq('')
  end
end
