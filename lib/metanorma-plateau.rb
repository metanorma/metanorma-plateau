require "asciidoctor" unless defined? Asciidoctor::Converter
require_relative "metanorma/plateau/converter"
require_relative "metanorma/plateau/cleanup"
require_relative "metanorma/plateau/validate"
require_relative "metanorma/plateau/version"
require_relative "metanorma/plateau/document"
require "metanorma/plateau/presentation/xref_host"
require "metanorma/plateau/pdf_convert"
require "metanorma/plateau/presentation/presentation_xml_convert"
require "metanorma/plateau/presentation/metadata"
require "metanorma/plateau/presentation/xref"
require "metanorma-core"

if defined? Metanorma::Registry
  require_relative "metanorma/plateau"
  Metanorma::Registry.instance.register(Metanorma::Plateau::Processor)
end

