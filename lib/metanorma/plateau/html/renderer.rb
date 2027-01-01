# frozen_string_literal: true

module Metanorma
  module Plateau
    module Html
      # PLATEAU documents render JIS-style, under the PLATEAU theme and
      # with a cover of their own.
      class Renderer < Metanorma::Jis::Html::Renderer
        @theme_dir = THEME_DIR

        def front_matter_assigns(doc)
          bibdata = doc.bibdata
          super.merge(bibdata ? cover_assigns(bibdata) : {})
        end

        def cover_assigns(bibdata)
          {
            "publisher_name" => cover_publisher(bibdata),
            "edition" => cover_edition(bibdata),
            "date" => cover_issue_date(bibdata),
            "other_title" => cover_other_title(bibdata),
            "doctype" => cover_doctype_label(bibdata),
            "stage" => cover_draft_label(bibdata),
          }
        end

        def cover_publisher(bibdata)
          publisher = Array(safe_attr(bibdata, :contributor)).find do |c|
            Array(safe_attr(c, :role)).any? do |role|
              safe_attr(role, :type) == "publisher"
            end
          end
          cover_subdivision_name(safe_attr(publisher, :organization))
        end

        # metanorma has this after 3.6.30. It is repeated here so that the
        # cover also renders with the older releases the gemspec allows.
        def cover_subdivision_name(subdivision)
          Array(safe_attr(subdivision, :name)).each do |name|
            text = cover_date_text(name) ||
              Array(safe_attr(name, :content)).join
            return text.strip unless text.strip.empty?
          end
          nil
        end

        # The type in the document language. metanorma reads <doctype> of this
        # model only after 3.6.30.
        def cover_doctype_value(bibdata)
          types = Array(safe_attr(safe_attr(bibdata, :ext), :doctype_element))
          type = types.find { |t| safe_attr(t, :language) == language } ||
            types.first
          cover_date_text(type) || super
        end

        # The edition as the presentation XML words it in the document
        # language (第5.1版)
        def cover_edition(bibdata)
          edition = Array(safe_attr(bibdata, :edition))
            .find { |e| safe_attr(e, :language) == language }
          safe_attr(edition, :content)&.sub(/\A\p{Ll}/, &:upcase)
        end

        # The issue date in the PLATEAU wording ("… 発行"); a revision
        # date stands unlabelled for a document with no issue date.
        def cover_issue_date(bibdata)
          published = cover_first_date(bibdata, "published")
          return cover_first_date(bibdata, "updated") unless published

          labels = IsoDoc::Plateau::I18n
            .new(language, language == "ja" ? "Jpan" : "Latn").get
          labels["published_date_labelled"].gsub("%") { published }
        end

        # The first date of a type is the one in the document language
        def cover_first_date(bibdata, type)
          date = Array(safe_attr(bibdata, :date))
            .find { |d| safe_attr(d, :type) == type }
          cover_date_text(date) || cover_date_text(safe_attr(date, :on))
        end

        # The English title of a Japanese document, and the reverse
        def cover_other_title(bibdata)
          title = bibdata.title_for(language == "ja" ? "en" : "ja")&.to_s
          return if title.to_s.empty? || title == extract_display_title(bibdata)

          title
        end

        # Only a draft states its stage: by abbreviation where it has
        # one, else by name, never by its numeric code
        def cover_draft_label(bibdata)
          return unless cover_draft_stage?(bibdata)

          abbreviation = bibdata.cover_stage_abbreviation.to_s
          return "#{abbreviation} stage" unless abbreviation.empty?

          cover_stage_name(bibdata)
        end

        def cover_stage_name(bibdata)
          stage = Array(safe_attr(safe_attr(bibdata, :status), :stage))
            .find { |s| safe_attr(s, :language) == language }
          Array(stage&.value).join.strip[/\A\D.*/]
        end
      end
    end
  end
end
