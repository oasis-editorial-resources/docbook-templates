# DocBook templates for OASIS editors.

This repository manages templates for producing OASIS work products from DocBook XML source files. 

The associated stylesheets produce HTML deliverables and, with access to appropriate formatting tools, can be used to produce PDF deliverables. See the [OASIS DocBook Resources](https://github.com/oasis-editorial-resources/docbook-resources) git repository for the stylesheets used to produce the template results. When that git repository is a sibling of this git repository, then the template results here can be recreated locally.

In late 2026 that stylesheet library was refactored to remove the browser-based XML rendering paths based on the web browsers phasing out support for XSLT. Should the browsers change, this can be reintroduced into that library.

There are multiple layouts but new projects should use the latest layout, which at this time is the 2025 layout. This layout is the same for both specifications and notes. Legacy layout stylesheets exist in the directory but should not be used. Please use only the stylesheets documented in the stylesheet repository.

## Starter templates

Two starter templates are found at [template/spec-docbook-template.xml](template/spec-docbook-template.xml) and [template/note-docbook-template.xml](template/note-docbook-template.xml). These are rendered at [template/spec-docbook-template.html](template/spec-docbook-template.html) and [template/note-docbook-template.html](template/note-docbook-template.html).

Documentation about the use of DocBook is found at [oasis-specification.html](oasis-specification.html). It does not include the details in this README regarding the names and locations of files.

## Maintainers

This repository is maintained by Kees Duvekot (kduvekot), SiPiCo, [kees@sipico.com](mailto:kees@sipico.com) and G. Ken Holman (gkholman), Crane Softwrights Ltd., [gkholman@CraneSoftwrights.com](gkholman@CraneSoftwrights.com).

## Contributions

Contributions to this repository are subject to the terms of the [IPR Mode](https://www.oasis-open.org/policies-guidelines/ipr#def-ipr-mode) ([Non-Assertion Mode](https://www.oasis-open.org/policies-guidelines/ipr#Non-Assertion-Mode) ). Feedback from those who are not members of OASIS is also governed by the terms of the [OASIS Feedback License](https://www.oasis-open.org/policies-guidelines/ipr#appendixa).

## Licensing

Please see the [LICENSE](https://github.com/oasis-editorial-resources/docbook-templates/blob/master/LICENSE.md) file for description of the license terms and OASIS policies applicable to the work in this GitHub project. 

## Online SaaS publishing service

[Réalta Online Publishing Solutions Inc.](https://RealtaOnline.com) </a> of Ireland offers to OASIS Technical Committees no-charge access to their OASIS document publishing service for TC publications.

This service includes production of both the OASIS layouts in HTML and A4 PDF and, if needed, the ISO Directives Part 2 layout in A4 PDF.

Contact [support@realtaonline.com](mailto:support@realtaonline.com) to describe your committee requirement and obtain credentials and API details.

## Contact

Please send questions or comments about OASIS Editorial Resources to the [Technical Community Steward](mailto:tc-admin@oasis-open.org).  For questions about content in this repository, please create an [issue](issues/).
