require "spec_helper"

RSpec.describe "PLATEAU HTML cover" do
  def bibdata(stage: "60", stages_ja: nil, extra: "")
    <<~XML
      <metanorma xmlns="https://www.metanorma.org/ns/standoc" type="presentation" flavor="plateau">
      <bibdata type="standard">
        <title language="en" type="title-main">Handbook of 3D City Models</title>
        <title language="ja" type="title-main">3D都市モデル標準製品仕様書</title>
        <docidentifier type="PLATEAU" primary="true">PLATEAU 1</docidentifier>
        #{extra}
        <language current="true">ja</language><script current="true">Jpan</script>
        <status><stage language="">#{stage}</stage>#{stages_ja}</status>
        <ext><doctype language="ja">ガイドブック</doctype><flavor>plateau</flavor></ext>
      </bibdata>
      <sections/>
      </metanorma>
    XML
  end

  let(:metadata) do
    <<~XML
      <date type="published">令和8年3月19日</date>
      <date type="updated">令和8年3月19日</date>
      <contributor><role type="publisher"/><organization><name>国土交通省 都市局</name></organization></contributor>
      <edition language="">5.1</edition><edition language="ja">第5.1版</edition>
    XML
  end

  def render(xml)
    Dir.mktmpdir do |dir|
      out = File.join(dir, "cover.html")
      Metanorma::Plateau::Processor.new
        .output(xml, File.join(dir, "cover.presentation.xml"), out, :html)
      Nokogiri::HTML(File.read(out, encoding: "utf-8"))
    end
  end

  def cover_lines(html)
    html.at("section[aria-label='Cover']").xpath(".//text()")
      .map { |t| t.text.strip }.reject(&:empty?)
  end

  it "shows the PLATEAU lines and no numeric stage" do
    html = render(bibdata(extra: metadata))

    expect(cover_lines(html)).to eq [
      "国土交通省 都市局", "PLATEAU 1", "第5.1版", "令和8年3月19日　発行",
      "3D都市モデル標準製品仕様書", "Handbook of 3D City Models",
      "PLATEAU ガイドブック"
    ]
    expect(html.at(".header-doc-num").text).to eq "PLATEAU 1"
  end

  it "names the stage of a draft and leaves out missing lines" do
    html = render(bibdata(stage: "30",
                          stages_ja: '<stage language="ja">委員会原案</stage>'))

    expect(cover_lines(html)).to eq [
      "PLATEAU 1", "3D都市モデル標準製品仕様書", "Handbook of 3D City Models",
      "PLATEAU ガイドブック", "委員会原案"
    ]
    expect(html.css("section[aria-label='Cover'] p:empty")).to be_empty
  end
end
