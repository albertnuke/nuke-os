#!/bin/bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/../../build/scripts/lib/iso-size.sh"

die() {
  printf '%s\n' "$*" >&2
  exit 1
}

tmp_dir=$(mktemp -d)
trap 'rm -rf -- "$tmp_dir"' EXIT
cd "$tmp_dir"

truncate -s 1024 below.iso
iso_size_gate_finish "$tmp_dir/below.iso" > info || die 'Under-limit ISO was rejected'
grep -q '^ISO size: 1024 bytes (' info || die 'ISO size was not printed to stdout'
[[ -f below.iso ]] || die 'Under-limit ISO did not stay in place'
expected_checksum=$(sha256sum below.iso)
[[ -f SHA256SUMS && $(cat SHA256SUMS) == "$expected_checksum" ]] || die 'ISO checksum is missing or incorrect'
[[ -f below.iso.sha256 && $(cat below.iso.sha256) == "$expected_checksum" ]] || die 'below.iso.sha256 is missing or incorrect'
sha256sum -c --status below.iso.sha256 || die 'below.iso.sha256 does not verify with sha256sum -c'
printf 'PASS under-limit ISO prints size and writes a matching checksum\n'

truncate -s 2147483649 above.iso
printf 'stale checksum\n' > SHA256SUMS
printf 'stale checksum\n' > above.iso.sha256
if (iso_size_gate_finish "$tmp_dir/above.iso") > info 2> error; then
  die 'Over-limit ISO was accepted'
fi
[[ ! -e above.iso && -f above.iso.OVERSIZE ]] || die 'Over-limit ISO was not moved'
[[ ! -e SHA256SUMS ]] || die 'SHA256SUMS still exists after oversized ISO rejection'
[[ ! -e above.iso.sha256 ]] || die 'above.iso.sha256 still exists after oversized ISO rejection'
grep -Fxq "ISO size gate failed. Rejected image moved to $tmp_dir/above.iso.OVERSIZE" error || die 'Missing oversized ISO rejection message'
printf 'PASS over-limit ISO is moved and stale checksum is removed\n'

mkdir bin
printf '#!/bin/bash\nexit 1\n' > bin/awk
chmod +x bin/awk
printf 'stale checksum\n' > SHA256SUMS
printf 'stale checksum\n' > below.iso.sha256
if (PATH="$tmp_dir/bin:$PATH" iso_size_gate_finish "$tmp_dir/below.iso") > info 2> error; then
  die 'ISO was accepted after awk failed'
fi
[[ ! -e SHA256SUMS ]] || die 'SHA256SUMS still exists after awk failure'
[[ ! -e below.iso.sha256 ]] || die 'below.iso.sha256 still exists after awk failure'
printf 'PASS awk failure rejects an under-limit ISO and removes stale checksum\n'
