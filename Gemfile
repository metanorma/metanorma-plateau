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

# metanorma-iso (front_id.rb) requires twitter_cldr without declaring it;
# isodoc 3.7.30 and isodoc-i18n 1.5.5 dropped it from the dependency
# graph in favor of rhoella-cldr, so the dev bundle must carry it until
# metanorma-iso declares or retires the require
gem "twitter_cldr"

gem "kaleidl", "~> 0.1" # LADL label-style profile engine (metanorma-document#215 item 5)

eval_gemfile("Gemfile.devel") rescue nil
