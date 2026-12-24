require "isodoc/jis/base_convert"
require "isodoc/jis/init"
require_relative "base_convert"

module IsoDoc
  module Plateau
    # Minimal xref host. The old HtmlConvert doubled as the object handed
    # to Xref.new; it carries the flavor's helper overrides (its Jis parent's
    # BaseConvert and Init, then its own) but renders no output.
    class XrefHost < IsoDoc::Convert
      def initialize(options)
        @libdir = File.dirname(__FILE__)
        super
      end

      include IsoDoc::Iso::BaseConvert
      include IsoDoc::Iso::Init
      include IsoDoc::Jis::BaseConvert
      include IsoDoc::Jis::Init
      include BaseConvert
      include Init
    end
  end
end
