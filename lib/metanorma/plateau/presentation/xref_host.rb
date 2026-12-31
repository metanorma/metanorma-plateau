require "metanorma/jis/presentation/base_convert"
require "metanorma/jis/presentation/init"
require_relative "base_convert"

module Metanorma
  module Plateau
    module Presentation
    # Minimal xref host. The old HtmlConvert doubled as the object handed
    # to Xref.new; it carries the flavor's helper overrides (its Jis parent's
    # BaseConvert and Init, then its own) but renders no output.
    class XrefHost < Metanorma::Presentation::Convert
      def initialize(options)
        @libdir = File.dirname(__FILE__)
        super
      end

      include Metanorma::Iso::Presentation::BaseConvert
      include Metanorma::Iso::Presentation::Init
      include Metanorma::Jis::Presentation::BaseConvert
      include Metanorma::Jis::Presentation::Init
      include BaseConvert
      include Init
    end
  end
end
end
