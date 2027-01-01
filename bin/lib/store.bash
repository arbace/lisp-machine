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
    d=${d%/*}; d=${d:-/}
  done
  [ -n "${ARBACE:-}" ] || ARBACE=$(cd "$repo/.." && pwd)/arbace
  unset d
fi
export ARBACE
export LISPM_STORE=${LISPM_STORE:-$ARBACE/.tmp/lisp-machine}
if [ -z "${LISPM_GO:-}" ]; then
  if [ -n "${ARBACE_GOROOT:-}" ]; then LISPM_GO=$ARBACE_GOROOT/bin/go
  else d=${ARBACE%/*}; [ "$d" != "$ARBACE" ] || d=.; LISPM_GO=$d/tamago-go/bin/go; unset d; fi
fi
export LISPM_GO
# first_in FILE PATTERN: what the pattern's group fits in the first line of FILE that has it. No program is started: every tool begins here
first_in() { local l; while IFS= read -r l || [ -n "$l" ]; do if [[ $l =~ $2 ]]; then printf '%s\n' "${BASH_REMATCH[1]}"; break; fi; done < "$1"; }
# edn_str FILE KEY: the string value of the first :KEY "..." in FILE.
edn_str() { first_in "$1" ".*:$2 \"([^\"]*)\""; }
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
# A checkout whose bin/kdvmm is a stand-in, for a trial, one that doesn't read this file, is given no store but one that says it is a trial's, by a file `trial` in it: in any other, what the stand-in says would pass for what a machine said.
if [ ! -e "$LISPM_STORE/trial" ] && [ -e "$repo/bin/kdvmm" ] && [ -z "$(first_in "$repo/bin/kdvmm" '^(\. "\$repo/bin/lib/store\.bash")$')" ]; then
  echo "store.bash: refused: $repo/bin/kdvmm is not the monitor but a stand-in, and $LISPM_STORE has no file \`trial\`: set LISPM_STORE to a directory of the trial's own, with that file in it" >&2; return 1
fi
[ -d "$LISPM_STORE" ] || mkdir -p "$LISPM_STORE"
if [ -z "${TMPDIR:-}" ]; then
  export TMPDIR=$LISPM_STORE/tmp
fi
[ -d "$TMPDIR" ] || mkdir -p "$TMPDIR"

# lispm_disktools: the host's mke2fs and e2fsck are pin/disktools.edn's, else refused by name (bin/diskimage)
lispm_disktools() {
  local p inst bad=0
  inst=$(apk list --installed 2>"$TMPDIR/disktools.err" | cut -d' ' -f1)
  for p in $(sed -n '/:apk \[/,/\]/p' "$repo/pin/disktools.edn" | grep -o '"[^"]*"' | tr -d '"'); do
    grep -qxF "$p" <<< "$inst" || { echo "lisp-machine: $p (pin/disktools.edn) is not installed" >&2; bad=1; }
  done
  return $bad
}
