require "spec_helper"

RSpec.describe IsoDoc::Plateau::XrefHost do
  it "does not depend on a Word converter" do
    names = described_class.ancestors.map(&:to_s)
    expect(names.grep(/WordConvert/)).to be_empty
  end

  it "keeps the conversion helpers cross-references need" do
    host = described_class.new({ language: "en", script: "Latn" })
    expect(host).to be_a(IsoDoc::Iso::BaseConvert)
  end
end
