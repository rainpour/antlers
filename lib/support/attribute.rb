# frozen_string_literal: true

require 'cgi/escape'

module Antlers
  # An HTML attribute whose whole value is a variable, like disabled="{@locked}".
  module Attribute
    module_function

    # Nil or false leaves the attribute out and true writes it alone, like " disabled". Anything else is its escaped value.
    def html(name, value)
      return '' if value.nil? || value == false
      return " #{name}" if value == true

      %( #{name}="#{CGI.escapeHTML(value.to_s)}")
    end
  end
end
