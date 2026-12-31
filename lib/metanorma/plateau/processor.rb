require "metanorma/processor"

module Metanorma
  module Plateau
    class Processor < Metanorma::Jis::Processor
      def initialize # rubocop:disable Lint/MissingSuper
        @short = :plateau
        @input_format = :asciidoc
        @asciidoctor_backend = :plateau
      end

      def output_formats
        super.merge(
          html: "html",
          pdf: "pdf",
        )
      end

      def fonts_manifest
        {
          "Yu Gothic" => nil,
          # the condensed family at the weights its stylesheets ask; the
          # light cut does not join the family's locate, so it stays the
          # named family the formula ships
          "Noto Sans Condensed" => [400, 700],
          "Noto Sans Condensed Light" => nil,
          "Noto Sans CJK JP" => nil,
          "STIX Two Math" => nil,
          "Courier New" => nil,
          "Cambria Math" => nil,
          "Times New Roman" => nil,
          "Arial" => nil,
        }
      end

      def version
        "Metanorma::Plateau #{Metanorma::Plateau::VERSION}"
      end

      def output(xml, inname, outname, format, options = {})
        options_preprocess(options)
        case format
        when :html
          fonts = { body: options[:bodyfont], header: options[:headerfont],
                    monospace: options[:monospacefont] }.compact
          Metanorma::Core::Isodoc.create(
            :plateau, presxml: false, html_engine: :document,
                  lang: options[:language] || "en",
                  script: options[:script] || "Latn",
                  fonts: fonts.empty? ? nil : fonts
          ).convert(inname, xml, nil, outname)
        when :pdf
          Metanorma::Plateau::PdfConvert.new(options)
            .convert(inname, xml, nil, outname)
        when :presentation
          Metanorma::Plateau::Presentation::XMLConvert.new(options)
            .convert(inname, xml, nil, outname)
        else
          super
        end
      end
    end
  end
end
