require "spec_helper"

RSpec.describe Metanorma::Presentation do
  it "processes IsoXML tables" do
    input = <<~INPUT
      <iso-standard xmlns="http://riboseinc.com/isoxml">
            <bibdata><language>en</language></bibdata>
            <sections>
            <clause id="A">
              <table id="tableD-1" alt="tool tip" summary="long desc" width="70%" keep-with-next="true" keep-lines-together="true">
          <name>Repeatability and reproducibility of <em>husked</em> rice yield<fn reference="1"><p>X</p></fn></name>
          <colgroup>
          <col width="30%"/>
          <col width="20%"/>
          <col width="20%"/>
          <col width="20%"/>
          <col width="10%"/>
          </colgroup>
          <thead>
            <tr>
              <td rowspan="2" align="left">Description</td>
              <td colspan="4" align="center">Rice sample</td>
            </tr>
            <tr>
              <td valign="top" align="left">Arborio</td>
              <td valign="middle" align="center">Drago<fn reference="a">
          <p id="_0fe65e9a-5531-408e-8295-eeff35f41a55">Parboiled rice.</p>
        </fn></td>
              <td valign="bottom" align="center">Balilla<fn reference="a">
          <p id="_0fe65e9a-5531-408e-8295-eeff35f41a55">Parboiled rice.</p>
        </fn></td>
              <td align="center">Thaibonnet</td>
            </tr>
            </thead>
            <tbody>
            <tr>
              <th align="left">Number of laboratories retained after eliminating outliers</th>
              <td align="center">13</td>
              <td align="center">11</td>
              <td align="center">13</td>
              <td align="center">13</td>
            </tr>
            <tr>
              <td align="left">Mean value, g/100 g</td>
              <td align="center">81,2</td>
              <td align="center">82,0</td>
              <td align="center">81,8</td>
              <td align="center">77,7</td>
            </tr>
            </tbody>
            <tfoot>
            <tr>
              <td align="left">Reproducibility limit, <stem type="AsciiMath">R</stem> (= 2,83 <stem type="AsciiMath">s_R</stem>)</td>
              <td align="center">2,89</td>
              <td align="center">0,57</td>
              <td align="center">2,26</td>
              <td align="center">6,06</td>
            </tr>
          </tfoot>
          <key>
          <dl>
          <dt>Drago</dt>
        <dd>A type of rice</dd>
          <dt>**</dt>
        <dd><p>米の一種</p></dd>
        </dl>
        </key>
              <source status="generalisation">
          <origin bibitemid="ISO712" type="inline" citeas="">
            <localityStack>
              <locality type="section">
                <referenceFrom>1</referenceFrom>
              </locality>
            </localityStack>
          </origin>
          <modification>
            <p id="_">with adjustments</p>
          </modification>
        </source>
        <note><p>This is a table about rice</p></note>
        </table>
        <table id="tableD-2" unnumbered="true">
        <tbody><tr><td>A</td></tr></tbody>
        </table>
        </clause>
        </sections>
        <bibliography><references id="_normative_references" obligation="informative" normative="true"><title>Normative References</title>
        <bibitem id="ISO712" type="standard">
          <title format="text/plain">Cereals or cereal products</title>
          <title type="main" format="text/plain">Cereals and cereal products</title>
          <docidentifier type="ISO">ISO 712</docidentifier>
          <contributor>
            <role type="publisher"/>
            <organization>
              <name>International Organization for Standardization</name>
            </organization>
          </contributor>
        </bibitem>
      </bibliography>
        </iso-standard>
    INPUT

    presxml = <<~OUTPUT
       <iso-standard xmlns="http://riboseinc.com/isoxml" type="presentation">
          <bibdata>
             <language current="true">en</language>
          </bibdata>
          <preface>
             <clause type="toc" id="_" displayorder="1">
                <fmt-title depth="1" id="_">Contents</fmt-title>
             </clause>
          </preface>
          <sections>
             <clause id="A" displayorder="2">
                <fmt-title depth="1" id="_">
                   <span class="fmt-caption-label">
                      <semx element="autonum" source="A">1</semx>
                   </span>
                </fmt-title>
                <fmt-xref-label>
                   <span class="fmt-element-name">Clause</span>
                   <semx element="autonum" source="A">1</semx>
                </fmt-xref-label>
                <table id="tableD-1" alt="tool tip" summary="long desc" width="70%" keep-with-next="true" keep-lines-together="true" autonum="1-1">
                   <name id="_">
                      Repeatability and reproducibility of
                      <em>husked</em>
                      rice yield
                      <fn reference="1" target="_" original-id="_">
                         <p>X</p>
                         <fmt-fn-label>
                            <span class="fmt-caption-label">
                               <sup>
                                  <semx element="autonum" source="_">1</semx>
                                  <span class="fmt-label-delim">)</span>
                               </sup>
                            </span>
                         </fmt-fn-label>
                      </fn>
                   </name>
                   <fmt-name id="_">
                      <span class="fmt-caption-label">
                         <span class="fmt-element-name">Table</span>
                         <semx element="autonum" source="A">1</semx>
                         <span class="fmt-autonum-delim">-</span>
                         <semx element="autonum" source="tableD-1">1</semx>
                      </span>
                      <span class="fmt-caption-delim"> — </span>
                      <semx element="name" source="_">
                         Repeatability and reproducibility of
                         <em>husked</em>
                         rice yield
                         <fn reference="1" id="_" target="_">
                            <p>X</p>
                            <fmt-fn-label>
                               <span class="fmt-caption-label">
                                  <sup>
                                     <semx element="autonum" source="_">1</semx>
                                     <span class="fmt-label-delim">)</span>
                                  </sup>
                               </span>
                            </fmt-fn-label>
                         </fn>
                      </semx>
                   </fmt-name>
                   <fmt-xref-label>
                      <span class="fmt-element-name">Table</span>
                      <semx element="autonum" source="A">1</semx>
                      <span class="fmt-autonum-delim">-</span>
                      <semx element="autonum" source="tableD-1">1</semx>
                   </fmt-xref-label>
                   <colgroup>
                      <col width="30%"/>
                      <col width="20%"/>
                      <col width="20%"/>
                      <col width="20%"/>
                      <col width="10%"/>
                   </colgroup>
                   <thead>
                      <tr>
                         <td rowspan="2" align="left">Description</td>
                         <td colspan="4" align="center">Rice sample</td>
                      </tr>
                      <tr>
                         <td valign="top" align="left">Arborio</td>
                         <td valign="middle" align="center">
                            Drago
                            <fn reference="a" id="_" target="_">
                               <p original-id="_">Parboiled rice.</p>
                               <fmt-fn-label>
                                  <span class="fmt-caption-label">
                                     <sup>
                                        <semx element="autonum" source="_">a</semx>
                                        <span class="fmt-label-delim">)</span>
                                     </sup>
                                  </span>
                               </fmt-fn-label>
                            </fn>
                         </td>
                         <td valign="bottom" align="center">
                            Balilla
                            <fn reference="a" id="_" target="_">
                               <p id="_">Parboiled rice.</p>
                               <fmt-fn-label>
                                  <span class="fmt-caption-label">
                                     <sup>
                                        <semx element="autonum" source="_">a</semx>
                                        <span class="fmt-label-delim">)</span>
                                     </sup>
                                  </span>
                               </fmt-fn-label>
                            </fn>
                         </td>
                         <td align="center">Thaibonnet</td>
                      </tr>
                   </thead>
                   <tbody>
                      <tr>
                         <th align="left">Number of laboratories retained after eliminating outliers</th>
                         <td align="center">13</td>
                         <td align="center">11</td>
                         <td align="center">13</td>
                         <td align="center">13</td>
                      </tr>
                      <tr>
                         <td align="left">Mean value, g/100 g</td>
                         <td align="center">81,2</td>
                         <td align="center">82,0</td>
                         <td align="center">81,8</td>
                         <td align="center">77,7</td>
                      </tr>
                   </tbody>
                   <tfoot>
                      <tr id="_">
                         <td id="_" colspan="5">
                         <key>
                         <name>Key</name>
                            <dl>
                               <dt>Drago</dt>
                               <dd>
                                  <span class="fmt-dt-delim">: </span>
                                  A type of rice
                               </dd>
                               <dt>**</dt>
                               <dd>
                                  <p>
                                     <span class="fmt-dt-delim">: </span>
                                     米の一種
                                  </p>
                               </dd>
                            </dl>
                            </key>
                         </td>
                      </tr>
                      <tr>
                         <td align="left">
                            Reproducibility limit,
                            <stem type="AsciiMath" id="_">R</stem>
                            <fmt-stem type="AsciiMath">
                               <semx element="stem" source="_">R</semx>
                            </fmt-stem>
                            (= 2,83
                            <stem type="AsciiMath" id="_">s_R</stem>
                            <fmt-stem type="AsciiMath">
                               <semx element="stem" source="_">s_R</semx>
                            </fmt-stem>
                            )
                         </td>
                         <td align="center">2,89</td>
                         <td align="center">0,57</td>
                         <td align="center">2,26</td>
                         <td align="center">6,06</td>
                      </tr>
                      <tr id="_">
                         <td id="_" colspan="5">
                            <note>
                               <fmt-name id="_">
                                  <span class="fmt-caption-label">
                                     <span class="fmt-element-name">NOTE</span>
                                  </span>
                                  <span class="fmt-label-delim">
                                     <tab/>
                                  </span>
                               </fmt-name>
                               <p>This is a table about rice</p>
                            </note>
                            <fmt-footnote-container>
                               <fmt-fn-body id="_" target="_" reference="1">
                                  <semx element="fn" source="_">
                                     <p>
                                        <fmt-fn-label>
                                           <span class="fmt-caption-label">
                                              Footnote
                                              <sup>
                                                 <semx element="autonum" source="_">1</semx>
                                                 <span class="fmt-label-delim">)</span>
                                              </sup>
                                           </span>
                                           <span class="fmt-caption-delim">
                                              <tab/>
                                           </span>
                                        </fmt-fn-label>
                                        X
                                     </p>
                                  </semx>
                               </fmt-fn-body>
                               <fmt-fn-body id="_" target="_" reference="a">
                                  <semx element="fn" source="_">
                                     <p id="_">
                                        <fmt-fn-label>
                                           <span class="fmt-caption-label">
                                              Footnote
                                              <sup>
                                                 <semx element="autonum" source="_">a</semx>
                                                 <span class="fmt-label-delim">)</span>
                                              </sup>
                                           </span>
                                           <span class="fmt-caption-delim">
                                              <tab/>
                                           </span>
                                        </fmt-fn-label>
                                        Parboiled rice.
                                     </p>
                                  </semx>
                               </fmt-fn-body>
                            </fmt-footnote-container>
                            <fmt-source>
                               SOURCE:
                               <semx element="source" source="_">
                                  <origin bibitemid="ISO712" type="inline" citeas="" id="_">
                                     <localityStack>
                                        <locality type="section">
                                           <referenceFrom>1</referenceFrom>
                                        </locality>
                                     </localityStack>
                                  </origin>
                                  <semx element="origin" source="_">
                                     <fmt-xref style="reference-tag" target="ISO712" type="inline">ISO 712,  Section 1</fmt-xref>
                                  </semx>
                                  ,
                                  <semx element="modification" source="_">with adjustments</semx>
                               </semx>
                            </fmt-source>
                         </td>
                      </tr>
                   </tfoot>
                   <source status="generalisation" id="_">
                      <origin bibitemid="ISO712" type="inline" citeas="">
                         <localityStack>
                            <locality type="section">
                               <referenceFrom>1</referenceFrom>
                            </locality>
                         </localityStack>
                      </origin>
                      <modification id="_">
                         <p id="_">with adjustments</p>
                      </modification>
                   </source>
                </table>
                <table id="tableD-2" unnumbered="true">
                   <thead> </thead>
                   <tbody>
                      <tr>
                         <td>A</td>
                      </tr>
                   </tbody>
                </table>
             </clause>
             <references id="_" obligation="informative" normative="true" displayorder="3">
                <title id="_">Normative References</title>
                <fmt-title depth="1" id="_">
                   <span class="fmt-caption-label">
                      <semx element="autonum" source="_">2</semx>
                   </span>
                   <span class="fmt-caption-delim">
                      <tab/>
                   </span>
                   <semx element="title" source="_">Normative References</semx>
                </fmt-title>
                <fmt-xref-label>
                   <span class="fmt-element-name">Clause</span>
                   <semx element="autonum" source="_">2</semx>
                </fmt-xref-label>
                <bibitem id="ISO712" type="standard">
                   <biblio-tag>
                              <strong>ISO 712</strong>,
                    </biblio-tag>
                   <formattedref>
                      <span class="stddocTitle">Cereals and cereal products</span>
                   </formattedref>
                   <title format="text/plain">Cereals or cereal products</title>
                   <title type="main" format="text/plain">Cereals and cereal products</title>
                   <docidentifier type="ISO">ISO 712</docidentifier>
                   <docidentifier scope="biblio-tag">ISO 712</docidentifier>
                   <contributor>
                      <role type="publisher"/>
                      <organization>
                         <name>International Organization for Standardization</name>
                      </organization>
                   </contributor>
                </bibitem>
             </references>
          </sections>
          <bibliography>
         </bibliography>
       </iso-standard>
    OUTPUT

    # The table-footnote reference hrefs are single-sourced with the
    # footnote body ids (fn:<id>, IsoDoc::Function::Footnotes#fn_body_id):
    # each anchor must target its body's actual fn:-prefixed id
    pres_output = Metanorma::Plateau::Presentation::XMLConvert
      .new(presxml_options)
      .convert("test", input, true)
    expect((strip_guid(pres_output
      .gsub(/&lt;/, "&#x3c;")
      .gsub(%r{<localized-strings>.*</localized-strings>}m, ""))))
      .to be_xml_equivalent_to (presxml)
    input.sub!("<language>en</language>", "<language>ja</language>")

    presxml = <<~PRESXML
       <iso-standard xmlns="http://riboseinc.com/isoxml" type="presentation">
          <bibdata>
             <language current="true">ja</language>
          </bibdata>
          <preface>
             <clause type="toc" id="_" displayorder="1">
                <fmt-title depth="1" id="_">目　次</fmt-title>
             </clause>
          </preface>
          <sections>
             <clause id="A" displayorder="2">
                <fmt-title depth="1" id="_">
                   <span class="fmt-caption-label">
                      <semx element="autonum" source="A">1</semx>
                   </span>
                </fmt-title>
                <fmt-xref-label>
                   <span class="fmt-element-name">箇条</span>
                    
                   <semx element="autonum" source="A">1</semx>
                </fmt-xref-label>
                <table id="tableD-1" alt="tool tip" summary="long desc" width="70%" keep-with-next="true" keep-lines-together="true" autonum="1-1">
                   <name id="_">
                      Repeatability and reproducibility of
                      <em>husked</em>
                      rice yield
                      <fn reference="1" target="_" original-id="_">
                         <p>X</p>
                         <fmt-fn-label>
                            <span class="fmt-caption-label">
                               <sup>
                                  <semx element="autonum" source="_">1</semx>
                                  <span class="fmt-label-delim">)</span>
                               </sup>
                            </span>
                         </fmt-fn-label>
                      </fn>
                   </name>
                   <fmt-name id="_">
                      <span class="fmt-caption-label">
                         <span class="fmt-element-name">表</span>
                          
                         <semx element="autonum" source="A">1</semx>
                         <span class="fmt-autonum-delim">-</span>
                         <semx element="autonum" source="tableD-1">1</semx>
                      </span>
                      <span class="fmt-caption-delim"> — </span>
                      <semx element="name" source="_">
                         Repeatability and reproducibility of
                         <em>husked</em>
                         rice yield
                         <fn reference="1" id="_" target="_">
                            <p>X</p>
                            <fmt-fn-label>
                               <span class="fmt-caption-label">
                                  <sup>
                                     <semx element="autonum" source="_">1</semx>
                                     <span class="fmt-label-delim">)</span>
                                  </sup>
                               </span>
                            </fmt-fn-label>
                         </fn>
                      </semx>
                   </fmt-name>
                   <fmt-xref-label>
                      <span class="fmt-element-name">表</span>
                       
                      <semx element="autonum" source="A">1</semx>
                      <span class="fmt-autonum-delim">-</span>
                      <semx element="autonum" source="tableD-1">1</semx>
                   </fmt-xref-label>
                   <colgroup>
                      <col width="30%"/>
                      <col width="20%"/>
                      <col width="20%"/>
                      <col width="20%"/>
                      <col width="10%"/>
                   </colgroup>
                   <thead>
                      <tr>
                         <td rowspan="2" align="left">Description</td>
                         <td colspan="4" align="center">Rice sample</td>
                      </tr>
                      <tr>
                         <td valign="top" align="left">Arborio</td>
                         <td valign="middle" align="center">
                            Drago
                            <fn reference="a" id="_" target="_">
                               <p original-id="_">Parboiled rice.</p>
                               <fmt-fn-label>
                                  <span class="fmt-caption-label">
                                     <sup>
                                        <semx element="autonum" source="_">a</semx>
                                        <span class="fmt-label-delim">)</span>
                                     </sup>
                                  </span>
                               </fmt-fn-label>
                            </fn>
                         </td>
                         <td valign="bottom" align="center">
                            Balilla
                            <fn reference="a" id="_" target="_">
                               <p id="_">Parboiled rice.</p>
                               <fmt-fn-label>
                                  <span class="fmt-caption-label">
                                     <sup>
                                        <semx element="autonum" source="_">a</semx>
                                        <span class="fmt-label-delim">)</span>
                                     </sup>
                                  </span>
                               </fmt-fn-label>
                            </fn>
                         </td>
                         <td align="center">Thaibonnet</td>
                      </tr>
                   </thead>
                   <tbody>
                      <tr>
                         <th align="left">Number of laboratories retained after eliminating outliers</th>
                         <td align="center">13</td>
                         <td align="center">11</td>
                         <td align="center">13</td>
                         <td align="center">13</td>
                      </tr>
                      <tr>
                         <td align="left">Mean value, g/100 g</td>
                         <td align="center">81,2</td>
                         <td align="center">82,0</td>
                         <td align="center">81,8</td>
                         <td align="center">77,7</td>
                      </tr>
                   </tbody>
                   <tfoot>
                      <tr id="_">
                         <td id="_" colspan="5">
                          <key>
                               <name>記号説明</name>
                               <dl>
                                  <dt>Drago</dt>
                                  <dd>
                                     <span class="fmt-dt-delim">：</span>
                                     A type of rice
                                  </dd>
                                  <dt>**</dt>
                                  <dd>
                                     <p>
                                        <span class="fmt-dt-delim">：</span>
                                        米の一種
                                     </p>
                                  </dd>
                               </dl>
                            </key>
                         </td>
                      </tr>
                      <tr>
                         <td align="left">
                            Reproducibility limit,
                            <stem type="AsciiMath" id="_">R</stem>
                            <fmt-stem type="AsciiMath">
                               <semx element="stem" source="_">R</semx>
                            </fmt-stem>
                            (= 2,83
                            <stem type="AsciiMath" id="_">s_R</stem>
                            <fmt-stem type="AsciiMath">
                               <semx element="stem" source="_">s_R</semx>
                            </fmt-stem>
                            )
                         </td>
                         <td align="center">2,89</td>
                         <td align="center">0,57</td>
                         <td align="center">2,26</td>
                         <td align="center">6,06</td>
                      </tr>
                      <tr id="_">
                         <td id="_" colspan="5">
                            <note>
                               <fmt-name id="_">
                                  <span class="fmt-caption-label">
                                     <span class="fmt-element-name">注記</span>
                                  </span>
                                  <span class="fmt-label-delim">
                                     <tab/>
                                  </span>
                               </fmt-name>
                               <p>This is a table about rice</p>
                            </note>
                            <fmt-footnote-container>
                               <fmt-fn-body id="_" target="_" reference="1">
                                  <semx element="fn" source="_">
                                     <p>
                                        <fmt-fn-label>
                                           <span class="fmt-caption-label">
                                              注
                                              <sup>
                                                 <semx element="autonum" source="_">1</semx>
                                                 <span class="fmt-label-delim">)</span>
                                              </sup>
                                           </span>
                                           <span class="fmt-caption-delim">
                                              <tab/>
                                           </span>
                                        </fmt-fn-label>
                                        X
                                     </p>
                                  </semx>
                               </fmt-fn-body>
                               <fmt-fn-body id="_" target="_" reference="a">
                                  <semx element="fn" source="_">
                                     <p id="_">
                                        <fmt-fn-label>
                                           <span class="fmt-caption-label">
                                              注
                                              <sup>
                                                 <semx element="autonum" source="_">a</semx>
                                                 <span class="fmt-label-delim">)</span>
                                              </sup>
                                           </span>
                                           <span class="fmt-caption-delim">
                                              <tab/>
                                           </span>
                                        </fmt-fn-label>
                                        Parboiled rice.
                                     </p>
                                  </semx>
                               </fmt-fn-body>
                            </fmt-footnote-container>
                            <fmt-source>
                               出典： 
                               <semx element="source" source="_">
                                  <origin bibitemid="ISO712" type="inline" citeas="" id="_">
                                     <localityStack>
                                        <locality type="section">
                                           <referenceFrom>1</referenceFrom>
                                        </locality>
                                     </localityStack>
                                  </origin>
                                  <semx element="origin" source="_">
                                  <fmt-xref style="reference-tag" target="ISO712" type="inline">ISO 712、  セクション 1</fmt-xref>
                                  </semx>
                                  、
                                  <semx element="modification" source="_">with adjustments</semx>
                               </semx>
                            </fmt-source>
                         </td>
                      </tr>
                   </tfoot>
                   <source status="generalisation" id="_">
                      <origin bibitemid="ISO712" type="inline" citeas="">
                         <localityStack>
                            <locality type="section">
                               <referenceFrom>1</referenceFrom>
                            </locality>
                         </localityStack>
                      </origin>
                      <modification id="_">
                         <p id="_">with adjustments</p>
                      </modification>
                   </source>
                </table>
                <table id="tableD-2" unnumbered="true">
                   <thead> </thead>
                   <tbody>
                      <tr>
                         <td>A</td>
                      </tr>
                   </tbody>
                </table>
             </clause>
             <references id="_" obligation="informative" normative="true" displayorder="3">
                <title id="_">Normative References</title>
                <fmt-title depth="1" id="_">
                   <span class="fmt-caption-label">
                      <semx element="autonum" source="_">2</semx>
                   </span>
                   <span class="fmt-caption-delim">
                      <tab/>
                   </span>
                   <semx element="title" source="_">Normative References</semx>
                </fmt-title>
                <fmt-xref-label>
                   <span class="fmt-element-name">箇条</span>
                    
                   <semx element="autonum" source="_">2</semx>
                </fmt-xref-label>
                <bibitem id="ISO712" type="standard">
                   <biblio-tag>
                  <strong>ISO 712</strong>,
                  </biblio-tag>
                   <formattedref>
                      <span class="stddocTitle">「Cereals and cereal products」</span>
                   </formattedref>
                   <title format="text/plain">Cereals or cereal products</title>
                   <title type="main" format="text/plain">Cereals and cereal products</title>
                   <docidentifier type="ISO">ISO 712</docidentifier>
                   <docidentifier scope="biblio-tag">ISO 712</docidentifier>
                   <contributor>
                      <role type="publisher"/>
                      <organization>
                         <name>International Organization for Standardization</name>
                      </organization>
                   </contributor>
                </bibitem>
             </references>
          </sections>
          <bibliography>
         </bibliography>
       </iso-standard>
    PRESXML

    pres_output = Metanorma::Plateau::Presentation::XMLConvert
      .new(presxml_options)
      .convert("test", input, true)
    expect((strip_guid(pres_output
      .gsub(/&lt;/, "&#x3c;")
      .gsub(%r{<localized-strings>.*</localized-strings>}m, ""))))
      .to be_xml_equivalent_to (presxml)
  end
end
