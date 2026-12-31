module Metanorma
  module Plateau
    module Presentation
    # ISO-default list numbering. The JIS flavor reopens
    # Metanorma::Presentation::XrefGen::OlTypeProvider with its own scheme, and its
    # autoload can land after any same-module reopen (superclass
    # resolution during the Xref class body loads isodoc/jis/xref).
    # Prepending keeps the ISO scheme winning regardless of load order.
    module OlTypeProvider
      def ol_type(list, depth)
        return list["type"].to_sym if list["type"]
        return :arabic if [2, 7].include? depth
        return :alphabet if [1, 6].include? depth
        return :alphabet_upper if [4, 9].include? depth
        return :roman if [3, 8].include? depth
        return :roman_upper if [5, 10].include? depth

        :arabic
      end
    end

    class Counter < Metanorma::Presentation::XrefGen::Counter
    end

    class Xref < Metanorma::Jis::Presentation::Xref
      def initialize(lang, script, klass, i18n, options)
        @iso = ::Metanorma::Iso::Presentation::Xref.new(lang, script, klass, i18n, options)
        super
      end

      def clause_order_main(_docxml)
        [
          {
            path: "//sections/introduction | //sections/clause | " \
                  "//sections/terms | //sections/definitions | " \
                  "//sections/references", multi: true
          },
        ]
      end

      def middle_section_asset_names(doc)
        middle_sections =
          "//clause[@type = 'scope'] | #{@klass.norm_ref_xpath} | " \
          "//sections/terms | //preface/* | " \
          "//sections/definitions | //clause[parent::sections]"
        # sequential_asset_names(doc.xpath(ns(middle_sections)))
        middle_asset_names(doc.xpath(ns(middle_sections)))
      end

      def hiersep
        "-"
      end

      # container makes numbering be prefixed with the parent clause reference
      def middle_asset_names(clause, container: false)
        sequential_formula_names(clause, container:)
        sequential_permission_names(clause, container:)
        clause.each do |c|
          num = @anchors.dig(c["id"], :label) || @anchors.dig(c["id"], :xref) ||
            c.at(ns("./title"))&.text
          hierarchical_table_names(c, num)
          hierarchical_figure_names(c, num)
        end
      end

      def hierarchical_figure_names(clauses, num)
        c = Metanorma::Presentation::XrefGen::Counter.new
        j = 0
        nodeSet(clauses).each do |clause|
          clause.xpath(ns(FIGURE_NO_CLASS)).noblank.each do |t|
            labelled_ancestor(t, %w(figure)) and next # do not label nested figure
            j = subfigure_increment(j, c, t)
            sublabel = subfigure_label(j)
            figure_anchor(t, sublabel, hiersemx(clause, num, c, t), "figure")
          end
          hierarchical_figure_class_names(clause, num)
        end
      end

      def hierarchical_figure_class_names(clause, num)
        c = {}
        j = 0
        clause.xpath(ns(".//figure[@class][not(@class = 'pseudocode')]"))
          .noblank.each do |t|
          c[t["class"]] ||= Metanorma::Presentation::XrefGen::Counter.new
          labelled_ancestor(t, %w(figure)) and next
          j = subfigure_increment(j, c[t["class"]], t)
          sublabel = j.zero? ? nil : "#{(j + 96).chr})"
          figure_anchor(t, sublabel, hiersemx(clause, num, c[t["class"]], t),
                        t["class"])
        end
      end

      def list_item_anchor_names(list, list_anchor, depth, prev_label,
refer_list)
        @iso.anchors.merge!(@anchors)
        @iso.list_item_anchor_names(list, list_anchor, depth, prev_label,
                                    refer_list)
        @anchors.merge!(@iso.anchors)
      end

      def list_item_value(entry, counter, depth, opts)
        @iso.anchors.merge!(@anchors)
        @iso.list_item_value(entry, counter, depth, opts)
        @anchors.merge!(@iso.anchors)
      end
    end
  end
end

# After the class bodies above have resolved Metanorma::Jis::Presentation::Xref (and so
# loaded the JIS OlTypeProvider reopen), pin the ISO scheme.
Metanorma::Presentation::XrefGen::Counter.prepend(Metanorma::Plateau::Presentation::OlTypeProvider)
Metanorma::Jis::Presentation::Counter.prepend(Metanorma::Plateau::Presentation::OlTypeProvider)
end
