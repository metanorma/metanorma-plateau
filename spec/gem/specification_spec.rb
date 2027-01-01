require "spec_helper"

RSpec.describe Gem::Specification do
  it "excludes Moxml releases that split Japanese term-source text" do
    plateau = Gem.loaded_specs.fetch("metanorma-plateau")
    moxml = plateau.runtime_dependencies.find { |dep| dep.name == "moxml" }
    broken_versions = %w[0.6.96 0.6.97 0.6.98]

    expect(broken_versions.select { |version| moxml.match?("moxml", version) })
      .to be_empty
  end
end
