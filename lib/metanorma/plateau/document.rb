# frozen_string_literal: true

require "metanorma-jis"

module Metanorma
  module Plateau
    autoload :Html, File.expand_path("html", __dir__) if File.exist?(File.expand_path("html", __dir__))
  end
end

module Metanorma
  module Plateau::Document
    # The PLATEAU documents ride the JIS document model (the ISO sections
    # vocabulary with the JIS annex commentary flag); a root class of their
    # own selects the PLATEAU flavor's document builder.
  end
end

require_relative "document/root"
require_relative "document/builder"

require "metanorma-core"

# OCP adoption: ONE registration in the metanorma-core flavor table.
# Lazy: the table exists only on the flavor-table line; skip silently
# on resolutions without it.
if defined?(Metanorma::Core::Flavors)
  Metanorma::Core::Flavors.register(Metanorma::Core::Flavor.new(
                                      name: :plateau,
                                      gem: "metanorma-plateau",
                                      model_root: Metanorma::Plateau::Document::Root,
                                      pubid_module: nil,
                                      renderers: { html: lambda do |_document, **_options|
                                        require "metanorma/jis/html"
                                        Metanorma::Jis::Html::Renderer
                                      end },
                                    ))
end
