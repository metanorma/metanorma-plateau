# frozen_string_literal: true

require "liquid"
require "metanorma/i18n/extended_date"
require "metanorma/iso/document/builder"
require "metanorma/iso/document/edition"
require "metanorma/jis/document"
require "metanorma/plateau/document"

# The flavor's label packs layer over the shared core and ISO packs: the JIS
# pack (date formats, reference boilerplate) and the PLATEAU pack (published
# date label, Japanese punctuation).
JIS_PACK_DIR = $LOAD_PATH.filter_map do |path|
  dir = File.expand_path("isodoc/jis", path)
  dir if File.file?(File.join(dir, "i18n-en.yaml"))
end.first
PLATEAU_PACK_DIR = File.expand_path("../../../isodoc/plateau", __dir__)

[JIS_PACK_DIR, PLATEAU_PACK_DIR].each do |dir|
  ::Metanorma::Document::Builder::Labels.register_pack_dir(dir) if dir
end

module Metanorma
  module Plateau
    module Document
      # The PLATEAU document builder: the ISO document vocabulary as the
      # JIS-based PLATEAU converter and cleanup shape it — the preface
      # abstract (also copied into the bibliographic record), preface-flagged
      # clauses, clause types resolved from the source heading, annexes,
      # terms, references, the PLATEAU bibliographic record and the
      # colophon.
      class Builder < ::Metanorma::Iso::Document::Builder
        ISO = ::Metanorma::Iso::Document
        S = ::Metanorma::Standoc::Document::Sections
        C = ::Metanorma::Document::Components
        B = ::Metanorma::Document::Components::Blocks
        CORE = ::Ceradoc::CoreModel
        JIS_SECTIONS = ::Metanorma::Jis::Document::Sections

        # The OGC-style requirement blocks PLATEAU documents use (the
        # plateau converter's default requirement model is "ogc"): the
        # AsciiDoc block role selects the provision element.
        REQUIREMENT_ROLES = {
          "requirement" => "requirement",
          "requirements_class" => "requirement",
          "requirement_class" => "requirement",
          "recommendation" => "recommendation",
          "recommendation_class" => "recommendation",
          "permission" => "permission",
          "permission_class" => "permission",
          "conformance_class" => "requirement",
          "conformance_test" => "requirement",
          "abstract_test" => "requirement",
        }.freeze

        REQUIREMENT_TYPES = {
          "requirements_class" => "class",
          "requirement_class" => "class",
          "recommendation_class" => "class",
          "permission_class" => "class",
          "conformance_test" => "verification",
          "conformance_class" => "conformanceclass",
          "abstract_test" => "abstracttest",
        }.freeze

        autoload :Bibdata, "#{__dir__}/builder/bibdata"

        COLOPHON_TEMPLATE = File.expand_path("../colophon.adoc", __dir__)

        def build_body(root, body)
          prefetch_bibliography(body)

          body.each_with_index do |node, index|
            next if comment?(node)

            add_plateau_section(root, node, "document/#{index}")
          end

          add_colophon(root)
          root
        end

        private

        def sections_for(root)
          root.sections ||= ISO::Sections::IsoSections.new
        end

        def preface_for(root)
          root.preface ||= ISO::Sections::IsoPreface.new
        end

        # ---- bibliographic record -------------------------------------------

        def bibliography_data(document)
          Bibdata.build(@node, converter: @converter,
                               abstract: bibdata_abstract(document))
        end

        # The legacy make_abstract cleanup copies the abstract section into
        # the bibliographic record with its title and every id/anchor removed.
        def bibdata_abstract(document)
          node = find_abstract(document) or return nil
          content = nil
          with_suppressed_ids do
            section = build_abstract_section(node)
            content = section.blocks.map(&:to_xml).join
          end
          content.empty? ? nil : content
        end

        def find_abstract(document)
          Array(document.children).find do |node|
            node.is_a?(CORE::SectionElement) &&
              attribute_value(node, "style") == "abstract"
          end
        end

        # ---- sections -------------------------------------------------------

        def add_plateau_section(root, node, path)
          case node
          when CORE::Bibliography
            add_references(root, node, normative: false, top_level: true)
          when CORE::FrontmatterBlock, CORE::HeaderElement
            nil
          when CORE::SectionElement
            add_root_section(root, node, path)
          end
        end

        def add_root_section(root, node, path)
          style = attribute_value(node, "style").to_s
          type = clause_type(node)
          if style == "abstract"
            add_abstract(root, node)
          elsif style == ".preface" || style == "preface"
            add_preface_clause(root, node)
          elsif style == "index" || type&.type == "index"
            add_index_section(root, node)
          elsif style == "appendix" && node.level.to_i == 1
            add_annex(root, node,
                      attribute_value(node, "obligation") || "normative")
          elsif type&.type == "normative-references" ||
              style == "normative-references"
            add_references(root, node, normative: true, top_level: true)
          elsif type&.type == "bibliography" || style == "bibliography"
            add_references(root, node, normative: false, top_level: true)
          else
            add_sections_node(sections_for(root), node, path, top_level: true)
          end
        end

        def add_sections_node(container, node, path, top_level: false)
          type = clause_type(node)
          style = attribute_value(node, "style").to_s
          obligation = attribute_value(node, "obligation") || "normative"
          case type&.type
          when "foreword"
            add_foreword(container, Array(node.children))
          when "introduction"
            add_introduction(container, node, obligation)
          when "scope"
            append(container, "clause",
                   build_clause(node, type: "scope", obligation: obligation))
          when "normative-references"
            add_references(container, node, normative: true,
                                           top_level: top_level)
          when "terms"
            append_terms(container, node)
          when "definitions"
            append(container, "definitions",
                   build_definitions_section(node, type.variant))
          when "bibliography"
            add_references(container, node, normative: false,
                                           top_level: top_level)
          when "index"
            append(container, "clause",
                   build_clause(node, type: "index", obligation: obligation))
          else
            if style == "bibliography"
              add_references(container, node, normative: false,
                                             top_level: top_level)
            else
              append(container, "clause",
                     build_clause(node, obligation: obligation))
            end
          end
        end

        def add_abstract(root, node)
          preface_for(root).abstract = build_abstract_section(node)
        end

        def build_abstract_section(node)
          abstract = ISO::Sections::IsoAbstractSection.new
          abstract.id = "_#{Metanorma::Utils.random_uuid}"
          if (anchor = authored_anchor(node))
            abstract.anchor = anchor
          end
          abstract.title = title_element(node.title)
          Array(node.children).each_with_index do |child, index|
            next if comment?(child)

            add_section_child(abstract, child, "document/abstract/#{index}")
          end
          abstract
        end

        def add_preface_clause(root, node)
          clause = ISO::Sections::IsoClauseSection.new
          section_identity(
            clause, node,
            type: attribute_value(node, "type"),
            obligation: attribute_value(node, "obligation") || "informative",
            inline_header: true,
          )
          clause.title = title_element(node.title)
          add_section_content(clause, node)
          append(preface_for(root), "clause", clause)
        end

        def add_foreword(container, nodes)
          foreword = ISO::Sections::IsoForewordSection.new
          foreword.id = "_#{Metanorma::Utils.random_uuid}"
          foreword.obligation = "informative"
          foreword.title = title_element("Foreword")
          Array(nodes).each_with_index do |node, index|
            block(foreword, node, "document/foreword/#{index}")
          end
          if container.is_a?(ISO::Sections::IsoPreface)
            append(container, "foreword", foreword)
          else
            append(preface_for(@root), "foreword", foreword)
          end
        end

        def add_introduction(container, node, obligation)
          introduction = ISO::Sections::IsoClauseSection.new
          section_identity(introduction, node, obligation: "informative")
          introduction.title = title_element(node.title)
          add_section_content(introduction, node)
          if container.is_a?(ISO::Sections::IsoPreface)
            container.introduction = introduction
          else
            preface_for(@root).introduction = introduction
          end
        end

        def add_annex(container, node, obligation)
          annex = JIS_SECTIONS::JisAnnexSection.new
          section_identity(annex, node, obligation: obligation,
                                        inline_header: true)
          annex.title = title_element(node.title)
          add_section_content(annex, node)
          if container.is_a?(ISO::Sections::IsoSections) ||
              container.is_a?(ISO::Sections::IsoClauseSection)
            @root.annex = Array(@root.annex) + [annex]
          else
            append(container, "annex", annex)
          end
        end

        def add_index_section(root, node)
          index = S::ContentSection.new
          section_identity(index, node, obligation: "informative",
                                          inline_header: true)
          index.title = title_element(node.title)
          add_section_content(index, node)
          root.indexsect = index
        end

        # A section's child content: typed subsections resolve through the
        # same clause-type table, plain sections build as clauses.
        def add_section_content(section, node)
          Array(node.children).each_with_index do |child, index|
            next if comment?(child)

            add_section_child(section, child, "document/#{section.id}/#{index}")
          end
        end

        def add_section_child(parent, child, path)
          case child
          when CORE::SectionElement
            add_child_section(parent, child, path)
          when CORE::BibliographyEntry
            if parent.is_a?(S::StandardReferencesSection)
              append(parent, "bibitem", resolve_entry(child))
            else
              block(parent, child, path)
            end
          when CORE::Bibliography
            if parent.is_a?(S::StandardReferencesSection)
              Array(child.entries).each do |entry|
                append(parent, "bibitem", resolve_entry(entry))
              end
            else
              add_references(parent, child, normative: false)
            end
          else
            block(parent, child, path)
          end
        end

        def add_child_section(parent, node, path)
          style = attribute_value(node, "style").to_s
          type = clause_type(node)
          if style == ".nonterm"
            append(parent, "clause", build_clause(node))
          elsif style == ".terms"
            append(parent, "terms", build_terms(node))
          elsif style == ".boilerplate"
            append(parent, "clause", build_clause(node, type: "boilerplate"))
          elsif style == "appendix" && node.level == 1
            add_annex(parent, node,
                      attribute_value(node, "obligation") || "normative")
          elsif type&.type == "normative-references" ||
              style == "normative-references"
            add_references(parent, node, normative: true)
          elsif type&.type == "bibliography" || style == "bibliography"
            add_references(parent, node, normative: false)
          else
            add_sections_node(parent, node, path)
          end
        end

        # ---- references -----------------------------------------------------

        def add_references(container, node, normative:, top_level: false)
          references = build_references_model(node, normative: normative,
                                                       top_level: top_level)
          if container.is_a?(CORE::DocumentElement) ||
              container.equal?(@root) ||
              container.class.attributes.key?(:bibdata)
            @root.bibliography ||= S::BibliographySection.new
            @root.bibliography.references =
              Array(@root.bibliography.references) + [references]
          else
            append(container, "references", references)
          end
        end

        def build_references_model(node, normative:, top_level: false)
          references = S::StandardReferencesSection.new
          section_identity(references, node, obligation: "informative")
          references.normative = normative
          references.references = []
          title = references_title(node)
          references.title = title_element(title) if title
          if node.is_a?(CORE::Bibliography)
            Array(node.entries).each do |entry|
              track_refid(entry.anchor_name)
              references.references << resolve_entry(entry)
            end
          else
            add_section_content(references, node)
          end
          add_normative_preface_plateau(references) if normative && top_level
          unless normative
            references.references =
              renumber_references(sort_references(references.references))
          end
          cleanup_references_section(references)
          references
        end

        def references_title(node)
          title = node.respond_to?(:title) ? node.title.to_s : ""
          title = title_text(title) unless title.empty?
          return title unless title.nil? || title.empty?

          nil
        end

        # The JIS normative references preface applies only to a references
        # section directly under sections (legacy boilerplate_cleanup looks
        # up //sections/references[@normative = 'true']); a nested one gets
        # none.
        def add_normative_preface_plateau(references)
          items = Array(references.references)
          key = if items.empty?
                  "norm_empty_pref"
                elsif items.all? { |i| !Array(i.date).empty? }
                  "norm_with_refs_pref_all_dated"
                elsif items.none? { |i| !Array(i.date).empty? }
                  "norm_with_refs_pref_none_dated"
                else
                  "norm_with_refs_pref"
                end
          text = document_label(key)
          return if text.nil? || text.empty?

          append(references, "p",
                 paragraph(CORE::ParagraphBlock.new(content: text),
                           "document/references/preface"))
        end

        # The bibliography sort runs on the model items; the document's
        # :sort-biblio: attribute disables it.
        def sort_references(references)
          ::Metanorma::Document::BibliographySort
            .new(flavor: "plateau", node: @node).sort(references)
        end

        # The legacy plateau symbols_cleanup sorts a definitions list by
        # its symbol key (case-insensitively, punctuation after the
        # letter, digits last).
        def definition_list_block(parent, node, path)
          return super unless @in_definitions

          items = Array(node.items).sort_by do |item|
            term = definition_item_term(item)
            [symbol_key(term), term.to_s]
          end
          ordered = node.dup
          ordered.items = items
          super(parent, ordered, path)
        end

        def definition_item_term(item)
          terms = Array(item.terms)
          terms = [item.term] if terms.empty?
          terms.first.to_s
        end

        # The legacy symbol_key ordering: punctuation and underscores sort
        # after letters (colon prefix), digits sort last (thorn prefix),
        # and the legacy case remapping folds capitals before lowercase.
        def symbol_key(term)
          term.to_s
            .gsub(/[\[\]{}<>()]/, "").gsub(/\s/m, "")
            .gsub(/[[:punct:]]|[_^]/, ":\\0").delete("`")
            .gsub(/[0-9]+/, "þ\\0")
            .tr("AaBbCcDdEeFfGgHhIiJjKkLlMmNnOoPpQqRrSsTtUuVvWwXxYyZz",
                "ABCFEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz")
        end

        # ---- terms ----------------------------------------------------------

        # Terms and definitions: a terms section holding nested terms and no
        # term entry of its own is the clause type="terms" wrapper (legacy
        # terms_terms_cleanup), otherwise a terms element.
        def append_terms(parent, node)
          register_term_designations(node)
          @terms_root_level = parent.equal?(@root.sections)
          terms = build_terms(node)
          @terms_root_level = false
          if Array(terms.terms).any? && Array(terms.term).empty?
            append(parent, "clause", terms_to_clause(terms))
          else
            append(parent, "terms", terms)
          end
        end

        # The legacy terms boilerplate is inserted only at a terms section
        # directly under sections; a terms section nested inside a clause
        # carries none.
        def insert_terms_boilerplate_once(terms, node)
          return if @terms_boilerplate_done
          return unless @terms_root_level && terms_entries?(node)

          insert_terms_boilerplate(terms)
          @terms_boilerplate_done = true
        end

        TERMS_CLAUSE_ELEMENTS = [
          ["p", :p], ["ul", :ul], ["ol", :ordered_lists], ["dl", :dl],
          ["note", :note], ["admonition", :admonition],
          ["example", :example], ["table", :tables], ["figure", :figures],
          ["formula", :formulas], ["sourcecode", :sourcecode_blocks],
          ["clause", :clause], ["terms", :terms],
          ["definitions", :definitions],
        ].freeze

        # The legacy terms_terms_cleanup renames the outer <terms> to a
        # clause of type terms, keeping its title, its blocks and its nested
        # terms/definitions.
        def terms_to_clause(terms)
          clause = ISO::Sections::IsoClauseSection.new
          clause.id = terms.id
          clause.anchor = terms.anchor if terms.anchor
          clause.type = "terms"
          clause.obligation = terms.obligation
          clause.title = terms.title if terms.title
          elements = terms_clause_elements(terms)
          if elements.empty?
            TERMS_CLAUSE_ELEMENTS.each do |element, attribute|
              next unless terms.class.attributes.key?(attribute)

              Array(terms.public_send(attribute)).each do |child|
                append(clause, element, child)
              end
            end
          else
            elements.each { |element, child| append(clause, element, child) }
          end
          clause
        end

        # The wrapper clause keeps the terms element's document order (a
        # nested terms section followed by a nonterminal clause, for
        # instance); the model records it in element_order.
        def terms_clause_elements(terms)
          return [] if Array(terms.element_order).empty?

          queues = {}
          TERMS_CLAUSE_ELEMENTS.each do |element, attribute|
            next unless terms.class.attributes.key?(attribute)

            items = Array(terms.public_send(attribute))
            queues[element] = items unless items.empty?
          end
          Array(terms.element_order).filter_map do |entry|
            queue = queues[entry.name.to_s]
            next if queue.nil? || queue.empty?

            [entry.name.to_s, queue.shift]
          end
        end

        # ---- colophon -------------------------------------------------------

        def add_colophon(root)
          return unless root.class.attributes.key?(:colophon)

          colophon = build_colophon(root)
          root.colophon = colophon if colophon
        end

        def build_colophon(root)
          rendered = Liquid::Template.parse(
            File.read(COLOPHON_TEMPLATE, encoding: "UTF-8"),
          ).render(colophon_variables(root))
          rendered = strip_empty_anchor_lines(rendered)
          core = ::Metanorma::Document::Builder::Source.parse(
            rendered, format: :asciidoc, resolve_includes: false,
          )
          nodes = colophon_nodes(core)
          return nil if nodes.empty?

          colophon = S::Colophon.new
          clause = S::ClauseSection.new(
            id: "_#{Metanorma::Utils.random_uuid}",
            obligation: "normative", inline_header: false,
          )
          nodes.each_with_index do |node, index|
            append(clause, "p",
                   colophon_paragraph(node, "document/colophon/#{index}"))
          end
          colophon.clause = [clause]
          colophon
        end

        # An empty colophon variable leaves its block anchor alone before
        # the next anchor. The legacy Asciidoctor parser drops a dangling
        # anchor; Ceradoc reads it as a literal paragraph, so drop the
        # anchor line when its following content line is blank.
        def strip_empty_anchor_lines(text)
          lines = text.lines
          lines.each_with_index.filter_map do |line, index|
            stripped = line.strip
            dangling = stripped.start_with?("[[") &&
              stripped.end_with?("]]") &&
              (index + 1 >= lines.size || lines[index + 1].strip.empty?)
            line unless dangling
          end.join
        end

        def colophon_nodes(core)
          section = Array(core.children).find do |n|
            n.is_a?(CORE::SectionElement)
          end
          nodes = []
          nodes.concat(Array(section.children)) if section
          nodes.concat(Array(core.children).reject do |n|
            n.is_a?(CORE::SectionElement) || n.is_a?(CORE::HeaderElement)
          end)
          nodes.select { |n| n.is_a?(CORE::ParagraphBlock) }
            .reject { |n| colophon_paragraph_text(n).strip.empty? }
        end

        def colophon_paragraph_text(node)
          Array(node.children).filter_map do |child|
            child.text.to_s if child.is_a?(CORE::TextContent)
          end.join
        end

        def colophon_paragraph(node, path)
          model = C::Paragraphs::ParagraphBlock.new(
            id: "_#{Metanorma::Utils.random_uuid}",
          )
          anchor = node.id.to_s
          model.anchor = anchor unless anchor.empty?
          inline_content(model, node, path)
          model
        end

        def colophon_variables(root)
          bib = root.bibdata
          lang = @node&.attr("language") || "ja"
          title_lang = %w(en ja).include?(lang) ? lang : "ja"
          {
            "lang" => lang,
            "doctitlemain" => colophon_title(bib, title_lang),
            "edition_display" => colophon_edition(bib, lang),
            "published_date_labelled" => colophon_published_date(bib, lang),
            "publisher" => colophon_contributor_names(bib, "publisher", lang)
              .join(colophon_conjunction(lang)),
            "enabler" => colophon_contributor_names(bib, "enabler", lang),
          }
        end

        def colophon_conjunction(lang)
          lang == "ja" ? "、" : " and "
        end

        def colophon_title(bib, lang)
          title = Array(bib&.title).find do |t|
            t.type.to_s == "title-main" && t.language.to_s == lang
          end
          title&.content&.to_s
        end

        def colophon_edition(bib, lang)
          edition = Array(bib&.edition).first
          text = edition&.content.to_s.strip
          return nil if text.empty?

          if /\A\d+\z/.match?(text)
            template = labels.label("edition_ordinal", language: lang)
            if template
              return populate_liquid_var1(template, text.to_i,
                                          ordinal: true)
            end
          end
          template = labels.label("edition_cardinal", language: lang)
          return nil unless template

          populate_liquid_var1(template, text, ordinal: false)
        end

        def populate_liquid_var1(template, value, ordinal:)
          text = template.gsub(
            /\{\{\s*var1\s*\|\s*ordinal_word[^}]*\}\}/,
          ) do
            ordinal ? ::Metanorma::Iso::Document::Edition.ordinal_word(value.to_i) : value.to_s
          end
          text.gsub(/\{\{\s*var1\s*\}\}/, value.to_s)
        end

        def colophon_published_date(bib, lang)
          date = Array(bib&.date).find { |d| d.type.to_s == "published" }
          return nil unless date

          value = date.at.to_s
          return nil if value.empty?

          if lang == "ja" && /\A\d+[0-9-]+\z/.match?(value)
            value = japanese_date(value)
          end
          template = labels.label("published_date_labelled", language: lang)
          return nil unless template

          template.sub("%", value)
        end

        def japanese_date(date)
          formats = %w(year year_month full).to_h do |arity|
            [arity.to_sym, labels.nested_label(["date_format", "default", arity],
                                               language: "ja")]
          end
          return date if formats.values.all?(&:nil?)

          ::Metanorma::I18n::ExtendedDateFormatter.format_iso_date(
            date, lang: "ja", **formats
          )
        end

        def colophon_contributor_names(bib, role, lang)
          Array(bib&.contributor).filter_map do |contributor|
            next unless Array(contributor.role).any? do |r|
              r.type.to_s == role
            end

            org = contributor.organization or next
            name = Array(org.name).find { |n| n.language.to_s == lang } ||
              Array(org.name).first
            name&.content&.to_s
          end
        end

        # The core eref builder writes a display_text attribute the shared
        # ErefElement model does not declare yet; fall back to the plain
        # text shape when the attribute is absent.
        def eref_content(element, node, target)
          return super if element.class.attributes.key?(:display_text)

          content = node.content.to_s
          return if content.empty? || content == target

          locality = ::Metanorma::Document::Builder::Locality.parse(content)
          unless locality.stacks.empty?
            element.locality_stack = locality.stacks
          end
          return if locality.text.empty?

          element.text = [smart_text(locality.text)]
        end

        # Legacy Standoc id_attr: an authored block anchor is the
        # element's anchor, while its id is a generated UUID.
        def paragraph(node, path, authored: true, children: nil)
          para = super
          anchor = node.id.to_s
          unless anchor.empty?
            para.anchor = anchor
            para.id = "_#{Metanorma::Utils.random_uuid}"
          end
          para
        end

        # The AsciiDoc column specifications (`[cols="2a,9a"]`, `^1a`)
        # give the column's data cells the AsciiDoc cell style and the
        # horizontal alignment when the cell carries no specifier of its
        # own; header cells stay plain text as in the legacy front end.
        COLUMN_ALIGNMENTS = {
          "<" => "left", "^" => "center", ">" => "right",
        }.freeze

        def table(node, path)
          apply_column_specs(node)
          super
        end

        def apply_column_specs(node)
          specs = Array(node.cols).map(&:to_s)
          Array(node.rows).each do |row|
            column = 0
            Array(row.cells).each do |cell|
              apply_column_spec(cell, specs[column].to_s, row)
              column += cell.colspan.to_i.positive? ? cell.colspan.to_i : 1
            end
          end
        end

        def apply_column_spec(cell, spec, row)
          return if spec.empty?

          alignment = COLUMN_ALIGNMENTS[
            spec.sub(/\A\.[<^>]/, "")[/[<>^]/]
          ]
          cell.alignment ||= alignment if alignment
          return if cell.header || row.header || !cell.style.to_s.empty?

          cell.style = "asciidoc" if spec[/([a-z])\z/, 1] == "a"
        end

        # A multi-block AsciiDoc cell arrives as one text run carrying the
        # cell's blank lines and block markup; parse it into the cell's
        # blocks, as the legacy front end builds them.
        CELL_BLOCK_STYLES = %w[asciidoc a literal l verse v].freeze

        def table_cell_content(td, cell, path)
          header = td.is_a?(C::Tables::HeaderTableCell)
          if !header && CELL_BLOCK_STYLES.include?(cell.style.to_s) &&
             (blocks = parsed_cell_blocks(cell))
            blocks.each_with_index do |child, index|
              block(td, child, "#{path}/blocks/#{index}")
            end
            return
          end
          super
        end

        def parsed_cell_blocks(cell)
          children = Array(cell.children)
          return nil unless children.size == 1 &&
            children.first.is_a?(CORE::TextContent)

          text = children.first.text.to_s
          return nil unless block_structured_cell_text?(text)

          core = ::Metanorma::Document::Builder::Source.parse(
            text, format: :asciidoc
          )
          blocks = Array(core.children).reject do |child|
            child.is_a?(CORE::HeaderElement) || comment?(child)
          end
          blocks.empty? ? nil : blocks
        end

        def block_structured_cell_text?(text)
          text.include?("\n\n") ||
            text.match?(/(?:\A|\n)(?:\[[^\]\n]+\]|\.\s+\S|\*+\s+\S|NOTE:)/)
        end

        # Comments are not document content: skip them wherever a block
        # iterates children (the inherited ISO terms builder does not).
        # OGC-style requirement blocks become requirement/recommendation/
        # permission provision models.
        def block(parent, node, path)
          return if comment?(node)

          if requirement_block?(node)
            add_requirement(parent, node, path)
          elsif node.is_a?(CORE::ExampleBlock) &&
              parent.is_a?(C::AncillaryBlocks::ExampleBlock)
            # The document model has no nested example; a nested example
            # block's content stands in its place.
            Array(node.children).each_with_index do |child, index|
              block(parent, child, "#{path}/nested/#{index}")
            end
          else
            super
          end
        end

        def requirement_block?(node)
          return false unless node.is_a?(CORE::ExampleBlock) ||
            node.is_a?(CORE::OpenBlock)

          type = node.block_semantic_type.to_s.delete_prefix(".")
          REQUIREMENT_ROLES.key?(type)
        end

        def element_attr(node, name)
          entry = Array(node.element_attributes).find do |item|
            item.name.to_s == name.to_s
          end
          unquote(entry&.value)
        end

        def unquote(value)
          return nil if value.nil?

          text = value.to_s.strip
          if text.length >= 2 &&
              ((text.start_with?('"') && text.end_with?('"')) ||
               (text.start_with?("'") && text.end_with?("'")))
            text = text[1..-2]
          end
          text
        end

        def add_requirement(parent, node, path)
          role = node.block_semantic_type.to_s.delete_prefix(".")
          element = REQUIREMENT_ROLES.fetch(role, "requirement")
          model = requirement_model(node, role, element, path)
          append(parent, element, model)
        end

        def requirement_model(node, role, element, path)
          klass = case element
                  when "recommendation" then B::RecommendationModel
                  when "permission" then B::PermissionModel
                  else B::RequirementModel
                  end
          model = klass.new(id: "_#{Metanorma::Utils.random_uuid}",
                            model: "ogc")
          type = element_attr(node, "type") || REQUIREMENT_TYPES[role]
          model.type = type if type
          model.obligation = element_attr(node, "obligation") if
            element_attr(node, "obligation")
          title = node.title.to_s.strip
          unless title.empty?
            append(model, "title",
                   C::DataTypes::FormattedString.new(value: [title_text(title)]))
          end
          populate_requirement(model, node, path)
          anchor = authored_anchor(node)
          anchor = model.identifier.to_s if anchor.nil? &&
            !model.identifier.to_s.empty?
          model.anchor = anchor unless anchor.to_s.empty?
          model
        end

        def populate_requirement(model, node, path)
          metadata, content = split_requirement_children(node)
          metadata.each do |key, value|
            add_requirement_metadata(model, key, value, path)
          end
          content.each_with_index do |child, index|
            add_requirement_content(model, child, "#{path}/content/#{index}")
          end
          model
        end

        # The requirement block's `[%metadata]` definition list and its
        # content children.
        def split_requirement_children(node)
          children = Array(node.children).reject { |c| comment?(c) }
          if children.first.is_a?(CORE::DefinitionList) &&
              metadata_list?(children.first)
            [definition_list_pairs(children.first), children[1..]]
          else
            [metadata_attributes(node), children]
          end
        end

        def metadata_list?(list)
          terms = Array(list.items).map { |item| item.term.to_s }
          terms.any? { |t| %w[identifier target subject requirement class
                               description].include?(t) }
        end

        def metadata_attributes(node)
          list = Array(node.element_attributes)
          list.filter_map do |entry|
            [entry.name.to_s, unquote(entry.value)] if entry.value
          end
        end

        def definition_list_pairs(list)
          Array(list.items).flat_map do |item|
            values = Array(item.definitions)
            values = [""] if values.empty?
            values.map { |value| [item.term.to_s.strip, value.to_s.strip] }
          end
        end

        def add_requirement_metadata(model, key, value, path)
          case key
          when "identifier"
            append(model, "identifier", value)
          when "subject"
            append(model, "subject", value)
          when "description"
            add_requirement_description_text(model, value, path)
          when "inherit"
            append(model, "inherit", B::RequirementInherit.new(text: [value]))
          when "target"
            append(model, "classification",
                   requirement_classification("target", value))
          when "requirement", "recommendation", "permission",
               "conformance-test", "conformance-class", "abstract-test"
            add_nested_requirement(model, key, value)
          end
        end

        def requirement_classification(tag, value)
          B::RequirementClassification.new(
            tag: tag,
            value: B::ClassificationValue.new(text: [value]),
          )
        end

        def add_nested_requirement(model, key, value)
          element = if key.start_with?("recommendation")
                      "recommendation"
                    elsif key.start_with?("permission")
                      "permission"
                    else
                      "requirement"
                    end
          klass = case element
                  when "recommendation" then B::RecommendationModel
                  when "permission" then B::PermissionModel
                  else B::RequirementModel
                  end
          nested_type = case key
                        when "conformance-test" then "verification"
                        when "abstract-test" then "abstracttest"
                        when "conformance-class" then "conformanceclass"
                        else "general"
                        end
          nested = klass.new(
            id: "_#{Metanorma::Utils.random_uuid}",
            model: "ogc",
            type: nested_type,
            identifier: value,
          )
          append(model, element, nested)
        end

        def add_requirement_description_text(model, value, path)
          description = B::RequirementDescription.new
          append(description, "p",
                 paragraph(CORE::ParagraphBlock.new(content: value),
                           "#{path}/description"))
          append(model, "description", description)
        end

        def add_requirement_content(model, child, path)
          add_description_block(model, child, path)
        end

        def add_description_block(model, child, path)
          description = last_description(model) ||
            B::RequirementDescription.new
          before = Array(description.p).size + Array(description.ul).size +
            Array(description.table).size + Array(description.ol).size
          block(description, child, path)
          unless Array(model.description).include?(description) ||
              Array(description.p).size + Array(description.ul).size +
                Array(description.table).size + Array(description.ol).size == before
            append(model, "description", description)
          end
          before
        end

        def last_description(model)
          Array(model.description).last
        end

        # ---- overrides of ISO builder hooks ---------------------------------

        # Legacy PLATEAU/ISO sectiontype_streamline only recognises the
        # English streamline titles; a localized title stays a plain clause.
        def title_clause_type(title)
          ::Metanorma::Document::ClauseTypes.default.type_for(
            title, language: document_language, languages: ["en"],
          )
        end

        # The legacy plateau termdef_cleanup moves each source citation
        # into its preceding paragraph or list (legacy plateau Cleanup).
        def source_host(previous)
          return previous if previous.is_a?(C::Tables::TableBlock) ||
            previous.is_a?(C::Paragraphs::ParagraphBlock) ||
            previous.is_a?(C::Lists::List)

          nil
        end

        def add_boilerplate(_root)
          # PLATEAU has no boilerplate section; its colophon is added
          # separately.
        end

        def id(node, path)
          return nil if @suppress_ids

          super
        end

        def block_id(path)
          return nil if @suppress_ids

          super
        end

        # Ceradoc generates a section id from the title alone when a section
        # comes from a resolved include outside the document tree; core's
        # generated-id check assumes parent-qualified title ids. Treat the
        # title-only generated ids as generated too, so repeated headings in
        # resolved includes are not read as authored anchors and do not fail
        # the duplicate-ID check.
        def generated_section_ids(document)
          ids = Array(super)
          walk = lambda do |node|
            Array(node.children).grep(CORE::SectionElement).each do |section|
              title_only = CORE::IdGenerator.generate_from_title(
                section.title, parent_id: nil
              )
              ids << section.id if section.id &&
                section.id.to_s == title_only.to_s
              walk.call(section)
            end
          end
          walk.call(document)
          ids.uniq
        end

        def with_suppressed_ids
          previous = @suppress_ids
          @suppress_ids = true
          yield
        ensure
          @suppress_ids = previous
        end

        def labels
          ::Metanorma::Document::Builder::Labels.default
        end
      end
    end
  end
end
