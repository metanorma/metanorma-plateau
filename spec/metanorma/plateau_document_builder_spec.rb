# frozen_string_literal: true

require "tmpdir"
require "fileutils"
require "metanorma"
require "metanorma-plateau"
require "metanorma/plateau/document"

RSpec.describe Metanorma::Plateau::Document::Builder do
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
    Dir.mktmpdir("plateau-model-spec") do |dir|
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

  it "builds the PLATEAU bibliographic record, abstract and colophon" do
    xml = compile_model(HEADER + <<~ADOC)

      [abstract]
      == はじめに

      * 本文。

      == 概要

      本文。
    ADOC

    expect(xml).to include('flavor="plateau"')
    expect(xml.index('<title language="en" type="main">')).to be <
      xml.index('<title language="ja" type="main">')
    expect(xml).to include('<docidentifier type="PLATEAU" primary="true">PLATEAU 7</docidentifier>')
    expect(xml).to include("<doctype>handbook</doctype>")
    expect(xml).to include("<language>ja</language>")
    expect(xml.scan("<abstract").size).to eq(2)
    expect(xml).to include("<preface>")
    expect(xml).to include("第5.1版")
    expect(xml).to include("令和8年3月19日　発行")
    expect(xml).to include("国土交通省　都市局")
    expect(xml).to include("（協力）内閣府　地方創生推進事務局")
  end

  it "reads header attributes across comments and keeps the coverpage image" do
    header = HEADER + <<~ADOC
      // parked note
      :coverpage-image: images/coverpage.png
    ADOC
    xml = compile_model(header + <<~ADOC)

      == 概要

      本文。
    ADOC

    expect(xml).to include("<title language=\"ja\" type=\"main\">")
    expect(xml).to include(
      '<coverpage-image><image src="images/coverpage.png"/></coverpage-image>'
    )
  end

  it "omits empty colophon date and sponsor paragraphs" do
    header = HEADER.lines.reject do |line|
      line.start_with?(":published-date:", ":sponsor:")
    end.join
    xml = compile_model(header + <<~ADOC)

      == 概要

      本文。
    ADOC

    expect(xml).to include('anchor="_colophon_title"')
    expect(xml).to include('anchor="_colophon_author"')
    expect(xml).not_to include("_colophon_date_published")
    expect(xml).not_to include("_colophon_sponsor")
    expect(xml).not_to include("[_colophon")
  end

  it "classifies an authored heading attribute and nests normative references" do
    xml = compile_model(HEADER + <<~ADOC)

      == 概要

      [heading="Normative references"]
      [bibliography]
      === 引用規格等

      [.boilerplate]
      --
      引用規格の説明。
      --

      ==== 本文

      本文。
    ADOC

    expect(xml).to include('normative="true"')
    expect(xml).to include('obligation="informative"')
    expect(xml).to include(">引用規格等</title>")
    expect(xml).to include("引用規格の説明。")
    expect(xml).not_to include("次に掲げる引用規格")
  end

  it "adds the terms boilerplate at a root terms section" do
    xml = compile_model(HEADER + <<~ADOC)

      == Terms and definitions

      === 地物

      実世界の現象の抽象概念。
    ADOC

    expect(xml).to include("<terms")
    expect(xml).to include("この規格で用いる主な用語")
    expect(xml).to include('anchor="term-地物"')
  end

  it "keeps the terms wrapper clause and does not add nested terms boilerplate" do
    xml = compile_model(HEADER + <<~ADOC)

      == 概要

      [heading=terms and definitions]
      === 本書で使用する用語

      [.boilerplate]
      --
      本書では、以下の用語を使用する。
      --

      ==== 用語と定義

      ===== 地物

      実世界の現象の抽象概念。

      [.nonterm]
      ==== 用語の利用例

      本文。
    ADOC

    expect(xml).to include('type="terms"')
    expect(xml).to include("<terms")
    expect(xml).to include("本書では、以下の用語を使用する。")
    expect(xml).to include('anchor="term-地物"')
    expect(xml).to include("用語の利用例")
    expect(xml.index(">用語と定義<")).to be < xml.index(">用語の利用例<")
    expect(xml).not_to include("この規格で用いる主な用語")
  end

  it "builds OGC requirement and recommendation provision blocks" do
    xml = compile_model(HEADER + <<~ADOC)

      == 概要

      [requirements_class]
      .留意事項
      ====
      [%metadata]
      identifier:: /req/decision
      subject:: 標準作業手順
      description:: 留意事項の説明
      requirement:: /att/decision/1
      ====

      [requirement]
      .単位付き数値には必ずuom属性を指定
      ====
      [%metadata]
      identifier:: /att/quality/17
      subject:: 標準作業手順
      class:: 留意事項
      [statement]
      --
      単位付き数値型の属性には、かならずuom属性により、単位を指定する。
      --
      ====

      [recommendation]
      .幾何オブジェクトの空間参照系条件
      ====
      [%metadata]
      identifier:: /rec/gm/1
      subject:: 妥当な幾何オブジェクトの要件
      [statement]
      --
      データ製品に含まれる幾何オブジェクトの2次元座標の空間参照系は、「日本測地系2011における経緯度座標系」とする。
      --
      ====
    ADOC

    expect(xml).to include('model="ogc" type="class" anchor="/req/decision"')
    expect(xml).to include("<identifier>/att/decision/1</identifier>")
    expect(xml).to include('anchor="/att/quality/17"')
    expect(xml).to include("<title>単位付き数値には必ずuom属性を指定</title>")
    expect(xml).to include('anchor="/rec/gm/1"')
    expect(xml).to include("<recommendation")
  end

  it "builds repeated headings from resolved includes with title-derived ids" do
    Dir.mktmpdir("plateau-model-spec") do |dir|
      File.write(File.join(dir, "child_a.adoc"), <<~ADOC)
        ====== FacilityIdAttribute

        参照。
      ADOC
      File.write(File.join(dir, "child_b.adoc"), <<~ADOC)
        ====== FacilityIdAttribute

        参照。
      ADOC
      source = File.join(dir, "document.adoc")
      File.write(source, HEADER + <<~ADOC)

        == 概要

        [[sec_a]]
        === 子セクションA

        include::child_a.adoc[]

        [[sec_b]]
        === 子セクションB

        include::child_b.adoc[]
      ADOC
      out = File.join(dir, "out")
      FileUtils.mkdir_p(out)
      compiler = Metanorma::Compile.new
      compiler.compile(source, type: :plateau, extension_keys: [:xml],
                               output_dir: out, agree_to_terms: true,
                               install_fonts: false, novalid: true,
                               base_dir: dir, frontend: :model)
      expect(compiler.errors).to eq([])
      xml = File.read(File.join(out, "document.xml"), encoding: "UTF-8")
      expect(xml.scan("FacilityIdAttribute").size).to eq(2)
    end
  end
end
