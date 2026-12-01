require_relative "./plateau/processor"

module Metanorma
  module Plateau
    autoload :CitationStyle, "metanorma/plateau/citation_style"
  end
end

# Registry styling: the flavor owns its theme, registered programmatically
# with the metanorma-document theme system (the metanorma-iho pattern).
begin
  require "metanorma/html"
  Metanorma::Html::Theme.register_themes_dir(
    File.expand_path("plateau/themes", __dir__),
  )
rescue LoadError
  # metanorma-document unavailable; theme registration inert
end
