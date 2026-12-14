# Co-publishing an OASIS specification with ISO/IEC

An OASIS Standard submitted to ISO/IEC JTC 1 (for example under the PAS procedure) can be maintained as one DocBook source that produces three documents:

* HTML in the OASIS 2025 layout
* PDF in the OASIS 2025 layout
* PDF in the ISO/IEC Directives Part 2 layout

The OASIS stylesheets in the docbook-resources repository produce the first two. For the third, the Réalta service extracts a NISO STS document from the DocBook and publishes that.

Start from [template/spec-iso-docbook-template.xml](template/spec-iso-docbook-template.xml), which is arranged as described here. The OASIS UBL TC's hub document [UBL.xml](https://github.com/oasis-tcs/ubl/blob/ubl-2.6/UBL.xml) is a complete, published example (ISO/IEC 19845).

## Content for one publication or both

| Markup | OASIS publication | ISO/IEC publication |
|---|---|---|
| no `condition=` | yes | yes |
| `condition="oasis"` | yes | no |
| `condition="sts"` | no | yes |
| `condition="oasis sts"` | yes | yes |

The OASIS stylesheets render content whose `condition=` contains the string `oasis`. The STS conversion keeps content whose `condition=` has the token `sts`. An element's content can differ between the publications by using alternative phrases, for example in a title:

```xml
<title><phrase condition="oasis">Non-normative References</phrase><phrase
    condition="sts">Bibliography</phrase></title>
```

With `<article conformance="ids">`, the writing rule for identifiers uses the `oasis` phrase of such a title.

## Document structure

The ISO/IEC clauses are assembled from these parts of the DocBook document:

| ISO/IEC publication | DocBook source |
|---|---|
| Foreword | `articleinfo/legalnotice role="foreword" condition="sts"` |
| Introduction (clause 0) | `section role="intro"`: its subsections without a role. A single such subsection is merged into the Introduction; several are numbered within clause 0 |
| 1 Scope | `articleinfo/legalnotice role="scope" condition="sts"` |
| 2 Normative references | `section role="norm-refs"` (in `appendix id="A-REFERENCES"`) |
| 3 Terms and definitions | `section role="intro"/section role="terms"` |
| 4 Symbols and abbreviated terms | `section role="intro"/section role="terms"/section role="symbols"` |
| 5, 6, ... | the top-level sections **without** a `role=` attribute, in order |
| Annex A, B, ... | the appendices, except `A-REFERENCES`, lettered in document order |
| Bibliography | `section role="non-norm-refs"` (in `A-REFERENCES`), or a top-level `bibliography` |

Consequences for the author:

* **Top-level sections take no role.** Only the introduction has `role="intro"`. A top-level section with any other role, even `role="normative"`, is left out of the ISO/IEC publication.
* **The OASIS scope is a separate section.** The OASIS publication has its scope as `condition="oasis"` content (the template has a Scope subsection in the introduction); the ISO/IEC scope is the `legalnotice` above.
* **The references stay in `A-REFERENCES`.** The appendix with exactly that identifier is not an ISO/IEC annex. Its sections with `role="norm-refs"` and `role="non-norm-refs"` are moved to clause 2 and to the Bibliography.
* **OASIS-only appendices go last.** The annex letters count every appendix other than `A-REFERENCES`, including those with `condition="oasis"`. An OASIS-only appendix (Acknowledgments, Revision History, Notices) placed before a shared one shifts that annex's letter to B.
* **The appendix `role=` becomes the annex type:** `normative` gives "(normative)", and `non-normative` gives "(informative)".

## ISO/IEC metadata

ISO/IEC metadata is placed in `articleinfo`, where the OASIS stylesheets ignore it (an unrecognized `releaseinfo` becomes only a comment in the HTML). It becomes the `<iso-meta>` of the STS document.

| DocBook (`articleinfo/…`) | NISO STS |
|---|---|
| `othername role="intro"`, `"main"`, `"compl"`, `"full"`, with `lang=` for each language | `title-wrap xml:lang=…`/`intro`, `main`, `compl`, `full` |
| `releaseinfo role="doc-sdo"` | `doc-ident/sdo` |
| `releaseinfo role="doc-proj-id"` | `doc-ident/proj-id` |
| `releaseinfo role="doc-language"` | `doc-ident/language` |
| `releaseinfo role="doc-release-version"` | `doc-ident/release-version` |
| `releaseinfo role="doc-urn"` | `doc-ident/urn` |
| `releaseinfo role="std-originator"` | `std-ident/originator` |
| `releaseinfo role="std-doc-type"` | `std-ident/doc-type` |
| `releaseinfo role="std-doc-number"` | `std-ident/doc-number` |
| `releaseinfo role="std-part-number"` | `std-ident/part-number` |
| `releaseinfo role="std-edition"` | `std-ident/edition` |
| `releaseinfo role="std-version"` | `std-ident/version` |
| `releaseinfo role="std-suppl-type"`, `"std-suppl-number"`, `"std-suppl-version"` | `std-ident/suppl-type`, `suppl-number`, `suppl-version` |
| `releaseinfo role="std-org"` | `std-org/std-org-name` |
| `releaseinfo role="content-language"` | `content-language` |
| `releaseinfo role="std-ref-dated"`, `"std-ref-undated"` | `std-ref type="dated"`, `type="undated"` |
| `releaseinfo role="doc-ref"` | `doc-ref` |
| `releaseinfo role="pub-date"`, `"release-date"` (an `xs:date` in `conformance=` gives `iso-8601-date=`) | `pub-date`, `release-date` |
| `releaseinfo role="comm-ref"` | `comm-ref` |
| `releaseinfo role="secretariat"` | `secretariat` |
| `releaseinfo role="ics"` | `ics` |
| `releaseinfo role="page-count"` | `page-count count=…` |
| `copyright condition="sts"`/`year`, `holder`, `holder role="copyright-statement"`, `holder role="license"` | `permissions`/`copyright-year`, `copyright-holder`, `copyright-statement`, `license` |

The `doc-language` (or `content-language`) value is also the default `xml:lang` of the terminological entries.

Once any of the cover-page items is present, the OASIS writing rules (`publish.sh -w`) require `doc-sdo`, `doc-proj-id`, `doc-language`, and the other items needed for the ISO/IEC cover page.

## Terms and definitions

Each `varlistentry` in the terms section becomes a numbered term entry (`term-sec` with a TBX `termEntry`):

```xml
<varlistentry id="term-document">
  <term><emphasis role="bold">document</emphasis></term>
  <term role="partOfSpeech">noun</term>
  <listitem>
    <para>definition of the term</para>
    <note>
      <title>Note 1 to entry:</title>
      <para>Additional information.</para>
    </note>
  </listitem>
</varlistentry>
```

* The first `para` is the definition. Following the Directives, it starts in lower case and has no article and no full stop.
* `term role="partOfSpeech"` gives the part of speech.
* Further terms with `role="preferredTerm"`, `"admittedTerm"`, or `"deprecatedTerm"` (and `role="termType"`) give synonyms and their status.
* A `note` titled "Note 1 to entry:" is kept as a note to the entry. Alternatively, `para role="tbx-note"` becomes a TBX note.
* An `xref` to a term entry is rendered with the term.

The terms section usually has the ISO/IEC boilerplate about the ISO and IEC terminology databases as `condition="sts"` content, and `conformance="skip"` so that the writing rules accept that content alongside its subsections.

## Body content

| DocBook | ISO/IEC publication |
|---|---|
| `itemizedlist` | list with a dash (—) |
| `orderedlist` | list labelled `a)`, `1)`, etc., following `numeration=` |
| `note` | NOTE |
| `note role="example"` | EXAMPLE |
| `warning` | a note labelled WARNING (or with the warning's title) |
| `example` | "Example *n*." heading followed by the content |
| `figure` | numbered figure, using the `imageobject` with `role="pdf"`, otherwise the first one without `role="html"` (so DocBook's `role="fo"` also works) |
| `table`, `informaltable` (CALS) | numbered table; a column span needs `colnum=` on the `colspec` elements |
| `blockquote role="disp-quote"`, `role="boxed-text"` | displayed quotation, boxed text |
| `emphasis role="sc"` | small capitals |
| `phrase role="break"` | line break |
| `bibliomixed` in the reference sections | numbered reference; cross-references become `[n]`. Give the OASIS citation token as `<abbrev condition="oasis">` |
| `biblioentry` with `bibliomisc role="originator"`, `"doc-number"`, `"part-number"`, `"year"` | a structured standards reference (`std`) |

The OASIS key words of BCP 14 are not used in a co-published document. Write normative text with the ISO/IEC verbal forms ("shall", "should", "may", "can"), and state that they are interpreted as described in the ISO/IEC Directives, Part 2, as the template does.

## Publishing

Publish the OASIS outputs locally with `publish.sh` as for any template. The Réalta service ([support@realtaonline.com](mailto:support@realtaonline.com)) produces all three publications from the entry point `OASIS-2025-specnote2pdfhtml-ISO-pdfdocx`:

```
sh realta-publish.sh -e OASIS-2025-specnote2pdfhtml-ISO-pdfdocx my-spec.xml
```

The UBL TC runs it from its GitHub Actions build on every push.
