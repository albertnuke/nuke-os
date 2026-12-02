#!/bin/bash
set -euo pipefail

export NUKE_ISO_MAX_BYTES=1
source "$(dirname "${BASH_SOURCE[0]}")/../../build/scripts/lib/iso-size.sh"

tmp_dir=$(mktemp -d)
trap 'rm -rf -- "$tmp_dir"' EXIT
truncate -s 2147483647 "$tmp_dir/below.iso"
truncate -s 2147483648 "$tmp_dir/at.iso"
truncate -s 2147483649 "$tmp_dir/above.iso"

failed=0
report() {
  if (( $1 == 0 )); then
    printf 'PASS %s\n' "$2"
  else
    printf 'FAIL %s\n' "$2"
    failed=1
  fi
}

status=0
iso_size_gate "$tmp_dir/below.iso" > "$tmp_dir/info" 2> "$tmp_dir/error" || status=$?
report "$status" 'limit minus one passes'

status=0
[[ $(cat "$tmp_dir/info") == 'ISO size: 2147483647 bytes ('*', limit 2147483648 bytes ('*', headroom 1 bytes' ]] || status=$?
report "$status" 'passing ISO prints size, limit, and headroom'

status=0
iso_size_gate "$tmp_dir/at.iso" > "$tmp_dir/info" 2> "$tmp_dir/error" || status=$?
report "$status" 'exactly at the limit passes'

status=0
if iso_size_gate "$tmp_dir/above.iso" > "$tmp_dir/info" 2> "$tmp_dir/error" ||
   ! grep -Fxq 'ERROR: ISO is 2147483649 bytes, over the 2147483648-byte (2 GiB) limit by 1 bytes' "$tmp_dir/error"; then
  status=1
fi
report "$status" 'limit plus one fails with the expected error'

status=0
if iso_size_gate "$tmp_dir/missing.iso" > "$tmp_dir/info" 2> "$tmp_dir/error" ||
   ! grep -Fq 'ERROR: ISO file is missing' "$tmp_dir/error"; then
  status=1
fi
report "$status" 'missing ISO fails with an error'

exit "$failed"
