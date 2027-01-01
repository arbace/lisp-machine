#!/bin/bash
# bash claude.sh: the second of the package's two commands, started by the person themselves. It opens the program's way out, to five names and port 443, tries what must be refused, has Claude Code put in by its own
# installer, and gives the person the machine's prompt. It doesn't start before fourth.sh has passed on this Mac with these very files.
# bash claude.sh delete: the machine's disk deleted, with the sign-in and all work on it, after a question. Nothing else here ever deletes it.
# The machine's disk, its log and what it said lie in a folder of their own, claude-machine in the person's home directory, readable by them alone. claude.txt, the report, has no name, address or token in it
# and nothing of what was typed. For macOS's bash 3.2. FOURTH_SLOW: words.sh.
cd "$(dirname "$0")" || exit 1
report=""
. ./words.sh || exit 1
umask 077
mine=${HOME:?}/claude-machine; disk=$mine/claude.img logs=$mine/logs log=$mine/net.log seen=$mine/logs/seen
stop() { echo; echo "$1"; exit "${2:-1}"; }

alive() { # alive FILE WORDS: whether the program whose number is in FILE is there, and is the one with these words in its command
  local n; n=$(cat "$mine/$1" 2> /dev/null) || return 1
  [ -n "$n" ] && [ "$n" != $$ ] && kill -0 "$n" 2> /dev/null && ps -ww -o command= -p "$n" | grep -q -F -e "$2"
}
held() { alive running claude.sh || alive program claude-machine/claude.img; }
running() { # whether another start of this script has the machine, or its program is still there. That ends by itself within a second when its script is gone
  held || return 1; sleep 3; held
}
asked() { # asked WORD: whether the person types this word
  local got; printf '%s' "Type $1 and Return to go on, anything else to stop: "; IFS= read -r got <&3 || got=""; [ "$got" = "$1" ]
}

if [ "${1:-}" = delete ]; then
  exec 3<&0
  [ -e "$mine" ] || stop "There is no machine: nothing to delete." 0
  ! running || stop "The machine is running. End it first with (halt)."
  echo "This deletes the machine's disk with everything on it: Claude Code, your sign-in, your conversations with Claude, all your work there. It can't be had back."
  echo "Whether the sign-in then ends on Anthropic's side too is not known here: /logout in claude before is the surer way."
  asked delete || stop "Nothing was deleted." 0
  ! running || stop "The machine was started meanwhile. Nothing was deleted."
  rm -f "${mine:?}/claude.img" "${mine:?}/claude.img.part."* "${mine:?}/program" "${mine:?}/net.log" "${mine:?}/state" "${mine:?}/install.sh.txt" "${mine:?}/running" "${mine:?}/logs/"*; st=$?
  [ ! -e "$disk" ] && [ ! -L "$disk" ] || stop "The machine's disk could NOT be deleted: it is still there, with your sign-in and your work on it: claude.img in the folder claude-machine in your home directory."
  # (rm's own word too: in a folder that can't be looked into, no file seems to be there)
  [ "$st" = 0 ] || stop "Not everything could be deleted, see above, and it is not sure that the machine's disk is gone. Please look for claude.img, which has your sign-in on it, in the folder claude-machine in your home directory."
  rmdir "$mine/logs" "$mine" || stop "The machine's disk is deleted; something that is not this script's lies in the folder claude-machine and stays."
  echo "Deleted from this Mac. Where a backup was made meanwhile, by Time Machine for instance, the folder claude-machine is in it too, and is to be taken away there."; exit 0
fi
[ $# = 0 ] || stop "bash claude.sh, or bash claude.sh delete"

# ---- before anything is opened
[ -t 0 ] && [ -t 1 ] || stop "claude.sh needs a terminal: a person sits at it."
[ -s passed ] || stop "First type  bash fourth.sh  and let it pass. It tries, without any connection, whether this Mac holds the program in. Only then does claude.sh start."
shasum -a 256 -c SHA256SUMS > logs/claude-sums 2>&1 || stop "A file of the package is missing or changed. Unpack the package once more, and type  bash fourth.sh"
mark > logs/mark 2> /dev/null
cmp -s logs/mark passed || stop "Something is another than when fourth.sh passed: the files, macOS's version, or the Mac. Type  bash fourth.sh  once more."
listed || exit 1
[ -n "$(command -v lsof)" ] || stop "lsof is not there, and nothing goes out unwatched."
! running || stop "The machine is running already, in another window. Nothing was started."
servers=$(name_servers)
! why=$(offline) || stop "$why Nothing was started."
free=$(free_mb); mem=8192; [ "$free" -ge 12288 ] || mem=4096
[ "$free" -ge 5120 ] || stop "Only $free MB of memory are free. Please close some programs first."
if [ ! -e "$disk" ]; then n=$(room "$HOME"); [ "${n:-4000}" -ge 4000 ] || stop "The machine's disk may need 4000 MB, and there are $n MB. Please make room first."; fi

exec 3<&0
echo "May this program connect to $(echo "$names" | sed 's/ /, /g; s/, \([^,]*\)$/ and \1/'), port 443, and to nothing else but this Mac's servers for names?"
asked yes || stop "Nothing was opened." 0

mkdir -p "$mine" "$logs" && chmod 700 "$mine" "$logs" || stop "The folder claude-machine can't be made in your home directory."
running && stop "The machine is running already, in another window. Nothing was started."
if [ -e claude.txt ]; then n=1; while [ -e "claude-$n.txt" ]; do n=$((n + 1)); done; mv claude.txt "claude-$n.txt" || stop "The report of last time can't be renamed, and would be written over. Nothing was started."; fi
report=claude.txt; : > "$report" || stop "claude.txt can't be written in the directory mac-fourth. Nothing was started."
echo $$ > "$mine/running" || stop "The folder claude-machine can't be written to. Nothing was started."
settings=$(stty -g <&3)
ended() {
  [ -z "$pid" ] || kill -9 "$pid" 2> /dev/null; stty "$settings" <&3 2> /dev/null; rm -f "${mine:?}/running" "${mine:?}/program"
  lookover claude.txt || return
  echo "claude.txt, in the directory mac-fourth, may be sent: versions, counts and sizes. It was looked over: no name, no address, and nothing of what you typed."
}
trap ended EXIT; trap 'echo; fail "claude.sh was stopped"; exit 1' INT TERM HUP
if command -v caffeinate > /dev/null; then caffeinate -i -w $$ 9>&- & fi

say "macOS $(sw_vers -productVersion) ($(sw_vers -buildVersion)), $(sysctl -n machdep.cpu.brand_string); the machine gets $mem MB, which it takes only as it touches them"
touch "$log"; chmod 600 "$log"
watch_over || exit 1
if [ ! -e "$disk" ]; then
  rm -f "${mine:?}/state"
  unpacked "$disk" && chmod 600 "$disk" || { fail "the machine's disk could not be made"; exit 1; }
  info "a new machine: its disk lies in the folder claude-machine in your home directory, readable by you alone"
fi
did() { grep -qxF -e "$1 $(digest SHA256SUMS)" "$mine/state" 2> /dev/null; } # whether a step has passed with these very files
done_() { echo "$1 $(digest SHA256SUMS)" >> "$mine/state"; }

# ---- the one place where this script opens the way out
online() { # online WORDS OPTION...: the options of a start with it
  local words=$1; shift
  machine "$disk" "$mem" "$words" -net outside -net-names outside.names -net-log "$log" "$@"
  before=$(($(wc -l < "$log"))); new_watch
}
watched() { # watched NAME: what the program's log and macOS say of the run that has just ended; no address is told
  local wrong peers moved
  tail -n "+$((before + 1))" "$log" > "$logs/$1.run"
  wrong=$(judged "$seen" "$logs/$1.run" "$servers")
  peers=$(awk -F '\t' '$4 != "-" { print $4 }' "$seen" | sort -u | grep -c ':443$')
  moved=$(awk -F '\t' 'NF == 6 { n += $5 + $6 } END { printf "%d", n / 1000000 }' "$logs/$1.run")
  awk -F '\t' -v names=" $names " 'NF == 6 && $4 !~ /^(begins$|refused: |noted: |the policy forbade)/ && index(names, " " $2 " ") { n[$2]++; o[$2] += $5; i[$2] += $6 }
    END { for (h in n) printf "INFO: %s: %d connections, %d bytes out, %d in\n", h, n[h], o[h], i[h] }' "$logs/$1.run" | sort | shown
  info "$1: refused $(grep -c -E "$(printf '\t')(refused: |stopped: |the policy forbade)" "$logs/$1.run") times; macOS was asked $looks times for the program's connections and named $peers places on port 443"
  if [ -n "$wrong" ]; then echo "$wrong" | shown; fail "$1: macOS saw a connection that must not be"; return 1; fi
  sighted "$1" || return 1
  # a few small files may come between two looks, and some megabytes can't
  if [ "$moved" -ge 3 ] && [ "$peers" = 0 ]; then fail "$1: $moved MB went through the program's connections, and macOS named none: so it is no witness"; return 1; fi
}
typed() { # typed NAME SECONDS: one start, session/NAME.txt or $logs/NAME.asked typed at bash's prompt; what the machine said is in $logs/NAME.lines
  local st name=$1 file=session/$1.txt
  [ ! -e "$logs/$name.asked" ] || file=$logs/$name.asked
  online "$wide" -timeout "$((($2 - 10) * slow))s" -session "$file" -prompt 'lisp:~$ '
  each=look; limited "$2" "$logs/$name.out" "$logs/$name.err" "${start[@]}"; st=$?; each=""
  clean "$name"
  if [ "$st" != 0 ]; then
    grep '^vmm64: \|^the ' "$logs/$name.err" | sed -E 's/[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+/ADDRESS/g; s,/[^ ]*/,,g' | head -n 5 | cut -c 1-300 | shown; fail "$name: the machine did not end well (status $st)$(ended_so "$st")"
  fi
  ! complains "$name" || st=1
  watched "$name" || st=1
  return "$st"
}
answer() { sed -n "s/^$1: //p" "$logs/$2.lines" | tail -n 1; }

# ---- 1. one small file, what must be refused, and the installer's text
if ! did reached; then
  echo; echo "== the way out is tried: one small file, then what must be refused, then the installer's text is fetched. About a minute"
  typed reach 240; st=$?
  case $(answer "small file" reach) in
    "status 0, 1 "*) pass "reach: a small file came from downloads.claude.ai" ;;
    "status 22, "*) fail "reach: downloads.claude.ai was reached, and does not have the small file any more that this test asks for. Nothing is wrong with your network; the test needs another file"; st=1 ;;
    *) fail "reach: the small file did not come ($(answer 'small file' reach | cut -c 1-60)), so nothing that follows proves anything. Is this Mac connected? With a VPN or a proxy it may be that names lead to places that the program refuses"; st=1 ;;
  esac
  no=$(held_back "$logs/reach.run")
  for what in "a sixth name" "port 80" "a bare address" "the gateway" "a cloud's own address" "another name in the greeting" "plain text on port 443"; do
    case $(answer "$what" reach) in "" | "status 0") no="$no $what (the machine's own word);" ;; esac
  done
  if [ -z "$no" ]; then pass "refused: a sixth name, port 80, a bare address, the gateway, a cloud's own address, another name in the greeting, plain text; each by the program's own word"
  else fail "NOT refused as it should be:$no"; st=1; fi
  [ "$st" = 0 ] || stop "The way out does not do what it should. Nothing was installed. claude.txt says what happened."
  # it comes in base64: so it is here to the byte what it is there, and can't look like an answer
  sed -n '/^-----installer begins-----$/,/^-----installer ends-----$/p' "$logs/reach.lines" | sed '1d;$d' | openssl base64 -d > "$mine/install.sh.txt"
  case $(answer installer reach) in "status 0, "*) ;; *) fail "the installer's text did not come"; exit 1 ;; esac
  [ "$(answer installer reach | sed 's/.*sha256 //')" = "$(digest "$mine/install.sh.txt")" ] || { fail "the installer's text did not come whole"; stop "Nothing was installed. Please type  bash claude.sh  again."; }
  info "installer: $(answer installer reach | sed 's/^status 0, //')"
  done_ reached
fi

# ---- 2. the installer, once
if ! did installed; then
  sum=$(answer installer reach | sed -n 's/.*sha256 \([0-9a-f]\{64\}\)$/\1/p') size=$(answer size reach | sed -n 's/^\([0-9]\{7,\}\) bytes$/\1/p') version=$(answer version reach)
  [ -n "$sum" ] && [ -s "$mine/install.sh.txt" ] && [ "$(digest "$mine/install.sh.txt")" = "$sum" ] || { rm -f "${mine:?}/state"; stop "The installer's text that was fetched is not there any more, or is another. Please type  bash claude.sh  again: it fetches the text anew."; }
  if [ -n "$size" ]; then size="$((size / 1000000)) MB"; else size="some 340 MB, as it was at the end of 2026 (its list did not say)"; fi
  echo; echo "== the installer's text, as claude.ai has given it. Nothing of it has run yet"; echo
  cat -v "$mine/install.sh.txt" # (a character that would move the cursor or hide a line is shown, and not done)
  echo; echo "== so far the text. It lies in claude-machine/install.sh.txt too. When it runs, it fetches Claude Code $version from downloads.claude.ai: $size. It runs in the machine, as an ordinary user, and not on this Mac."
  asked install || stop "Nothing was installed. bash claude.sh begins here again." 0
  sed "s/SUM/$sum/g" session/install.txt > "$logs/install.asked"
  echo "== it runs: silent for some minutes"
  typed install 1800; st=$?
  grep -qx 'the same text' "$logs/install.lines" || { fail "install: the text on the machine's disk is another than the one that was shown, or is gone; the next start fetches it again and shows it"; rm -f "${mine:?}/state"; st=1; }
  [ "$(answer installer install)" = "status 0" ] || { fail "install: the installer ended with $(answer installer install | cut -c 1-40)"; st=1; }
  grep -qx 'the program is the one of the list' "$logs/install.lines" || { fail "install: the program's sum is not the one of its maker's list"; st=1; }
  [ "$(answer 'it starts' install)" = "status 0" ] || { fail "install: the program does not start: $(answer 'it starts' install | cut -c 1-40)"; st=1; }
  if [ "$st" != 0 ]; then echo "-- the machine's last lines"; tail -n 25 "$logs/install.lines" | cut -c 1-300; stop "claude.txt says what happened. bash claude.sh tries the installer again."; fi
  pass "install: Claude Code $(answer version install) is there, its sum is the one of its maker's list, and it starts"
  done_ installed
fi

# ---- 3. the person's own
cat <<'END'

== The machine starts now, with Arbace's prompt, user=>. These scripts write nothing down of what you type or see from here on.

   (sh "claude")   starts Claude Code. It shows an address: open it in this Mac's browser, sign in there, and paste the code back here
   Ctrl-X          a second prompt beside it, and back
   (sh)            a shell
   (halt)          the end. Please leave this way: Ctrl-] is a pulled plug, and what was written in the last seconds may be missing then

   What you type at the prompt has all rights in the machine; what you start from it is an ordinary user there and can't get more.
   What you type to Claude, and what it reads of the machine's files, goes to Anthropic. Nothing of this Mac's files can be read from the machine.
   Claude Code keeps your conversations and your sign-in on the machine's disk, and a shell what was typed at it. That disk is the file claude-machine/claude.img in your home directory, and so in your
   backups too. bash claude.sh delete takes it away.
   If macOS asks whether Terminal may find devices in the local network: that is this Mac's server for names. Allow it, or no name is found.

END
rows=24 cols=80; read -r rows cols < <(stty size <&3); [ "${rows:-0}" -gt 0 ] && [ "${cols:-0}" -gt 0 ] || { rows=24; cols=80; }
online "lispm.term=${TERM:-dumb} lispm.color=${COLORTERM:-} lispm.rows=$rows lispm.cols=$cols lispm.init=arbace" -tty
stty raw -echo <&3
"${start[@]}" <&3 2> "$logs/person.err" 9>&- &
pid=$!; echo "$pid" > "$mine/program"; halted=0
while kill -0 "$pid" 2> /dev/null; do
  if ! look "$pid"; then halted=1; kill -9 "$pid"; break; fi
  sleep 0.5
done
wait "$pid" 2> /dev/null; st=$?; pid=""
stty "$settings" <&3
echo; echo "== the machine has ended"
# the first six, and behind them those that say that something went wrong, wherever they stand
grep '^vmm64: ' "$logs/person.err" | grep -v '^vmm64: exit: ' | awk 'NR <= 6 || /^vmm64: at the end: |: not back|the framework refused|the disk may lack/' | head -n 12 | cut -c 1-300
flushed person "$logs/person.err"
[ "$halted" = 0 ] || fail "person: the program was ended by this script: it listened, or spoke to another port, or lsof no longer answered"
watched person || true
grep -E "$(printf '\t')(refused: |stopped: |the policy forbade)" "$logs/person.run" | cut -f 2-4 | sort | uniq -c | head -n 30 > "$logs/refused.now"
if [ -s "$logs/refused.now" ]; then echo "-- not let through, by the program's own word (this is not in claude.txt):"; cat "$logs/refused.now"; fi
if closed "$disk"; then info "the machine closed its disk"; else info "the machine ended without closing its disk: what was written in its last seconds may be missing. The next start puts it in order"; fi
[ "$st" = 0 ] || info "the program's status was $st$(ended_so "$st")"
echo
echo "The machine's disk stays, with your sign-in and your conversations on it, in the folder claude-machine in your home directory. bash claude.sh starts it again; bash claude.sh delete deletes it."
exit "$bad"
