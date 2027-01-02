#!/usr/bin/env bash
# Print one version's section of CHANGELOG.md, to use as its release notes:
#
#   release-notes.sh v0.13.20270101
#
# GitHub shows every line break in release notes, so this joins wrapped lines.
# It fails if the changelog has no section for that version.
set -euo pipefail

awk -v heading="## ${1:?usage: release-notes.sh <version>}" '
  function flush() {
    if (line == "") return
    if (blank && printed) print ""
    print line
    line = ""; blank = 0; printed = 1
  }
  /^## / { flush(); on = ($0 == heading); next }
  !on { next }
  /^[ \t]*```/ { flush(); line = $0; flush(); fence = !fence; next }
  fence { print; next }
  /^[ \t]*$/ { flush(); blank = 1; next }
  # These start a line of their own. Anything else continues the last one.
  /^#/ { flush(); line = $0; flush(); next }
  /^[ \t]*([-*+]|[0-9]+\.)[ \t]/ || /^[ \t]*[|>]/ { flush(); line = $0; next }
  line == "" { line = $0; next }
  { sub(/^[ \t]+/, ""); line = line " " $0 }
  END {
    flush()
    if (!printed) {
      print "CHANGELOG.md has no section \"" heading "\"" > "/dev/stderr"
      exit 1
    }
  }
' CHANGELOG.md
