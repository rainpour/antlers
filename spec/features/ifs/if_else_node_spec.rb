# frozen_string_literal: true

require_relative '../../../lib/antlers'

dirload('spec/fixtures/ifs/if_else_node.rbx')

RSpec.describe RBX::IfElseNode do
  def rendered(**props)
    described_class.render(event: nil, **props).response.body.read.squish
  end

  describe '<{ else: }>' do
    it 'shows what comes before it when true' do
      expect(rendered(boolean: true)).to eq('<p>Yes</p>')
    end

    it 'shows what comes after it when false' do
      expect(rendered(boolean: false)).to eq('<p>No</p>')
    end

    it 'shows what comes after it for a blank string, as for false' do
      expect(rendered(boolean: ' ')).to eq('<p>No</p>')
    end

    it 'belongs to its own if when ifs are nested' do
      expect(rendered(boolean: false, inner: false)).to eq('<p>Not at all</p>')
    end

    it 'renders the same HTML compiled as walking the nodes' do
      [[true, true], [false, true], [false, false]].each do |boolean, inner|
        node = described_class.new(event: nil, boolean:, inner:)
        current_binding = node.instance_eval { binding }
        ast = described_class.template.ast

        expect(ast.render(current_binding:)).to eq(ast.interpret(current_binding:))
      end
    end

    it 'is one at most in an if' do
      template = '<{ if: true }>a<{ else: }>b<{ else: }>c<{ :if }>'

      expect { Antlers.ast(template:) }.to raise_error(Antlers::Parser::ParserError, /one else/)
    end

    it "isn't anywhere but in an if" do
      expect { Antlers.ast(template: '<p>a</p><{ else: }><p>b</p>') }.to raise_error(Antlers::Parser::ParserError)
    end
  end
end
