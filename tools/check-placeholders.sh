#!/bin/sh
# Fails if anything that must be filled in before launch is still in the site.
# Run this before deploying. Every hit is a real blocker, not a style nit.
set -eu
cd "$(dirname "$0")/.."

found=0

check() {
  label="$1"
  pattern="$2"
  if grep -rn --include='*.html' -e "$pattern" . ; then
    printf '^^ %s\n\n' "$label"
    found=1
  fi
}

check 'Placeholder price. Set the real Deep Pass price.' 'price-todo'
check 'Placeholder support address. Apple rejects a Support URL with no working contact.' 'support@example\.com'
check 'Unfilled bracket in the legal pages.' '\[\(DATE\|COMPANY NAME\|JURISDICTION\|HOSTING PROVIDER\)\]'

if [ ! -f web/index.html ]; then
  printf 'The "Play the web version" button points at /web/, which is not in this repo yet.\n\n'
  found=1
fi

if [ "$found" -eq 0 ]; then
  echo 'No placeholders left. Safe to deploy.'
else
  echo 'Fix the above before deploying.'
  exit 1
fi
