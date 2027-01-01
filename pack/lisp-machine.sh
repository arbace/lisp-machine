#!/bin/sh
# The Lisp machine on a Linux computer, x86-64 with /dev/kvm: `sh lisp-machine.sh`. https://github.com/arbace/lisp-machine
# It fetches a program of 3 MB, compares it with the SHA-256 below and starts it. That looks at what the computer has, says what is missing, fetches the rest (@MB@ MB) and has the machine here in
# the terminal. Everything lies in one folder, ~/.local/share/lisp-machine (or below XDG_DATA_HOME); no other place is written, no service is made, nothing listens, and root isn't needed.
# `sh lisp-machine.sh remove` deletes that folder. `sh lisp-machine.sh check` only looks.
set -eu
umask 077

main() {
  from=@FROM@
  head=@HEAD@ sum=@SUM@
  no() { echo "lisp-machine: $*" >&2; exit 1; }
  [ "$(uname -s)" = Linux ] || no "this is for Linux, and here is $(uname -s)."
  case $(uname -m) in x86_64 | amd64) ;; *) no "this is for processors of the kind x86-64, and here is $(uname -m)." ;; esac
  dir=${XDG_DATA_HOME:-${HOME:?}/.local/share}/lisp-machine
  p=$dir/lisp-machine
  ours() { [ -f "$1" ] && [ "$(sha256sum < "$1" | cut -c 1-64)" = "$sum" ]; }
  if ! ours "$p"; then
    [ "${1:-}" != remove ] || [ -f "$p" ] || { echo "lisp-machine: there is nothing to remove."; return 0; }
    mkdir -p "$dir" || no "the folder $dir can't be made."
    n=$p.$$ # (two starts at once have a file each)
    trap 'rm -f "$n" "$n.why"' EXIT
    if command -v curl > /dev/null; then curl -fsSL --connect-timeout 30 "$from" 2> "$n.why" | head -c "$head" > "$n" || :
    elif command -v wget > /dev/null; then wget -T 60 -O - "$from" 2> "$n.why" | head -c "$head" > "$n" || :
    else no "curl or wget is needed to fetch the machine, and neither is here."; fi
    if [ "$(wc -c < "$n")" -lt "$head" ]; then no "the first $head bytes of the machine didn't come; is there a network, and room in $dir? $(tail -n 1 "$n.why")"; fi
    ours "$n" || no "what came from $from isn't what this script was made for: nothing was started. If a newer one is out, fetch lisp-machine.sh again."
    chmod 700 "$n"
    mv -f "$n" "$p"
    rm -f "$n.why"
    trap - EXIT
  fi
  [ -t 0 ] || [ ! -t 1 ] || exec < /dev/tty # (after `curl ... | sh` the script itself is the input)
  "$p" help > /dev/null 2>&1 || [ $? != 126 ] || no "$p can't be started: that place allows no programs (noexec). XDG_DATA_HOME=/another/folder names another."
  exec "$p" "$@"
}
main "$@" # (the whole script is here before its first line runs)
