require "spec_helper"
require "json"
require "relaton/iso"

RSpec.describe Metanorma::Plateau do
  let(:messages) do
    JSON.parse(File.read("test.diagnostics.json")).fetch("diagnostics")
      .map { |diagnostic| diagnostic.fetch("message") }
  end

  it "Warns of illegal doctype" do
    Asciidoctor.convert(<<~INPUT, *OPTIONS)
      = Document title
      Author
      :docfile: test.adoc
      :nodoc:
      :no-isobib:
      :doctype: standard

      text
    INPUT
    expect(messages)
      .to include("standard is not a recognised document type")
  end

  it "validates document against Metanorma XML schema" do
    Asciidoctor.convert(<<~INPUT, *OPTIONS)
      = A
      X
      :docfile: test.adoc
      :no-pdf:

      [align=mid-air]
      Para
    INPUT
    expect(messages).to include(
      'value of attribute "align" is invalid; must be equal to "center", "justified", "left" or "right"',
    )
  end
end
