#!/bin/sh
#
#  Publish an OASIS DocBook XML document using the Réalta Online Publishing
#  Solutions server (API version 2), which returns the OASIS layouts in HTML
#  and PDF and, with the ISO entry point and a document with ISO/IEC
#  metadata, the ISO/IEC Directives Part 2 layout.
#
#  This is the shell equivalent of RealtaServerAnt.xml used by the OASIS UBL
#  TC (https://github.com/oasis-tcs/ubl/blob/ubl-2.6/RealtaServerAnt.xml).
#  The API is documented at https://api.realtaonline.com/v2/ (OpenAPI
#  specification at https://api.realtaonline.com/v2/documentation/specification).
#  For local publishing without the server, use publish.sh.
#
#  Syntax:
#
#    realta-publish.sh [options] document.xml
#    realta-publish.sh [options] package.zip
#
#  Options:
#
#    -e name   server entry point (default: $REALTA_ENTRYPOINT, else
#              OASIS-2025-specnote2pdfhtml for the OASIS layouts); use
#              OASIS-2025-specnote2pdfhtml-ISO-pdfdocx for a document
#              co-published with ISO/IEC
#    -o dir    directory for the results (default: the input's directory)
#    -p file   Réalta user parameters file to include in the package
#              (default: realta-user-parameters.xml beside the input, if any)
#    -n text   note identifying the job on the server (default: the input
#              file name); the submission time is appended
#    -z        make the package only; do not contact the server
#    -k        keep the results archive zipped instead of unpacking it
#    -h        show this help
#
#  Secrets and settings, taken from environment variables:
#
#    REALTA_USERNAME   server user name (required)
#    REALTA_PASSWORD   server password (required)
#    REALTA_URL        API base URL (default https://api.realtaonline.com/v2;
#                      Réalta's QA server is https://qatest-api.realtaonline.com/v2)
#    REALTA_TENANT     administration use only: tenant to use
#    REALTA_TIMEOUT    seconds to wait for the job (default 1200)
#    REALTA_INTERVAL   seconds between status checks (default 10)
#
#  In GitHub Actions, pass repository secrets through the environment:
#
#    env:
#      REALTA_USERNAME: ${{ secrets.REALTA_USERNAME }}
#      REALTA_PASSWORD: ${{ secrets.REALTA_PASSWORD }}
#
#  Given document.xml, the package sent is document.xml together with every
#  file it refers to in fileref= attributes and SYSTEM entity declarations
#  (and the files those entities refer to), at the same relative paths, and
#  the user parameters file. A .zip input is sent as it is.
#
#  Results are named after the uploaded file, as RealtaServerAnt.xml names
#  them: for document.xml the upload is document-pub.zip, the job log is
#  written to document-pub.zip.realta.txt, and the archive returned by the
#  server is unpacked into the output directory (or kept as
#  document-pub.zip.realta.zip with -k). When the archive holds a log of
#  the same name (non-fatal warnings), unpacking replaces the fetched log
#  with it. The job is then deleted from the server.
#
#  Exit status: 0 when the job finished (FINISHED or FINISHED_WARNING),
#  1 when the job failed or could not be completed, 2 for usage errors.
#  A job still queued or running at the timeout is left on the server.
#  The archive is retrieved whenever the server produced one, also after a
#  job error, so that the partial results can be inspected.
#
#  Requires: curl, zip, unzip. The password and the access token are never
#  placed on a command line or written to the log.

usage() { awk 'NR>2 && !/^#/ {exit} NR>2' "$0" | sed 's/^# \{0,2\}//'; }

entrypoint="${REALTA_ENTRYPOINT:-OASIS-2025-specnote2pdfhtml}"
outdir=
params=
note=
packageonly=no
keepzip=no

while getopts "e:o:p:n:zkh" opt; do
  case $opt in
    e) entrypoint="$OPTARG" ;;
    o) outdir="$OPTARG" ;;
    p) params="$OPTARG" ;;
    n) note="$OPTARG" ;;
    z) packageonly=yes ;;
    k) keepzip=yes ;;
    h) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
done
shift $((OPTIND - 1))

if [ $# -ne 1 ]; then
  echo "Expected exactly one input file; use -h for help" >&2
  exit 2
fi
input="$1"
if [ ! -f "$input" ]; then
  echo "No such file: $input" >&2
  exit 2
fi

for tool in curl zip unzip; do
  if ! command -v $tool >/dev/null 2>&1; then
    echo "The \"$tool\" command is required" >&2
    exit 1
  fi
done

indir=$(CDPATH= cd -- "$(dirname -- "$input")" && pwd)
inname=$(basename -- "$input")
base=${inname%.*}
[ -n "$outdir" ] || outdir="$indir"
mkdir -p "$outdir" || exit 1
outdir=$(CDPATH= cd -- "$outdir" && pwd)
[ -n "$note" ] || note="$inname"

if [ "$packageonly" = no ] &&
   { [ -z "$REALTA_USERNAME" ] || [ -z "$REALTA_PASSWORD" ]; }; then
  echo "REALTA_USERNAME and REALTA_PASSWORD must be set in the environment" >&2
  exit 1
fi

work=$(mktemp -d "${TMPDIR:-/tmp}/realta.XXXXXX") || exit 1
chmod 700 "$work"
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM

#--------------------------------------------------------------------------
# Package

# list the relative references in fileref= and in SYSTEM entity
# declarations of the named file (relative to the input directory),
# ignoring comments and allowing declarations to span lines
refs() {
  awk '{ buf = buf $0 " " }
       END {
         out = ""
         while ((i = index(buf, "<!--")) > 0) {
           out = out substr(buf, 1, i - 1)
           rest = substr(buf, i + 4)
           j = index(rest, "-->")
           if (j == 0) { buf = ""; break }
           buf = substr(rest, j + 3)
         }
         print out buf
       }' "$indir/$1" |
  grep -o -e 'fileref="[^"]*"' -e "fileref='[^']*'" \
          -e '<!ENTITY[^>]*SYSTEM[[:space:]]*"[^"]*"' \
          -e "<!ENTITY[^>]*SYSTEM[[:space:]]*'[^']*'" |
  sed -e 's/.*"\([^"]*\)"$/\1/' -e "s/.*'\\([^']*\\)'\$/\\1/"
}

# collapse "dir/../" and "./" in a relative path
normpath() {
  printf '%s\n' "$1" | awk -F/ '{
    n = 0
    for (i = 1; i <= NF; i++) {
      if ($i == "." || $i == "") continue
      if ($i == ".." && n > 0 && p[n] != "..") { n--; continue }
      p[++n] = $i
    }
    out = ""
    for (i = 1; i <= n; i++) out = out (i > 1 ? "/" : "") p[i]
    print out
  }'
}

# add a relative reference to the package list, refusing those that are
# absolute, are URIs, or point above the input directory
addref() {
  case "$1" in
    *://*|/*) echo "  Not packaged (not a relative reference): $1" >&2
              return 1 ;;
  esac
  r=$(normpath "$1")
  case "$r" in
    ../*|..) echo "Cannot package a file outside the document's directory: $1" >&2
             echo "$1" >> "$work/outside"
             return 1 ;;
  esac
  echo "$r" >> "$work/files"
}

case "$inname" in
  *.zip|*.ZIP)
    package="$work/$inname"
    cp "$input" "$package" || exit 1
    ;;
  *)
    package="$work/$base-pub.zip"
    : > "$work/files"
    echo "$inname" >> "$work/files"
    # one level of referenced files, then the references of those files
    # that are XML (external parsed entities); a reference within an
    # entity is resolved against the entity (as the STS conversion does)
    # and against the document (as the DocBook HTML stylesheets do), and
    # whichever of those files exist are included
    for ref in $(refs "$inname"); do
      addref "$ref" || continue
      case "$ref" in
        *.xml|*.ent)
          [ -f "$indir/$ref" ] || continue
          for sub in $(refs "$ref"); do
            found=no
            for cand in "$(dirname -- "$ref")/$sub" "$sub"; do
              cand=$(normpath "$cand")
              if [ -f "$indir/$cand" ]; then
                addref "$cand" && found=yes
              fi
            done
            [ "$found" = yes ] || addref "$(normpath "$(dirname -- "$ref")/$sub")"
          done ;;
      esac
    done
    missing=no
    [ -s "$work/outside" ] && missing=yes
    for f in $(sort -u "$work/files"); do
      if [ ! -f "$indir/$f" ]; then
        echo "Referenced file not found: $f" >&2
        missing=yes
      fi
    done
    [ "$missing" = no ] || exit 1
    if [ -z "$params" ] && [ -f "$indir/realta-user-parameters.xml" ]; then
      params="$indir/realta-user-parameters.xml"
    fi
    ( cd "$indir" && sort -u "$work/files" | zip -q -X "$package" -@ ) \
      || exit 1
    if [ -n "$params" ]; then
      [ -f "$params" ] || { echo "No such file: $params" >&2; exit 2; }
      ( cd "$(dirname -- "$params")" &&
        cp "$(basename -- "$params")" "$work/realta-user-parameters.xml" ) &&
      ( cd "$work" && zip -q -X "$package" realta-user-parameters.xml ) \
        || exit 1
    fi
    ;;
esac

echo "Package: $(basename -- "$package") ($(unzip -Z1 "$package" | wc -l | tr -d ' ') files)"
if [ "$packageonly" = yes ]; then
  cp "$package" "$outdir/" && echo "Package written to $outdir/$(basename -- "$package")"
  exit $?
fi

#--------------------------------------------------------------------------
# Server

api="${REALTA_URL:-https://api.realtaonline.com/v2}"
api="${api%/}"
admin=
[ -n "$REALTA_TENANT" ] && admin="?admin-tenant=$REALTA_TENANT"
timeout="${REALTA_TIMEOUT:-1200}"
interval="${REALTA_INTERVAL:-10}"

# JSON string escaping for the credentials
jsonstr() { printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g'; }

# the value of a top-level "name" in a JSON response (string or number)
jsonval() {
  sed -n -e "s/.*\"$1\"[^:]*:[^\"0-9]*\"\\([^\"]*\\)\".*/\\1/p" \
         -e "s/.*\"$1\"[^:]*:[^\"0-9]*\\([0-9][0-9]*\\).*/\\1/p" | head -n 1
}

# curl with the bearer token supplied from a private file
api_curl() { curl --silent --show-error --location -H @"$work/auth" "$@"; }

echo "Realta server access initiated: $api"

echo "Authenticating..."
printf '{"username":"%s","password":"%s"}' \
  "$(jsonstr "$REALTA_USERNAME")" "$(jsonstr "$REALTA_PASSWORD")" \
  > "$work/credentials.json"
curl --silent --show-error --location --request POST \
     --url "$api/authenticate" \
     --header "content-type: application/json" \
     --data @"$work/credentials.json" --output "$work/auth.json" \
     --write-out '%{http_code}' > "$work/auth.code"
rc=$?
rm -f "$work/credentials.json"
token=$(jsonval token < "$work/auth.json" 2>/dev/null)
if [ $rc -ne 0 ] || [ -z "$token" ]; then
  echo "Authentication failed (curl status $rc, HTTP status $(cat "$work/auth.code"))" >&2
  [ -s "$work/auth.json" ] && { cat "$work/auth.json" >&2; echo >&2; }
  exit 1
fi
printf 'authorization: Bearer %s\n' "$token" > "$work/auth"
unset token
echo "Authenticated"

submitted=$(date -u '+%Y-%m-%d %H:%M:%S+0000')
# the server limits the note to 500 characters
jobnote=$(printf '%s %s' "$note" "$submitted" | cut -c1-500)
echo "Submitting \"$(basename -- "$package")\" with \"$jobnote\" to \"$entrypoint\"..."
# job creation is rate limited (HTTP 429), so wait as told and try again
attempt=1
while :; do
  api_curl --request POST --url "$api/jobs$admin" \
       --header "accept: application/json" \
       --form "files=@$package;type=application/zip" \
       --form-string "note=$jobnote" \
       --form-string "entrypoint=$entrypoint" \
       --dump-header "$work/job.headers" \
       --output "$work/job.json" --write-out '%{http_code}' > "$work/job.code"
  rc=$?
  [ "$(cat "$work/job.code")" = 429 ] && [ $attempt -lt 4 ] || break
  wait=$(tr -d '\r' < "$work/job.headers" |
         sed -n 's/^[Xx]-[Rr]ate[Ll]imit-[Rr]etry-[Aa]fter-[Ss]econds:[[:space:]]*\([0-9][0-9]*\).*/\1/p' |
         tail -n 1)
  wait=${wait:-60}
  echo "Job submission rate limit reached; trying again in ${wait}s..."
  sleep "$wait"
  attempt=$((attempt + 1))
done
jobid=$(jsonval id < "$work/job.json" 2>/dev/null)
if [ $rc -ne 0 ] || [ -z "$jobid" ]; then
  echo "No job identifier was returned (curl status $rc, HTTP status $(cat "$work/job.code")):" >&2
  cat "$work/job.json" >&2; echo >&2
  exit 1
fi
echo "Job $jobid submitted"

deletejob() {
  echo "Deleting job $jobid from the server..."
  api_curl --request DELETE --url "$api/jobs/$jobid$admin" --output /dev/null \
    || echo "Problem deleting job $jobid" >&2
}

waited=0
status=
while :; do
  sleep "$interval"
  waited=$((waited + interval))
  if api_curl --request GET --url "$api/jobs/$jobid$admin" \
              --output "$work/status.json"; then
    status=$(jsonval status < "$work/status.json")
  else
    status=
  fi
  echo "Status after ${waited}s: ${status:-(no answer)}"
  case "$status" in
    REQUESTED|QUEUED|RUNNING|"") ;;
    *) break ;;
  esac
  if [ "$waited" -ge "$timeout" ]; then
    echo "Gave up waiting for job $jobid after ${timeout}s; the job is" \
         "left on the server" >&2
    cat "$work/status.json" >&2 2>/dev/null; echo >&2
    exit 1
  fi
done

upload=$(basename -- "$package")
log="$outdir/$upload.realta.txt"
api_curl --request GET --url "$api/jobs/$jobid/logs" --output "$log" \
  && echo "Job log written to $log" && cat "$log" && echo

result=1
case "$status" in
  FINISHED|FINISHED_WARNING|ERROR|ERROR_INVALID|ERROR_EXTERNAL)
    archive="$work/$upload.realta.zip"
    if api_curl --fail --request GET --url "$api/jobs/$jobid/archive$admin" \
                --output "$archive"; then
      if [ "$keepzip" = yes ]; then
        cp "$archive" "$outdir/" && echo "Results kept in $outdir/$upload.realta.zip"
      else
        unzip -q -o "$archive" -d "$outdir" && \
          echo "Results unpacked into $outdir:" && unzip -Z1 "$archive" | sed 's/^/  /'
      fi
    else
      echo "The results archive could not be retrieved" >&2
    fi
    case "$status" in FINISHED|FINISHED_WARNING) result=0 ;; esac
    ;;
  *)
    echo "Unexpected status \"$status\":" >&2
    cat "$work/status.json" >&2; echo >&2
    ;;
esac

deletejob
if [ $result -eq 0 ]; then
  echo "Realta server access ended without error ($status)"
else
  echo "Realta server access ended with error ($status)" >&2
fi
exit $result
