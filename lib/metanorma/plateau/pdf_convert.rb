require_relative "presentation/base_convert"
require "metanorma/output"

module Metanorma
  module Plateau
    class PdfConvert < ::Metanorma::Output::XslfoConvert
      def presentation_xml_converter
        Presentation::XMLConvert.new(language: @lang, script: @script)
      end

      def initialize(options)
        @libdir = File.expand_path("../../isodoc/plateau", __dir__)
        super
      end

      def pdf_stylesheet(_docxml)
        "plateau.international-standard.xsl"
      end
    end
  end
end
