# frozen_string_literal: true

require "date"
require "relaton/iso"
require "relaton/plateau"
require "metanorma/document/builder/labels"

module Metanorma
  module Plateau
    module Document
      class Builder < ::Metanorma::Iso::Document::Builder
        # The PLATEAU bibliographic record: the Relaton Plateau item built
        # from the document attributes — the PLATEAU identifier, the MLIT
        # publisher organization, the JIS-multilingual contributors, the
        # title set, dates, status, copyright, abstract and the PLATEAU
        # extension.
        class Bibdata
          B = ::Relaton::Bib
          DATETYPES = %w[
            published accessed created implemented obsoleted confirmed updated
            corrected issued circulated unchanged received vote-started
            vote-ended announced
          ].freeze

          # The PLATEAU extension: the schema-version attribute is not part
          # of the semantic XML, and the structured identifier carries the
          # ISO project-number shape.
          class Ext < ::Relaton::Plateau::Ext
            attribute :structuredidentifier,
                      ::Relaton::Iso::StructuredIdentifier, collection: true

            def get_schema_version = nil
          end

          LANGS = %w[ja en].freeze
          # Legacy bibdata serializes the English title set before the
          # Japanese one, independent of the document language.
          TITLE_LANGS = %w[en ja].freeze
          DEFAULT_PUBLISHER = "MLIT"
          DEFAULT_DOCTYPE = "technical-report"
          PUBLISHER_NAMES = {
            "ja" => "国土交通省",
            "en" => "Ministry of Land, Infrastructure, Transport and Tourism",
          }.freeze
          ORG_ABBREV = {
            "International Organization for Standardization" => "ISO",
            "International Electrotechnical Commission" => "IEC",
            "International Organization for Standardization, International Electrotechnical Commission" => "ISO/IEC",
            "Ministry of Land, Infrastructure, Transport and Tourism" => "MLIT",
          }.freeze

          def self.build(node, converter: nil, abstract: nil)
            new(node, converter, abstract).build
          end

          def initialize(node, converter = nil, abstract = nil)
            @node = node
            @converter = converter
            @abstract = abstract
          end

          def build
            item = ::Relaton::Plateau::ItemData.new(
              type: "standard",
              title: titles,
              docidentifier: identifiers,
              docnumber: attr("docnumber"),
              date: dates,
              contributor: contributors,
              edition: edition,
              version: version,
              language: [language],
              script: [script],
              abstract: abstracts,
              status: status,
              copyright: copyright,
              ext: extension,
            )
            item.schema_version = nil
            item
          end

          private

          def attr(name)
            @node.attr(name)
          end

          def attr?(name)
            @node.attr?(name)
          end

          def language
            value = attr("language")
            value.nil? || value.empty? ? "ja" : value
          end

          def script
            value = attr("script")
            value.nil? || value.empty? ? Metanorma::Utils.default_script(language) : value
          end

          # ---- titles ---------------------------------------------------------

          # The JIS title set: for each of en and ja, the full title composed
          # from its components, the component titles, and the title-number
          # prefixes.
          def titles
            TITLE_LANGS.each_with_object([]) do |lang, list|
              add_title(list, full_title(lang), lang, "main")
              %w(intro main part).each do |component|
                add_title(list, attr("title-#{component}-#{lang}"), lang,
                          "title-#{component}")
              end
              add_title_prefixes(list, lang)
            end
          end

          def full_title(lang)
            main = blank_to_nil(attr("title-main-#{lang}"))
            intro = blank_to_nil(attr("title-intro-#{lang}"))
            part = blank_to_nil(attr("title-part-#{lang}") ||
              attr("title-complementary-#{lang}"))
            title = main
            title = "#{intro} -- #{title}" if intro
            title = "#{title} -- #{part}" if part
            title
          end

          def add_title_prefixes(list, lang)
            {
              "part" => partnumber,
              "amendment" => attr("amendment-number"),
              "corrigendum" => attr("corrigendum-number"),
              "addendum" => attr("addendum-number"),
              "supplement" => attr("supplement-number"),
              "extract" => attr("extract-number"),
            }.each do |key, value|
              next if value.nil? || value.to_s.empty?

              template = ::Metanorma::Document::Builder::Labels.default
                .nested_label(["title_prefixes", key], language: lang)
              next unless template

              add_title(list, template.gsub(/\{\{\s*var1\s*\}\}/, value.to_s),
                        lang, "title-#{key}-prefix")
            end
          end

          def partnumber
            value = attr("partnumber").to_s
            value.empty? ? nil : value
          end

          def add_title(list, text, language, type)
            text = blank_to_nil(text)
            return unless text

            list << B::Title.new(
              type: type,
              content: Metanorma::Utils.smartformat(text.to_s),
              language: language,
            )
          end

          def blank_to_nil(value)
            value.nil? || value.empty? ? nil : value
          end

          # ---- identifiers ----------------------------------------------------

          def identifiers
            list = []
            if (id = primary_identifier)
              list << id
            end
            list.concat(other_identifiers)
            list
          end

          def primary_identifier
            content = if attr?("docidentifier")
                        "PLATEAU #{attr('docidentifier').sub(/\APLATEAU /, '')}"
                      elsif attr("docnumber")
                        "PLATEAU #{attr('docnumber').sub(/\APLATEAU /, '')}"
                      end
            return unless content

            B::Docidentifier.new(type: "PLATEAU", content: content,
                                 primary: true)
          end

          def other_identifiers
            list = []
            Array(split_csv(attr("tc-docnumber"))).each do |n|
              list << B::Docidentifier.new(type: "iso-tc", content: n)
            end
            list << B::Docidentifier.new(type: "ISBN", content: attr("isbn")) if attr("isbn")
            list << B::Docidentifier.new(type: "ISBN10", content: attr("isbn10")) if attr("isbn10")
            Array(split_csv(attr("docidentifier-additional"))).each do |entry|
              type, value = entry.split(":", 2)
              list << B::Docidentifier.new(type: type, content: value)
            end
            list
          end

          # ---- dates ----------------------------------------------------------

          def dates
            list = DATETYPES.filter_map do |type|
              value = attr("#{type}-date")
              B::Date.new(type: type, at: value) if value
            end
            @node.attributes.each_key do |name|
              next unless name == "date" || /\Adate_\d+\z/.match?(name)

              type, value = attr(name).to_s.split(/ /, 2)
              list << B::Date.new(type: type, at: value) if type
            end
            list << B::Date.new(type: "updated", at: attr("revdate")) if attr("revdate")
            list
          end

          # ---- contributors ---------------------------------------------------

          def contributors
            list = []
            list.concat(author_contributors)
            list.concat(publisher_contributors)
            list.concat(sponsor_contributors)
            list
          end

          def author_contributors
            if attr("corporate-author")
              org_contributors(node_sources: ["corporate-author"],
                               role: "author")
            else
              org_contributors(node_sources: %w(publisher pub), role: "author",
                               default: PUBLISHER_NAMES)
            end
          end

          def publisher_contributors
            list = org_contributors(node_sources: %w(publisher pub),
                                    role: "publisher",
                                    default: PUBLISHER_NAMES)
            list.concat(org_contributors(
                          node_sources: ["investigative-organization"],
                          role: "authorizer",
                          desc: "Investigative organization",
                        ))
            list.concat(org_contributors(
                          node_sources: ["investigative-committee"],
                          role: "authorizer",
                          desc: "Investigative committee",
                        ))
            list
          end

          def sponsor_contributors
            list = org_contributors(node_sources: ["sponsor"], role: "enabler")
            list.concat(org_contributors(node_sources: ["authorizer"],
                                         role: "authorizer"))
            list
          end

          # The legacy JIS Front org_attrs_parse: the first source attribute
          # the document states (plain or per-language), its CSV values, or
          # the default organization.
          def org_contributors(node_sources:, role:, default: nil, desc: nil)
            source = node_sources.find { |s| attr?(s) } ||
              node_sources.find do |s|
                LANGS.any? { |l| attr?("#{s}-#{l}") }
              end
            orgs = if source
                     stated_orgs(source)
                   elsif default
                     [{ name: default }]
                   else
                     []
                   end
            orgs.map do |org|
              contributor(role, organization: org_model(org[:name]),
                                description: desc)
            end
          end

          def stated_orgs(source)
            value = attr(source)
            entries = value ? split_csv(value) : []
            return entries.map { |name| { name: name } } if entries.size > 1

            multilingual_org(source)
          end

          def multilingual_org(source)
            value = attr(source)
            if value
              [{ name: value }]
            else
              names = LANGS.each_with_object({}) do |lang, map|
                text = attr("#{source}-#{lang}")
                map[lang] = text if text
              end
              names.empty? ? [] : [{ name: names }]
            end
          end

          def org_model(name)
            names, abbreviation = org_name_and_abbrev(name)
            B::Organization.new(
              name: names,
              abbreviation: (B::LocalizedString.new(content: abbreviation) if abbreviation),
            )
          end

          # The organization names as the semantic XML carries them: a plain
          # name without language, or the multilingual names; the abbreviation
          # from the flavor's organization register.
          def org_name_and_abbrev(name)
            if name.is_a?(Hash)
              names = name.map do |lang, text|
                B::TypedLocalizedString.new(content: text, language: lang)
              end
              [names, ORG_ABBREV[name["en"] || name[:en]]]
            else
              name_str = name.to_s
              if ORG_ABBREV.key?(name_str)
                names = [B::TypedLocalizedString.new(content: name_str)]
                # A full organization name states its abbreviation.
                [names, ORG_ABBREV[name_str]]
              elsif ORG_ABBREV.value?(name_str)
                full = ORG_ABBREV.key(name_str)
                [B::TypedLocalizedString.new(content: full),
                 ORG_ABBREV[full]]
              else
                [B::TypedLocalizedString.new(content: name_str), nil]
              end
            end
          end

          def contributor(role, organization:, description: nil)
            B::Contributor.new(
              role: [B::Contributor::Role.new(
                type: role,
                description: description ? [B::LocalizedMarkedUpString.new(content: description)] : [],
              )],
              organization: organization,
            )
          end

          # ---- edition, version -----------------------------------------------

          def edition
            value = attr("edition")
            value && !value.empty? ? B::Edition.new(content: value) : nil
          end

          def version
            draft = attr("version")
            draft = attr("draft") if draft.nil? || draft.to_s.empty?
            draft = attr("revdate") if draft.nil? || draft.to_s.empty?
            return nil if draft.nil? || draft.to_s.empty?

            B::Version.new(content: draft)
          end

          # ---- status ---------------------------------------------------------

          # PLATEAU's metadata_status: stage and iteration only (no substage).
          def status
            B::Status.new(
              stage: B::Status::Stage.new(content: stage,
                                          abbreviation: attr("docstage-abbrev")),
              iteration: attr("iteration"),
            )
          end

          def stage
            value = attr("status")
            value = attr("docstage") if value.nil? || value.empty?
            value.nil? || value.empty? ? "60" : value
          end

          # ---- copyright ------------------------------------------------------

          def copyright
            from = (attr("copyright-year") || Date.today.year).to_s
            copyright_orgs.map do |name|
              B::Copyright.new(
                from: from,
                owner: [B::ContributionInfo.new(
                  organization: org_model(name),
                )],
              )
            end
          end

          def copyright_orgs
            source = %w(copyright-holder publisher pub).find { |s| attr?(s) }
            if source
              values = split_csv(attr(source))
              values.empty? ? [{ name: PUBLISHER_NAMES }] : values.map { |v| { name: v } }
            else
              [{ name: PUBLISHER_NAMES }]
            end.map { |org| org[:name] }
          end

          # ---- abstract -------------------------------------------------------

          def abstracts
            return [] if @abstract.nil? || @abstract.empty?

            [B::Abstract.new(content: @abstract)]
          end

          # ---- extension ------------------------------------------------------

          def extension
            Ext.new(
              doctype: ::Relaton::Plateau::Doctype.new(
                content: doctype,
                abbreviation: attr("doctype-abbrev"),
              ),
              subdoctype: attr("docsubtype"),
              flavor: "plateau",
              ics: ics_entries,
              structuredidentifier: [structured_identifier].compact,
            )
          end

          def doctype
            value = attr("doctype")&.gsub(/\s+/, "-")&.downcase
            value = DEFAULT_DOCTYPE if value.nil? || value.empty? || value == "article"
            value
          end

          def ics_entries
            Array(split_csv(attr("library-ics"))).map do |code|
              B::ICS.new(code: code, text: Isoics.fetch(code).description)
            rescue StandardError
              B::ICS.new(code: code)
            end
          end

          def structured_identifier
            return nil unless attr("docnumber")

            ::Relaton::Iso::StructuredIdentifier.new(
              project_number: ::Relaton::Iso::ProjectNumber.new(
                content: attr("docnumber"),
                part: int_or_nil(attr("partnumber")&.split("-")&.first),
                subpart: int_or_nil(attr("partnumber")&.split("-")&.last),
                amendment: int_or_nil(attr("amendment-number")),
                corrigendum: int_or_nil(attr("corrigendum-number")),
                origyr: attr("created-date"),
              ),
            )
          end

          def int_or_nil(value)
            value.nil? || value.to_s.empty? ? nil : value.to_i
          end

          def split_csv(value)
            return nil if value.nil? || value.empty?

            value.split(/,\s*/).map(&:strip).reject(&:empty?)
          end
        end
      end
    end
  end
end
