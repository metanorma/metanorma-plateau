# frozen_string_literal: true

require "metanorma/jis/html"

module Metanorma
  module Plateau
    module Html
      autoload :Renderer, "#{__dir__}/html/renderer"

      # theme.yaml and templates/ of the flavor; what is not declared here
      # comes from the JIS theme through the extends chain.
      THEME_DIR = File.expand_path("themes/plateau", __dir__).freeze
    end
  end
end
