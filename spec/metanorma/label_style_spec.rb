# frozen_string_literal: true

require "spec_helper"

require "kaleidl"

RSpec.describe "the metanorma-plateau LADL label-style profile" do
  let(:profile_path) do
    File.expand_path("../../lib/metanorma/plateau/label_style.lml", __dir__)
  end

  it "loads through Kaleidl.load_profile" do
    profile = Kaleidl.load_profile(profile_path).to_h
    style = profile["instances"].find { |i| i["type"] == "LabelStyle" }
    expect(style["properties"]["name"]).to eq("Plateau Label Style")
  end

  describe "isodoc numbering conventions" do
    let(:instances) { Kaleidl.load_profile(profile_path).to_h["instances"] }

    def instance(name)
      instances.find { |i| i["name"] == name }["properties"]
    end

    it "restarts tables and figures in each chapter (Table 4-1)" do
      %w[TableLabeller FigureLabeller].each do |name|
        expect(instance(name)["context"]["ref"]).to eq("ClauseContext")
      end
      expect(instance("TableLabelTemplate")["pattern"]).to eq("{table} %pn-%n")
      expect(instance("FigureLabelTemplate")["pattern"]).to eq("{figure} %pn-%n")
    end

    it "counts the examples of a table from 1 inside it" do
      expect(instance("TableContext")["name"]).to eq("table")
      expect(instance("TableExampleLabeller")["context"]["ref"]).to eq("TableContext")
    end
  end
end
