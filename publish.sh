#!/bin/sh
#
#  Publish one or more OASIS DocBook XML work product instances using the
#  OASIS 2025 layout stylesheets in the docbook-resources repository.
#
#  Syntax:
#
#    publish.sh [options] document.xml [document.xml ...]
#
#  Options:
#
#    -r dir    location of the docbook-resources directory
#              (default: $OASIS_DOCBOOK_RESOURCES, else the directory
#               "docbook-resources" that is a sibling of the directory
#               containing this script)
#    -p size   page size(s) for XSL-FO: a4, us, both, or none (default: a4)
#    -w        also check the optional OASIS document writing rules
#    -k        keep going after a writing-rule report (reports are shown
#              but do not stop publishing)
#    -x n=v    pass the stylesheet parameter n with value v to every
#              XSLT invocation (repeatable; no spaces), for example
#              -x fop1.extensions=1 when the XSL-FO engine is Apache FOP
#    -h        show this help
#
#  For each input document.xml the following are produced alongside it:
#
#    document.html          OASIS 2025 layout HTML (CSS embedded)
#    document.fo            XSL-FO for A4 paper           (-p a4 or both)
#    document-us.fo         XSL-FO for US-letter paper    (-p us or both)
#    document.pdf           PDF from document.fo          (when configured)
#    document-us.pdf        PDF from document-us.fo       (when configured)
#
#  PDF production is not part of the resources (no XSL-FO engine is
#  distributed).  Set OASIS_FO2PDF to a command template in which the
#  strings {fo} and {pdf} are replaced by the input and output file names,
#  for example:
#
#    export OASIS_FO2PDF='fop -q -fo {fo} -pdf {pdf}'
#    export OASIS_FO2PDF='AHFCmd -d {fo} -o {pdf}'
#
#  Only Java is required otherwise: DTD validation (xjparse) and the
#  XSLT processor (Saxon HE) are taken from the resources directory, as
#  is the catalog resolving the DocBook and MathML public identifiers.

usage() { awk 'NR>2 && !/^#/ {exit} NR>2' "$0" | sed 's/^# \{0,2\}//'; }

DP0=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
resources="${OASIS_DOCBOOK_RESOURCES:-$DP0/../docbook-resources}"
pages=a4
rules=no
keepgoing=no
params=

while getopts "r:p:wkx:h" opt; do
  case $opt in
    r) resources="$OPTARG" ;;
    p) pages="$OPTARG" ;;
    w) rules=yes ;;
    k) keepgoing=yes ;;
    x) params="$params $OPTARG" ;;
    h) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
done
shift $((OPTIND - 1))

if [ $# -eq 0 ]; then
  echo "Missing input DocBook XML file name(s); use -h for help" >&2
  exit 2
fi

case "$pages" in
  a4|us|both|none) ;;
  *) echo "Unrecognized page size \"$pages\"; use a4, us, both or none" >&2
     exit 2 ;;
esac

if [ ! -f "$resources/catalog.xml" ] || [ ! -d "$resources/stylesheets" ]; then
  echo "Cannot find the docbook-resources directory at: $resources" >&2
  echo "Clone https://github.com/oasis-editorial-resources/docbook-resources" >&2
  echo "as a sibling of this directory, or use -r or OASIS_DOCBOOK_RESOURCES." >&2
  exit 1
fi
resources=$(CDPATH= cd -- "$resources" && pwd)

if ! command -v java >/dev/null 2>&1; then
  echo "Java is required to run the validation and XSLT processes" >&2
  exit 1
fi

catalog="$resources/catalog.xml"
ss="$resources/stylesheets"
cp="$resources/validate/saxon9he.jar:$resources/validate/lib/resolver.jar"

xmldtd() {
  java -jar "$resources/validate/xjparse.jar" -v -c "$catalog" "$1"
}

xslt() { # input stylesheet output [name=value ...]
  in="$1"; xsl="$2"; out="$3"; shift 3
  java -cp "$cp" net.sf.saxon.Transform -catalog:"$catalog" \
       -s:"$in" -xsl:"$xsl" -o:"$out" "$@" $params
}

fo2pdf() { # fo pdf
  [ -z "$OASIS_FO2PDF" ] && return 0
  echo "  Making $(basename "$2")..."
  cmd=$(printf '%s' "$OASIS_FO2PDF" | sed "s|{fo}|\"$1\"|g; s|{pdf}|\"$2\"|g")
  eval "$cmd"
}

status=0
for doc in "$@"; do
  if [ ! -f "$doc" ]; then
    echo "No such file: $doc" >&2; status=1; continue
  fi
  dir=$(CDPATH= cd -- "$(dirname -- "$doc")" && pwd)
  base=$(basename "$doc" .xml)
  in="$dir/$base.xml"
  echo "Publishing $doc"

  echo "  Validating against the DocBook DTD..."
  if ! xmldtd "$in" >"$dir/$base.validation.txt" 2>&1; then
    grep -v '^Picked up ' "$dir/$base.validation.txt" >&2
    rm -f "$dir/$base.validation.txt"
    echo "  DTD validation failed; not publishing $doc" >&2
    status=1; continue
  fi
  rm -f "$dir/$base.validation.txt"

  if [ "$rules" = yes ]; then
    echo "  Checking the OASIS document writing rules..."
    if ! xslt "$in" "$resources/oasis-spec-note.xsl" /dev/null \
              2>"$dir/$base.rules.txt"; then
      grep -v '^Picked up ' "$dir/$base.rules.txt" >&2
      rm -f "$dir/$base.rules.txt"
      if [ "$keepgoing" = no ]; then
        echo "  Writing rule report(s); not publishing $doc (use -k)" >&2
        status=1; continue
      fi
    fi
    rm -f "$dir/$base.rules.txt"
  fi

  echo "  Making $base.html..."
  xslt "$in" "$ss/oasis-2025-spec-note-html.xsl" "$dir/$base.html" \
       || { status=1; continue; }

  if [ "$pages" = a4 ] || [ "$pages" = both ]; then
    echo "  Making $base.fo..."
    xslt "$in" "$ss/oasis-2025-spec-note-fo-a4.xsl" "$dir/$base.fo" \
         || { status=1; continue; }
    fo2pdf "$dir/$base.fo" "$dir/$base.pdf" || status=1
  fi
  if [ "$pages" = us ] || [ "$pages" = both ]; then
    echo "  Making $base-us.fo..."
    xslt "$in" "$ss/oasis-2025-spec-note-fo-us.xsl" "$dir/$base-us.fo" \
         || { status=1; continue; }
    fo2pdf "$dir/$base-us.fo" "$dir/$base-us.pdf" || status=1
  fi
done

exit $status
