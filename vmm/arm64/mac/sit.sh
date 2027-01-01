#!/bin/bash
# bash sit.sh: the same machine once more, with you at Arbace's prompt. Ctrl and ] together end it, and so does (halt). Behind second.sh, which has found
# out how the machine starts here (how.txt). The terminal hands over each key as it comes meanwhile, and is given back as it was, however this ends.
cd "$(dirname "$0")" || exit 1
[ -s how.txt ] || { echo "Please run second.sh first: bash second.sh. This works when Linux came to its prompt there."; exit 1; }
[ -t 0 ] || { echo "sit.sh wants a terminal"; exit 1; }
{ read -r prog; read -r option; read -r words; } < how.txt
export LC_ALL=C GODEBUG=asyncpreemptoff=1 # as second.sh
kept=$(stty -g) || exit 1
back() { stty "$kept" || stty sane; }
trap back EXIT
trap 'exit 1' INT TERM HUP
echo "The machine starts: some seconds, and the kernel's lines first. The keys Ctrl and ] together end it, and so does (halt)."
stty raw -echo
# shellcheck disable=SC2086
"$prog" -on hvf $option -tty -mem 1024 -clock "$(date +%s)" -initrd init.cpio -cmdline "console=ttyAMA0 panic=-1 ${words:+$words }GOMEMLIMIT=300MiB -- /init.ae" Image 2> sit.err
st=$?
back
echo
if [ "$st" = 0 ]; then echo "The machine has ended."; else echo "The machine ended with status $st; its last words are in sit.err:"; tail -n 3 sit.err; fi
exit "$st"
