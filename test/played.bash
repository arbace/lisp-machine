#!/bin/bash
# test/played.bash FUNCTIONS WORD...: test/trials.ae's other half: calls functions that were taken out of a script, FUNCTIONS, in a bash of their own. The words are the calls, one after the other, each ended by `;`, or by `&` for one that is to run beside
# the next. What PLAYED names is not run but asked of the trial: the words go out on standard output with a zero byte behind each, and a line comes back: a status (what it says is in $AT/say and $AT/warn), `real`, or `input`, where it is to have what stands on
# standard input first. What the calls themselves say is in $AT/out and $AT/err.
set -uo pipefail
exec 18>&1 19<&0 > "$AT/out" 2> "$AT/err" < /dev/null
played() {
  local st; printf '%s\0' $# "$@" >&18; IFS= read -r st <&19
  [ "$st" != input ] || { command cat > "$AT/input"; printf '0\0' >&18; IFS= read -r st <&19; }
  [ "$st" != real ] || { command "$@"; return; }
  [ ! -s "$AT/say" ] || command cat "$AT/say"; [ ! -s "$AT/warn" ] || command cat "$AT/warn" >&2; return "$st"
}
. "$1"; for word in ${PLAYED-}; do eval "$word() { played $word \"\$@\"; }"; done
st=0 call=()
for word in "${@:2}"; do
  case $word in
    ";") "${call[@]}"; st=$?; call=() ;;
    "&") "${call[@]}" 18>&- 19<&- & call=(); played began $! ;;
    *) call+=("$word") ;;
  esac
done
exit $st
