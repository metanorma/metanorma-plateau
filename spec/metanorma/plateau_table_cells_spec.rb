# frozen_string_literal: true

require "tmpdir"
require "fileutils"
require "metanorma"
require "metanorma-plateau"
require "metanorma/plateau/document"

RSpec.describe Metanorma::Plateau::Document::Builder, "table cells" do
  HEADER = <<~ADOC
    = Test title
    :docnumber: 7
    :edition: 5.1
    :revdate: 2026-03-19
    :published-date: 2026-03-19
    :copyright-year: 2026
    :language: ja
    :title-main-ja: 用語テスト
    :title-main-en: Terminology test
    :publisher: 国土交通省　都市局
    :sponsor: （協力）内閣府　地方創生推進事務局
    :doctype: handbook
    :mn-document-class: plateau
    :mn-output-extensions: xml,html
    :local-cache-only:
    :sort-biblio: false
  ADOC

  def compile_model(adoc)
    Dir.mktmpdir("plateau-table-spec") do |dir|
      source = File.join(dir, "document.adoc")
      File.write(source, adoc)
      out = File.join(dir, "out")
      FileUtils.mkdir_p(out)
      compiler = Metanorma::Compile.new
      compiler.compile(source, type: :plateau, extension_keys: [:xml],
                               output_dir: out, agree_to_terms: true,
                               install_fonts: false, novalid: true,
                               base_dir: dir, frontend: :model)
      expect(compiler.errors).to eq([])
      File.read(File.join(out, "document.xml"), encoding: "UTF-8")
    end
  end

  it "applies the AsciiDoc column cell style to data cells" do
    adoc = HEADER + <<~ADOC

      == 概要

      [cols="1,2a"]
      |===
      h| 項目 h| 説明
      | 単純 | *強調* 本文
      |===
    ADOC
    xml = compile_model(adoc)

    # Header cells stay plain text.
    expect(xml).to match(%r{<th [^>]*>項目</th>})
    expect(xml).to match(%r{<th [^>]*>説明</th>})
    # A plain column data cell stays inline; an AsciiDoc column cell wraps
    # its inline content in a paragraph.
    expect(xml).to match(%r{<td [^>]*>単純</td>})
    expect(xml).to match(
      %r{<td [^>]*>\s*<p [^>]*><strong>強調</strong> 本文</p>\s*</td>},
    )
  end

  it "parses a multi-block AsciiDoc table cell into its blocks" do
    adoc = HEADER + <<~ADOC

      == 概要

      [cols="1a,2a"]
      |===
      | 項目 | 説明
      | 単純 | 第一段落。

      第二段落。

      . 項目一
      . 項目二
      |===
    ADOC
    xml = compile_model(adoc)

    expect(xml).to match(
      %r{<td [^>]*>\s*<p [^>]*>第一段落。</p>\s*<p [^>]*>第二段落。</p>}m,
    )
    expect(xml).to match(
      %r{<ol\b[^>]*>\s*<li\b[^>]*>\s*<p\b[^>]*>項目一</p>\s*</li>\s*<li\b[^>]*>\s*<p\b[^>]*>項目二</p>}m,
    )
  end
end
