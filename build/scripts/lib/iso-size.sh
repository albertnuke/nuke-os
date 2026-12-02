#!/bin/bash

# The project has a standing 2 GiB limit for release ISOs.
readonly NUKE_ISO_MAX_BYTES=2147483648

iso_size_gate() {
  local path=${1-} size error
  if [[ ! -f $path ]]; then
    error="ISO file is missing or is not a regular file: $path"
  elif ! size=$(stat -c %s -- "$path" 2>/dev/null) &&
       ! size=$(stat -f %z -- "$path" 2>/dev/null) &&
       ! size=$(wc -c < "$path"); then
    error="could not read ISO size: $path"
  fi

  if [[ -n ${error:-} ]]; then
    printf 'ISO size: unavailable, limit %s bytes (2.00 GiB), headroom unavailable\n' "$NUKE_ISO_MAX_BYTES"
    printf 'ERROR: %s\n' "$error" >&2
    return 1
  fi

  awk -v size="$size" -v limit="$NUKE_ISO_MAX_BYTES" 'BEGIN {
    printf "ISO size: %.0f bytes (%.1f MiB, %.2f GiB), limit %.0f bytes (%.2f GiB), headroom %.0f bytes\n",
      size, size / 1048576, size / 1073741824, limit, limit / 1073741824, limit - size
  }'

  # The "under 2 GB" rule is inclusive: an ISO exactly at the limit passes.
  if (( size > NUKE_ISO_MAX_BYTES )); then
    printf 'ERROR: ISO is %d bytes, over the %d-byte (2 GiB) limit by %d bytes\n' \
      "$size" "$NUKE_ISO_MAX_BYTES" "$((size - NUKE_ISO_MAX_BYTES))" >&2
    return 1
  fi
}
