# frozen_string_literal: true

require "relaton/plateau"
require "metanorma/jis/document"

module Metanorma
  module Plateau::Document
    # The PLATEAU document root: the JIS document model (the ISO sections
    # vocabulary with the JIS annex commentary flag) carrying the PLATEAU
    # bibliographic record. A class of its own lets the flavor table and
    # the document builder tell PLATEAU documents from JIS ones.
    class Root < Metanorma::Jis::Document::Root
      attribute :bibdata, ::Relaton::Plateau::Bibdata
    end
  end
end
