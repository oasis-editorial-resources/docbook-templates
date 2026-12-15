# DocBook templates for OASIS editors

This repository holds starter templates for writing OASIS work products in DocBook XML, and a script for publishing them locally. The stylesheets, DTDs and tools the script uses are in the [OASIS DocBook Resources](https://github.com/oasis-editorial-resources/docbook-resources) repository. When that repository is cloned as a sibling of this one, the template results here can be recreated locally.

```
your-working-directory/
  docbook-resources/     https://github.com/oasis-editorial-resources/docbook-resources
  docbook-templates/     this repository
```

Most committees need only this repository and its sibling. Your own work product can live anywhere: point the publishing script at the resources with `-r` or `OASIS_DOCBOOK_RESOURCES` (see [Publishing locally](#publishing-locally)).

All templates use the OASIS 2025 layout, which is the same for every type of work product. The type of work product is set entirely by the content of the XML document, not by the choice of stylesheet.

## Starter templates

OASIS publishes [work product templates](https://docs.oasis-open.org/templates/) for three kinds of document. There is one DocBook template for each:

| OASIS work product template | Stages | DocBook template | Rendered |
|---|---|---|---|
| OASIS Standard / Committee Specification / Committee Specification Draft | `csd##`, `cs##`, `os` (Standards Track) | [template/spec-docbook-template.xml](template/spec-docbook-template.xml) | [HTML](template/spec-docbook-template.html) |
| Committee Note / Committee Note Draft | `cnd##`, `cn##` (Non-Standards Track) | [template/note-docbook-template.xml](template/note-docbook-template.xml) | [HTML](template/note-docbook-template.html) |
| Technical Report | none | [template/tr-docbook-template.xml](template/tr-docbook-template.xml) | [HTML](template/tr-docbook-template.html) |
| Specification for co-publication with ISO/IEC (e.g. PAS submission) | as for a specification | [template/spec-iso-docbook-template.xml](template/spec-iso-docbook-template.xml) | [HTML](template/spec-iso-docbook-template.html) |

A specification that will also be published by ISO/IEC has its own template and a guide, [ISO-COPUBLICATION.md](ISO-COPUBLICATION.md), describing the ISO/IEC metadata and the structural rules that let one source produce both publications.

Start a new document by copying the template for its type, together with any images it uses, and replacing everything in `{curly braces}`. Comments starting with `TEMPLATE:` are guidance and should be deleted. The entities in the internal DTD subset at the top of each template hold the properties that are repeated in the document: committee short name, work product abbreviation, version, stage, title, and date.

### What distinguishes the types

The differences between the templates follow the corresponding OASIS master templates:

| | Specification | Note | Technical Report |
|---|---|---|---|
| `<article status=…>` (heading under the title) | stage, e.g. `Committee Specification Draft 01` | stage, e.g. `Committee Note Draft 01` | `Technical Report` |
| `releaseinfo role="track"` (footer) | Standards Track Work Product | Non-Standards Track Work Product | Technical Report |
| This / Previous / Latest stage locations | yes | yes | no |
| Chairs, secretaries, editors | `othercredit`, `othercredit role="secretary"`, `editor` | same | none: `author` |
| Keywords | — | — | `releaseinfo role="subject-keywords"` |
| Key Words section (BCP 14) | yes | no | no |
| Conformance section (last numbered section) | yes | no | no |
| Safety, Security, and Data Protection Considerations | yes | yes | no |
| Status summarized on the title page, full Notices appendix | yes | yes | no (notice on the title page) |
| References | normative and informative | informative only | numbered (IEEE style), unnumbered References section |
| Notices | includes the three paragraphs for Standards Final Deliverables | without those paragraphs | Technical Report notice (work of the authors, not adopted under the standards rules) |
| Acknowledgments | appendix | appendix | `<ackno>` paragraph |

The 2025 layout has no separate status section. As in the 2025 master templates, the title page carries "License, document status, and notices" (copyright, status, IPR mode, and a pointer), and the full notices are in the Notices appendix. This is the arrangement used by the UBL TC (see below).

### DocBook constructs illustrated

The specification template has a section, "DocBook Constructs for Committee Editors", showing what editors most often need:

* figures with graphics: an SVG diagram for HTML with a 300 dpi PNG for PDF, selected using `<imageobject role="html">` and `<imageobject role="pdf">`; a sized photograph; a caption; a text alternative for every image
* CALS tables with column widths, cells spanning rows and columns, alignment, and `role="font-size-90%"`
* formal examples with program listings, CDATA sections, and callouts; `<screen>` with `<userinput>` and `<replaceable>`
* MathML block and inline equations
* itemized, ordered (nested), and variable lists
* notes, warnings, and block quotations
* inline markup, footnotes, cross-references, and the `<ulink>` writing rule
* conditional content and the line-break and page-break processing instructions
* section depth and the table of contents

The note and Technical Report templates include a figure, a table, and a listing (and the Technical Report an equation), as their master templates require.

Images are in [template/images/](template/images/). Paths in `fileref=` are relative to the XML document, and the HTML is written alongside the XML, so keep the same relative layout when publishing.

## Techniques used by the UBL TC

The [OASIS UBL TC repository](https://github.com/oasis-tcs/ubl/tree/ubl-2.6) is a large, working example of an OASIS specification maintained in DocBook with these resources: see its hub document [UBL.xml](https://github.com/oasis-tcs/ubl/blob/ubl-2.6/UBL.xml), its [README](https://github.com/oasis-tcs/ubl/blob/ubl-2.6/README.md#configuring-the-hub-document), and its [build workflow](https://github.com/oasis-tcs/ubl/blob/ubl-2.6/.github/workflows/build.yml). (Links are to the `ubl-2.6` development branch.) The templates adopt several of its techniques, and the others are worth knowing about for larger work products:

* **Stage properties in entities, first declaration wins.** Version, stage, previous stage, dates and locations are general entities in the internal DTD subset, so a change of stage edits only the top of the file. Because only the first declaration of an entity is used, the declarations for the other stages are kept below the active one (the templates do this for `stagetext`).
* **Build-time substitution.** UBL's Ant build replaces tokens such as `@@UBLSTAGE@@` and `@@UBLRELEASEDATE@@` in the entity declarations, so the same source produces each stage without hand edits.
* **Generated content in external parsed entities.** The namespace list, schema summaries, and process summaries are generated from other files into `*-ent.xml` external entities and pulled in by reference; they are rebuilt, never edited by hand.
* **Title-derived identifiers.** `<article conformance="ids quotes eBuzzwords">` engages writing rules that require each section, appendix, table, and figure `id=` to be derived from its title (`S-`, `A-`, `T-`, `F-`), typographic quotation marks, and protected e-words. The templates engage these too; `-w` reports an identifier that no longer matches a changed title.
* **Spell-check exclusions.** `lang="none"` marks URIs, abbreviations, and code values (UBL has over a hundred), so that spell checking against a project word list (UBL keeps `spellcheck-UBL.txt`) reports only prose.
* **Separate renditions of every figure.** Each figure has `<imageobject role="html">` and `<imageobject role="fo">` (DocBook's name for the role, still accepted; the templates use `role="pdf"`) pointing at `art/web/` (screen resolution) and `art/print/` (high resolution) PNGs, which the build renders, with an SVG in `art/svg/`, from the editable draw.io drawings in `images/` ([utilities/artwork](https://github.com/oasis-tcs/ubl/tree/ubl-2.6/utilities/artwork)). Keep the editable source of every figure in the repository.
* **One source for OASIS and ISO/IEC** (see [ISO-COPUBLICATION.md](ISO-COPUBLICATION.md) and the co-publication template). UBL is also published as ISO/IEC 19845. Content for only one publication has `condition="oasis"` or `condition="sts"` (the OASIS stylesheets render only the former), and ISO metadata is carried in `articleinfo` as `othername role="intro|main|full"` and `releaseinfo role="std-…"`, with section roles such as `intro`, `terms`, `symbols`, `norm-refs`, and `non-norm-refs`, and `<term role="partOfSpeech">` in term entries. The OASIS stylesheets ignore these. UBL publishes three documents from the one source: HTML and PDF in the OASIS layout, and a PDF in the ISO/IEC Directives Part 2 layout, which the Réalta service produces by distilling NISO STS from the DocBook and publishing that.
* **Automated publishing.** On every push, the GitHub Actions workflow builds and checks the artefacts and has the Réalta service render the documentation, so reviewers always have current HTML and PDF. The Réalta credentials are repository secrets.

## Publishing locally

```
sh publish.sh [-r resources-dir] [-p a4|us|both|none] [-w] [-k] [-x name=value] document.xml ...
```

For each document this validates against the DocBook DTD, optionally checks the OASIS writing rules (`-w`), then writes `document.html` and the XSL-FO (`document.fo` for A4, `document-us.fo` for US letter) alongside the input. Only Java is needed: the DTD validator (xjparse), the XSLT processor (Saxon HE), and the catalog that resolves the DocBook and MathML public identifiers are all taken from the resources directory.

| Option | Meaning |
|---|---|
| `-r dir` | location of docbook-resources (default: `$OASIS_DOCBOOK_RESOURCES`, otherwise `../docbook-resources` relative to the script) |
| `-p size` | XSL-FO page size(s): `a4` (default), `us`, `both`, or `none` |
| `-w` | also check the optional writing rules (see the resources README) |
| `-k` | keep publishing after a writing-rule report |
| `-x name=value` | pass a stylesheet parameter to every transformation (repeatable) |

No XSL-FO engine is distributed. To produce PDF, set `OASIS_FO2PDF` to a command in which `{fo}` and `{pdf}` stand for the file names, for example:

```
export OASIS_FO2PDF='AHFCmd -d {fo} -o {pdf}'                      # Antenna House
export OASIS_FO2PDF='fop -q -r -fo {fo} -pdf {pdf}'                # Apache FOP
sh publish.sh -p both -x fop1.extensions=1 template/spec-docbook-template.xml
```

Apache FOP needs `-x fop1.extensions=1` and its relaxed mode (`-r`) because the stylesheets also emit Antenna House extensions. FOP does not render MathML.

The HTML has the CSS and the OASIS logo embedded, so a single file can be submitted or moved.

### Publishing with the Réalta service

[realta-publish.sh](realta-publish.sh) sends a document to the Réalta server and retrieves the results. It is the shell equivalent of the UBL TC's [RealtaServerAnt.xml](https://github.com/oasis-tcs/ubl/blob/ubl-2.6/RealtaServerAnt.xml). The credentials are taken from environment variables, never from the command line:

```
export REALTA_USERNAME=…
export REALTA_PASSWORD=…
sh realta-publish.sh template/spec-docbook-template.xml
sh realta-publish.sh -e OASIS-2025-specnote2pdfhtml-ISO-pdfdocx template/spec-iso-docbook-template.xml
```

The script packages the document with every file it refers to: `fileref=` attributes, and SYSTEM entity declarations together with the files those entities refer to. It also includes `realta-user-parameters.xml` when one is beside the document. It then submits the package, waits for the job, unpacks the results and the job log beside the document, and deletes the job from the server. A prepared ZIP can be sent instead of an XML document.

| Option or variable | Meaning |
|---|---|
| `-e name` / `REALTA_ENTRYPOINT` | server entry point: `OASIS-2025-specnote2pdfhtml` (default) for the OASIS layouts, or `OASIS-2025-specnote2pdfhtml-ISO-pdfdocx` for a document co-published with ISO/IEC |
| `-o dir` | directory for the results |
| `-p file` | Réalta user parameters file to include |
| `-n text` | note identifying the job on the server |
| `-z` | build the package only, without contacting the server |
| `-k` | keep the results zipped |
| `REALTA_URL` | API base URL (default `https://api.realtaonline.com/v2`) |
| `REALTA_TIMEOUT`, `REALTA_INTERVAL` | seconds to wait for the job (1200) and between checks (10) |

The script exits with a non-zero status when the job fails. It retrieves whatever results the server produced in any case, so that they can be inspected. It needs `curl`, `zip`, and `unzip`, all present on GitHub-hosted runners. In a GitHub Actions workflow, keep the credentials as repository secrets:

```yaml
    - name: Publish with Réalta
      env:
        REALTA_USERNAME: ${{ secrets.REALTA_USERNAME }}
        REALTA_PASSWORD: ${{ secrets.REALTA_PASSWORD }}
      run: sh realta-publish.sh -o results my-spec-v1.0-csd01.xml
```

### Online publishing service subscription

[Réalta Online Publishing Solutions Inc.](https://RealtaOnline.com) of Ireland offers OASIS Technical Committees no-charge access to its OASIS document publishing service for TC publications. The service produces the OASIS layouts in HTML and A4 PDF and, if needed, the ISO/IEC Directives Part 2 layout in A4 PDF by way of NISO STS distilled from the DocBook (see the UBL techniques above). Contact [support@realtaonline.com](mailto:support@realtaonline.com) to describe your committee's requirement and obtain credentials and API details.

The output files in the [template/](template/) directory are produced by this online service.

## Authoring notes

* Use DocBook V4.5 `<article>`. The [DocBook 4.5 specification](https://docs.oasis-open.org/docbook/specs/docbook-4.5-spec.html) and [DocBook: The Definitive Guide](https://tdg.docbook.org/tdg/4.5/docbook.html) document the vocabulary.
* Keep the public identifier in the document type declaration; the catalog resolves it locally, so the system identifier is used only by tools without the catalog. Most XML editors (oXygen, for example) resolve DocBook 4.5 without further configuration.
* The OASIS-specific uses of DocBook markup recognized by the stylesheets (`releaseinfo` and `legalnotice` roles, `phrase role="keyword"`, `condition=`, `<?pb?>`, `<?lb?>`, and the font-size roles) and the writing rules are documented in the resources README.
* Remove any `xml-stylesheet` processing instruction before publishing XML; browsers are retiring XSLT support, and the resources no longer support rendering in the browser.
* Check the output against the OASIS [Work Product Quality Checklist](https://docs.oasis-open.org/TChandbook/Reference/WPQualityChecklist.html), and check status and notices wording with TC Administration, as these change from time to time.

## Maintainers

This repository is maintained by Kees Duvekot (kduvekot), SiPiCo, [kees@sipico.com](mailto:kees@sipico.com) and G. Ken Holman (gkholman), Crane Softwrights Ltd., [gkholman@CraneSoftwrights.com](mailto:gkholman@CraneSoftwrights.com).

## Contributions

Contributions to this repository are subject to the terms of the [IPR Mode](https://www.oasis-open.org/policies-guidelines/ipr#def-ipr-mode) ([Non-Assertion Mode](https://www.oasis-open.org/policies-guidelines/ipr#Non-Assertion-Mode)). Feedback from those who are not members of OASIS is also governed by the terms of the [OASIS Feedback License](https://www.oasis-open.org/policies-guidelines/ipr#appendixa).

## Licensing

Please see the [LICENSE](https://github.com/oasis-editorial-resources/docbook-templates/blob/master/LICENSE.md) file for a description of the license terms and OASIS policies applicable to the work in this GitHub project.

## Contact

Please send questions or comments about OASIS Editorial Resources to the [Technical Community Steward](mailto:tc-admin@oasis-open.org). For questions about content in this repository, please create an [issue](../../issues).
