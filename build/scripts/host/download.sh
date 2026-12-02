#!/bin/bash
# make download / make verify — fetch every source in packages/sources/sources.list
# into build/cache/sources and verify it. Runs on the build VM (any user).
#   download.sh            fetch missing files, verify all
#   download.sh --verify   verify only (no network)
# Every file must match its committed SHA-256 pin in packages/manifests/sources.sha256
# as well as any md5:/sha256: hash given in sources.list; for a gpg:FPR entry, its upstream
# detached signature (<file>.sig) must also verify with packages/keys/FPR.asc. tofu means no
# upstream checksum or signature in the list: the file is verified only against its pin.
# Pins must already exist; a missing pin fails both modes, and this script never creates or
# rewrites pins.
source "$(dirname "$0")/../lib/common.sh"

LIST=$NUKE_ROOT/packages/sources/sources.list
PIN=$NUKE_MANIFESTS/sources.sha256
mkdir -p "$NUKE_SOURCES"
[[ -f $PIN ]] || die "missing $PIN"
verify_only=0; [[ ${1:-} == --verify ]] && verify_only=1

# Official LFS package mirror: every LFS 13.1 tarball and patch, used when the
# upstream URL fails (integrity is still enforced by the checksums below).
LFS_MIRROR=https://ftp.osuosl.org/pub/lfs/lfs-packages/13.1

fetch_file() { # fetch_file NAME URL [MIRROR...] — download $NUKE_SOURCES/NAME unless it is there
  local f=$1 url=$2 u; shift
  [[ -s $NUKE_SOURCES/$f ]] && return 0
  for u in "$@"; do
    if wget -q --tries=4 --waitretry=5 --timeout=60 --retry-on-http-error=429,500,502,503,504 \
         -O "$NUKE_SOURCES/.$f.part" "$u"; then
      mv "$NUKE_SOURCES/.$f.part" "$NUKE_SOURCES/$f"
      [[ $u == "$url" ]] || echo "fetched $f from the LFS mirror" >&2
      return 0
    fi
    rm -f "$NUKE_SOURCES/.$f.part"
  done
  echo "DOWNLOAD FAILED: $url" >&2; return 1
}
fetch() { # fetch URL HASH GROUP [SIG_URL]
  local url=$1 hash=$2 group=$3 f; f=$(basename "$url")
  local urls=("$url"); [[ $group == lfs ]] && urls+=("$LFS_MIRROR/$f")
  fetch_file "$f" "${urls[@]}" || return 1
  # gpg: entries also need the upstream detached signature (SIG_URL, default URL.sig).
  if [[ $hash == gpg:* ]]; then fetch_file "$f.sig" "${4:-$url.sig}"; fi
}
export -f fetch_file fetch; export NUKE_SOURCES LFS_MIRROR
# fetch's arguments, URL HASH GROUP [SIG_URL]: one source per line, never with a trailing
# blank (xargs -L would continue such a line onto the next one).
FETCH_ARGS='{s = $1; for (i = 2; i <= NF && i <= 4; i++) s = s " " $i; print s}'

if (( ! verify_only )); then
  log "downloading sources (parallel)"
  if ! grep -E '^https?://' "$LIST" | awk "$FETCH_ARGS" | xargs -P 8 -L 1 bash -c 'fetch "$@"' _; then
    # Some servers (kernel.org's mirrors) refuse bursts of parallel requests:
    # fetch whatever is still missing once more, one file at a time.
    log "retrying failed downloads one at a time"
    sleep 10
    grep -E '^https?://' "$LIST" | awk "$FETCH_ARGS" | xargs -P 1 -L 1 bash -c 'fetch "$@"' _ \
      || die "one or more downloads failed"
  fi
fi

# gpg_ok FILE SIG FPR — SIG is a good detached signature of FILE by the key whose primary
# fingerprint is FPR. Only packages/keys/FPR.asc is imported, into a throwaway keyring.
gpg_ok() {
  local file=$1 sig=$2 fpr=$3 home out
  command -v gpg >/dev/null ||
    die "gpg not found: it checks the gpg: entries of sources.list (install gnupg, as build/scripts/host/vm-provision.sh does)"
  [[ $fpr =~ ^[0123456789ABCDEF]{40}$ ]] || { warn "gpg: needs a 40-character uppercase hex fingerprint, not '$fpr'"; return 1; }
  [[ -f $NUKE_ROOT/packages/keys/$fpr.asc ]] || { warn "missing key packages/keys/$fpr.asc"; return 1; }
  [[ -f $sig ]] || { warn "missing signature ${sig##*/}"; return 1; }
  home=$(mktemp -d) || return 1
  # stdin is closed: in the verify loop it is sources.list.
  GNUPGHOME=$home gpg --batch --quiet --import "$NUKE_ROOT/packages/keys/$fpr.asc" </dev/null 2>/dev/null || true
  # gpg exiting non-zero fails too: its status output is dropped.
  out=$(GNUPGHOME=$home gpg --batch --no-auto-key-retrieve --status-fd 1 --verify "$sig" "$file" </dev/null 2>/dev/null) || out=
  rm -rf "$home"
  # Good: a VALIDSIG whose last field (the primary key fingerprint) is FPR, and no BADSIG,
  # ERRSIG, REVKEYSIG or NO_PUBKEY. EXPKEYSIG is fine: the signature was valid when made.
  ! grep -qE '^\[GNUPG:\] (BADSIG|ERRSIG|REVKEYSIG|NO_PUBKEY)( |$)' <<< "$out" &&
    grep -qE "^\[GNUPG:\] VALIDSIG .* $fpr\$" <<< "$out"
}

log "verifying checksums"
bad=0 n=0
while read -r url hash group sig; do
  [[ $url =~ ^https?:// ]] || continue
  f=$(basename "$url"); p=$NUKE_SOURCES/$f; n=$((n+1))
  [[ -z $sig || $hash == gpg:* ]] || { warn "SIG_URL is only allowed for gpg: entries: $f"; bad=1; }
  [[ -f $p ]] || { warn "missing $f"; bad=1; continue; }
  sha=$(sha256sum "$p" | awk '{print $1}')
  case $hash in
    md5:*)    [[ $(md5sum "$p" | awk '{print $1}') == "${hash#md5:}" ]] || { warn "MD5 MISMATCH $f"; bad=1; } ;;
    sha256:*) [[ $sha == "${hash#sha256:}" ]] || { warn "SHA256 MISMATCH $f"; bad=1; } ;;
    gpg:*)    gpg_ok "$p" "$p.sig" "${hash#gpg:}" || { warn "GPG SIGNATURE FAILED $f"; bad=1; } ;;
    tofu)     ;;
    *)        warn "unknown hash spec for $f"; bad=1 ;;
  esac
  pinned=$(awk -v f="$f" '$2==f {print $1}' "$PIN")
  if [[ -z $pinned ]]; then
    warn "NO SHA256 PIN for $f (add it to packages/manifests/sources.sha256 from upstream release data; pins are never created automatically)"; bad=1
  elif [[ $pinned == *$'\n'* ]]; then
    warn "MULTIPLE SHA256 PINS for $f in packages/manifests/sources.sha256 (keep exactly one)"; bad=1
  elif [[ $pinned != "$sha" ]]; then
    warn "SHA256 differs from pinned value: $f"; bad=1
  fi
done < "$LIST"
(( bad == 0 )) || die "source verification failed (see warnings above): delete corrupted files and re-download; add missing pins from upstream data"
log "all $n sources verified (sha256 pins: packages/manifests/sources.sha256)"
