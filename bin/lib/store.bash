# The machine's locations, resolved once for every script of bin/ (sourced after it sets $repo; never /root hard-coded):
#   ARBACE              Arbace's checkout (github.com/arbace/arbace). Default: the nearest directory above this clone that
#                       is an Arbace checkout (a clone kept inside Arbace's .tmp/), else ../arbace beside this clone.
#   LISPM_STORE   the shared store of pinned inputs and work (never committed): the kernel's tarball and tree under
#                       src/, the monitor's build under vmm-bin/, the builds and boots
#                       under work/VERSION/, VERSION the pinned kernel's. Default: $ARBACE/.tmp/lisp-machine.
#   LISPM_GO      the Go toolchain that builds the monitor: TamaGo's go1.27.1, as Arbace pins it
#                       ($ARBACE_GOROOT/bin/go, else the sibling of Arbace's checkout: $(dirname $ARBACE)/tamago-go).
#                       Never the host's go.
# Refused with one line, nothing set and nothing made, unless $repo is the absolute path of the checkout this file is in (a copy without .git counts). Unset, the places below would be //arbace/.tmp/... . test/store-test
case ${repo-} in
  '') _why="\$repo is ${repo+empty}${repo-unset}" ;;
  /*) if [ "$repo" -ef / ]; then _why="\$repo is / ($repo)"
      elif [ ! "$repo/bin/lib/store.bash" -ef "${BASH_SOURCE[0]}" ] || [ ! -f "$repo/pin/linux.edn" ]; then _why="\$repo ($repo) is not the checkout this file is in"
      else _why=; fi ;;
  *) _why="\$repo ($repo) is not absolute" ;;
esac
if [ -n "$_why" ]; then echo "store.bash: refused: $_why; set repo to the checkout's absolute path before sourcing it" >&2; unset _why; return 1; fi
unset _why
if [ -z "${ARBACE:-}" ]; then
  d=$(cd "$repo/.." && pwd)
  while [ "$d" != / ]; do
    if [ -x "$d/bin/arbace-go" ] && [ -d "$d/arbace" ] && [ -e "$d/.git" ]; then ARBACE=$d; break; fi
    d=$(dirname "$d")
  done
  [ -n "${ARBACE:-}" ] || ARBACE=$(cd "$repo/.." && pwd)/arbace
  unset d
fi
export ARBACE
export LISPM_STORE=${LISPM_STORE:-$ARBACE/.tmp/lisp-machine}
if [ -z "${LISPM_GO:-}" ]; then
  if [ -n "${ARBACE_GOROOT:-}" ]; then LISPM_GO=$ARBACE_GOROOT/bin/go
  else LISPM_GO=$(dirname "$ARBACE")/tamago-go/bin/go; fi
fi
export LISPM_GO
# edn_str FILE KEY: the string value of the first :KEY "..." in FILE.
edn_str() { sed -n "s/.*:$2 \"\\([^\"]*\\)\".*/\\1/p" "$1" | head -1; }
# edn_num FILE KEY: the number value of the first :KEY N in FILE.
edn_num() { sed -n "s/.*:$2 \\([0-9][0-9]*\\).*/\\1/p" "$1" | head -1; }
# What the pins say of the subject (pin/linux.edn, pin/alpine.edn), for every script; no script names a version:
#   LISPM_VERSION   the pinned Linux
#   LISPM_TREE      the source tree every build reads: the archive's with Alpine's patches applied (bin/fetch), in src/
#   LISPM_WORK      the builds and boots of that version
#   LISPM_STAMP     KBUILD_BUILD_TIMESTAMP: the day of the pinned release
LISPM_VERSION=$(edn_str "$repo/pin/linux.edn" version)
LISPM_STAMP=$(edn_str "$repo/pin/linux.edn" released)
LISPM_TREE=$LISPM_STORE/src/linux-$(edn_str "$repo/pin/alpine.edn" version)
LISPM_WORK=$LISPM_STORE/work/$LISPM_VERSION
export LISPM_VERSION LISPM_STAMP LISPM_TREE LISPM_WORK
# LISPM_RESOLVE_ONLY=1: the locations alone, nothing made (bin/check, which reads only what is committed)
if [ "${LISPM_RESOLVE_ONLY:-}" = 1 ]; then return 0; fi
mkdir -p "$LISPM_STORE"
if [ -z "${TMPDIR:-}" ]; then
  export TMPDIR=$LISPM_STORE/tmp
fi
mkdir -p "$TMPDIR"

# lispm_cc: LISPM_MAKEVARS, what every make of the kernel is given: the C compiler (LISPM_CC), and no pahole and no rustc, whose
# versions Kconfig would else write into the configuration from whatever the host has (neither is used: no BTF, no CONFIG_RUST). The
# compiler is gcc at Arbace's pin (bin/lib/repr-c/gcc-pin.bash: the apks of tools/gcc/, extracted, never installed), refused when its
# tree is not taken. The host's own gcc, which follows apk upgrade, builds the host's tools alone (HOSTCC).
lispm_cc() {
  local root=$ARBACE
  . "$ARBACE/bin/lib/repr-c/gcc-pin.bash"
  gcc_pin_taken || { echo "lisp-machine: $(gcc_pin_why)" >&2; return 1; }
  LISPM_CC=$(gcc_pin_home)/bin/gcc
  LISPM_MAKEVARS="CC=$LISPM_CC PAHOLE=no-pahole RUSTC=no-rustc"
  export LISPM_CC LISPM_MAKEVARS
}

# lispm_disktools: the host's mke2fs and e2fsck are pin/disktools.edn's, else refused by name (bin/diskimage)
lispm_disktools() {
  local p inst bad=0
  inst=$(apk list --installed 2>"$TMPDIR/disktools.err" | cut -d' ' -f1)
  for p in $(sed -n '/:apk \[/,/\]/p' "$repo/pin/disktools.edn" | grep -o '"[^"]*"' | tr -d '"'); do
    grep -qxF "$p" <<< "$inst" || { echo "lisp-machine: $p (pin/disktools.edn) is not installed" >&2; bad=1; }
  done
  return $bad
}
