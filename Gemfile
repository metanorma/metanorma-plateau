Encoding.default_external = Encoding::UTF_8
Encoding.default_internal = Encoding::UTF_8

source "https://rubygems.org"
git_source(:github) { |repo| "https://github.com/#{repo}" }

gemspec

# relaton-render was consolidated into the relaton gem (relaton 3.1.x
# ships lib/relaton/render): the standalone gem's copy shadows the
# consolidated render entry, which is the one that defines
# Relaton::Render::Unrenderable — the marker render_all's batch rescue
# needs to skip unrenderable bibitems; without it the rescue itself
# raises NameError

gem "gem-release"

gem "kaleidl", "~> 0.1" # LADL label-style profile engine (metanorma-document#215 item 5)

# released jis 1.2.10 predates the metanorma ~> 3.0.1 migration;
# the migrated chore branch serves until the post-migration release.
gem "metanorma-jis", "~> 1.2.10"

group :development do
  gem "rubocop-rake", require: false
  gem "rubocop-rspec", require: false
end

eval_gemfile("Gemfile.devel") rescue nil
