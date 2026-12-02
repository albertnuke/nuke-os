#!/bin/bash
# Apply a required set of patches in glob order.
apply_patch_dir() {
  local dir=$1 min_count=${2:-1} nullglob_state p
  local -a patches
  nullglob_state=$(shopt -p nullglob) || true
  shopt -s nullglob
  patches=("$dir"/*.patch)
  eval "$nullglob_state"

  if [[ ! -d $dir ]] || (( ${#patches[@]} < min_count )); then
    die "no patches found in $dir (expected at least $min_count)"
  fi
  for p in "${patches[@]}"; do
    [[ -f $p && -s $p ]] || die "patch is not a regular non-empty file: $p"
    echo "applying ${p##*/}"
    patch -Np1 -i "$p" || die "failed to apply patch: $p"
  done
}
