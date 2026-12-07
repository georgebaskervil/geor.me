#!/usr/bin/env bash
# Post-deploy prune of Vite assets in Backblaze B2 (S3 API).
#
# Run only AFTER a deploy is confirmed live. The Docker build uploads assets without
# deleting anything and records its key list at vite-builds/<build-id>.txt. This script:
#   1. records <build-id> as deployed (vite-deployed/<utc-timestamp>-<build-id>.txt)
#   2. keeps every key referenced by the newest $KEEP_DEPLOYS deployed builds
#      (so rolling back to a recent image still finds its assets)
#   3. deletes every other object under vite/
#   4. trims old vite-builds/ and vite-deployed/ records
#
# Usage: scripts/b2-prune-assets.sh <build-id>
# Env:   B2_ASSETS_KEY_ID, B2_ASSETS_SECRET, B2_ASSETS_BUCKET (required)
#        B2_ASSETS_ENDPOINT, B2_ASSETS_REGION, KEEP_DEPLOYS (default 3),
#        KEEP_RECORDS (default 30), MAX_DELETE_FRACTION (default 0.5), DRY_RUN=1
set -euo pipefail

build_id="${1:?usage: $0 <build-id>}"
bucket="${B2_ASSETS_BUCKET:?B2_ASSETS_BUCKET is required}"
endpoint="${B2_ASSETS_ENDPOINT:-https://s3.us-east-005.backblazeb2.com}"
keep_deploys="${KEEP_DEPLOYS:-3}"
keep_records="${KEEP_RECORDS:-30}"
max_delete_fraction="${MAX_DELETE_FRACTION:-0.5}"
prefix="vite/"

export AWS_ACCESS_KEY_ID="${B2_ASSETS_KEY_ID:?B2_ASSETS_KEY_ID is required}"
export AWS_SECRET_ACCESS_KEY="${B2_ASSETS_SECRET:?B2_ASSETS_SECRET is required}"
export AWS_DEFAULT_REGION="${B2_ASSETS_REGION:-us-east-005}"
export AWS_PAGER=""

s3api() { aws --endpoint-url "$endpoint" s3api "$@"; }

# Drops the CLI's "None" placeholder and blank lines; never fails on empty input.
clean_keys() { grep -v -e '^None$' -e '^$' || true; }

# Prints all but the last N lines (portable `head -n -N`).
all_but_last() { awk -v n="$1" '{ line[NR] = $0 } END { for (i = 1; i <= NR - n; i++) print line[i] }'; }

# Lists keys under a prefix, one per line, sorted by name. API errors abort (pipefail).
list_keys() {
  s3api list-objects-v2 --bucket "$bucket" --prefix "$1" --query 'Contents[].Key' --output text |
    tr '\t' '\n' | clean_keys | LC_ALL=C sort
}

delete_keys() { # reads keys on stdin, deletes in batches of 1000
  local batch=() key
  flush() {
    [ "${#batch[@]}" -eq 0 ] && return 0
    local json
    json=$(printf '%s\n' "${batch[@]}" | jq -R '{Key: .}' | jq -s '{Objects: ., Quiet: true}')
    s3api delete-objects --bucket "$bucket" --delete "$json" >/dev/null
    batch=()
  }
  while IFS= read -r key; do
    batch+=("$key")
    [ "${#batch[@]}" -ge 1000 ] && flush
  done
  flush
}

work=$(mktemp -d "${TMPDIR:-/tmp}/b2-prune.XXXXXX")
trap 'rm -rf "$work"' EXIT

build_record="vite-builds/${build_id}.txt"
if ! s3api head-object --bucket "$bucket" --key "$build_record" >/dev/null 2>&1; then
  echo "::warning::No asset record at s3://$bucket/$build_record (B2 upload skipped?) — not pruning."
  exit 0
fi

# 1. Record this build as deployed.
stamp=$(date -u +%Y%m%dT%H%M%SZ)
if [ "${DRY_RUN:-}" != 1 ]; then
  s3api copy-object --bucket "$bucket" --copy-source "$bucket/$build_record" \
    --key "vite-deployed/${stamp}-${build_id}.txt" >/dev/null
fi

# 2. Keep set = union of the newest N deployed builds (always including this one).
{
  echo "$build_record"
  list_keys vite-deployed/ | tail -n "$keep_deploys"
} | LC_ALL=C sort -u >"$work/records"
: >"$work/keep"
while IFS= read -r record; do
  s3api get-object --bucket "$bucket" --key "$record" "$work/one" >/dev/null
  cat "$work/one" >>"$work/keep"
  echo >>"$work/keep"
done <"$work/records"
grep -v '^$' "$work/keep" | LC_ALL=C sort -u >"$work/keep.sorted"

current_count=$(s3api get-object --bucket "$bucket" --key "$build_record" "$work/current" >/dev/null && grep -c . "$work/current" || true)
if [ "${current_count:-0}" -eq 0 ]; then
  echo "::error::Asset record $build_record is empty — refusing to prune."
  exit 1
fi

# 3. Delete everything under vite/ that no kept build references.
list_keys "$prefix" >"$work/all"
LC_ALL=C comm -23 "$work/all" "$work/keep.sorted" >"$work/delete"
total=$(grep -c . "$work/all" || true)
to_delete=$(grep -c . "$work/delete" || true)
echo "B2 prune: ${total} objects under ${prefix}, keeping $(grep -c . "$work/keep.sorted") keys from the last ${keep_deploys} deploys + this build, deleting ${to_delete}."

if [ "$to_delete" -gt 0 ] && awk -v d="$to_delete" -v t="$total" -v f="$max_delete_fraction" 'BEGIN { exit !(d > t * f) }'; then
  echo "::error::Refusing to delete ${to_delete}/${total} objects (more than ${max_delete_fraction} of the bucket). Investigate, or rerun with a higher MAX_DELETE_FRACTION."
  head -20 "$work/delete"
  exit 1
fi

if [ "${DRY_RUN:-}" = 1 ]; then
  echo "DRY_RUN=1 — would delete:"
  cat "$work/delete"
  exit 0
fi
delete_keys <"$work/delete"

# 4. Trim old records (names sort chronologically for vite-deployed/; vite-builds/ by age).
list_keys vite-deployed/ | all_but_last "${keep_records}" | delete_keys
s3api list-objects-v2 --bucket "$bucket" --prefix vite-builds/ \
  --query 'sort_by(Contents, &LastModified)[].Key' --output text |
  tr '\t' '\n' | clean_keys | all_but_last "${keep_records}" |
  { grep -vxF "$build_record" || true; } | delete_keys

echo "B2 prune done."
