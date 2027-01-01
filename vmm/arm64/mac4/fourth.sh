#!/bin/bash
# bash fourth.sh: the first of the package's two commands. What claude.sh needs of this Mac, tried without any connection: the memory, the wall of macOS's sandbox around the program, the machine's disk, a whole
# Linux within the wall. Everything it learns goes to fourth.txt at once. When all has passed it writes the file "passed", without which claude.sh doesn't start.
# It needs no root, reads no file but those beside it and writes none outside this directory. For macOS's bash 3.2. FOURTH_SLOW: words.sh.
cd "$(dirname "$0")" || exit 1
[ "$0" = fourth.sh ] || exec bash fourth.sh # bash's own messages name the script as it was called: no directory's name is to stand in fourth.txt
umask 077 # what it writes is for this person alone
logs=logs report=""
. ./words.sh || exit 1

# ---- memory
tree() { # tree NAME MEM: a small guest that reads what the machine was given and writes to the first and the last bytes of its memory. Its seed is told nowhere: logs/NAME.seed, which is deleted
  local st
  limited 30 "logs/$1.out" "logs/$1.err" "$prog" -on hvf -mem "$2" -timeout "$((20 * slow))s" tree; st=$?
  clean "$1"; sed -n 's/^seed //p' "logs/$1.lines" > "logs/$1.seed"
  sed 's/^seed [0-9a-f ]*$/seed SEED/' "logs/$1.lines" > "logs/$1.said"; rm -f "logs/${1:?}.out" "logs/${1:?}.lines"
  if [ "$st" = 0 ] && diff "expected/tree-$2.txt" "logs/$1.said" > "logs/$1.diff"; then return 0; fi
  [ ! -s "logs/$1.diff" ] || head -n 12 "logs/$1.diff"
  told "$1"; fail "$1: not as expected (status $st)$(ended_so "$st")"; return 1
}
low=0 high=0
memory_now() { # one look while the machine runs: the least that was free, the most that the program had
  local f r
  f=$(free_mb); r=$(ps -o rss= -p "$1" 2> /dev/null); r=$((${r:-0} / 1024))
  if [ "$low" = 0 ] || [ "$f" -lt "$low" ]; then low=$f; fi
  [ "$r" -le "$high" ] || high=$r
}

# ---- a Linux
# linux NAME SECONDS MEM WORDS OPTION...: one start on the practice disk, session/NAME.txt, or logs/NAME.asked where there is one, typed at its prompt
linux() {
  local st name=$1 max=$2 mem=$3 words=$4 typed=session/$1.txt prompt='lisp:~$ ' t; shift 4
  case $words in *lispm.init=arbace*) prompt='user=> ' ;; esac
  [ ! -e "logs/$name.asked" ] || typed=logs/$name.asked
  echo "== $name: silent for up to $((max * slow)) seconds"
  machine practice.img "$mem" "$wide $words" -kinds -timeout "$(((max - 10) * slow))s" -session "$typed" -prompt "$prompt" "$@"
  limited "$max" "logs/$name.out" "logs/$name.err" "${start[@]}"; st=$?
  clean "$name"; told "$name"
  t=$(sed -nE 's/^vmm64: typed at \[([^] ]*).*/\1/p' "logs/$name.err"); [ -z "$t" ] || info "$name: from the program's start to the prompt: $t"
  flushed "$name" "logs/$name.err"; complains "$name" || true
  [ "$over" = 0 ] || fail "$name: its $((max * slow)) seconds are over"
  return "$st"
}
last_lines() { echo "-- the last lines of the machine"; tail -n "${2:-25}" "logs/$1.lines" | cut -c 1-300; echo; }
# leveled FILE: what was typed and answered, without the kernel's lines, and with one word for the evaluator's numbers
leveled() { sed -nE '/^(lisp:~[$]|user=>) /,$p' "$1" | grep -a -vE '^\[ *[0-9]+\.[0-9]+\] ' | sed -E 's,user/eval[0-9]*,user/evalN,'; }
differs() { # differs NAME STATUS: fail, with where the answers differ
  echo "-- where the answers differ (<: expected)"; head -n 40 "logs/$1.diff" | cut -c 1-300; last_lines "$1"; fail "$1: not as expected (status $2)$(ended_so "$2")"
}
session() { # session NAME TEXT SECONDS MEM WORDS OPTION...: linux, and its answers must be the expected ones; TEXT says what that proves
  local st name=$1 text=$2; shift 2
  linux "$name" "$@"; st=$?
  leveled "logs/$name.lines" > "logs/$name.said"
  if diff "expected/$name.txt" "logs/$name.said" > "logs/$name.diff" && [ "$st" = 0 ]; then pass "$text"; return 0; fi
  differs "$name" "$st"; return 1
}
no_socket() { # no_socket NAME: what macOS saw of the last machine's connections: none
  local wrong; wrong=$(judged "$seen" - "")
  sighted "$1" || return 1
  if [ -z "$wrong" ]; then info "$1: macOS was asked $looks times for the program's connections, and had none"; return 0; fi
  echo "$wrong"; fail "$1: the program had a connection or a socket"; return 1
}

# ---- the wall
question() { # question NAME: asked of the framework, and every word kept
  echo "== question: $1"
  limited 20 "logs/$1.out" "logs/$1.err" "$prog" -on hvf -ask "$1"; st=$?
  cat "logs/$1.out" "logs/$1.err"
}
answers() { # answers NAME: whether each of the lines that must be there is
  local l none=0
  while IFS= read -r l; do grep -qxF -e "$l" "logs/$1.out" || { echo "-- missing: $l"; none=1; }; done < "expected/$1.txt"
  # before the wall nothing may be "not permitted", or the three proofs prove nothing; behind it the ways that stay may not be
  if grep -E "^before the wall, .*not permitted|^behind the wall, this machine's port (443|53).*not permitted" "logs/$1.out"; then echo "-- above: it should not be so"; none=1; fi
  return "$none"
}
refuses() { # refuses WHAT WORDS COMMAND...: ends with 2 before there is a guest, and says WORDS
  local st what=$1 words=$2; shift 2
  limited 30 logs/refuses.out logs/refuses.err "$@"; st=$?
  if [ "$st" = 2 ] && [ ! -s logs/refuses.out ] && grep -qF -e "$words" logs/refuses.err; then echo "refused, $what: $(head -n 1 logs/refuses.err | cut -c 1-300)"; return 0; fi
  echo "NOT REFUSED as it should be, $what (status $st):"; head -n 5 logs/refuses.err | cut -c 1-300; return 1
}

main() {
  local st n need free ok wall=0
  trap '[ -z "$pid" ] || kill -9 "$pid"; echo "FAIL: fourth.sh was stopped"; exit 1' INT TERM HUP
  echo "macOS $(sw_vers -productVersion) ($(sw_vers -buildVersion)), $(uname -m), $(sysctl -n machdep.cpu.brand_string)"
  sysctl kern.hv_support hw.ncpu hw.memsize hw.pagesize
  echo "memory free or soon free: $(free_mb) MB"
  n=$(room .); need=$(size_of room)
  echo "room on this disk: ${n:-?} MB"
  cat arbace.txt
  [ -n "$n" ] || info "the room on this disk could not be read; going on"
  if [ "${n:-$need}" -lt "$need" ]; then
    fail "not enough room: this test needs $need MB more in this directory, and the disk has $n MB. Please make room and type: bash fourth.sh"; return 1
  fi

  seen=logs/seen; watch_over || return 1

  # 1. the files, the program
  echo "== the files"
  [ -s SHA256SUMS ] || { fail "the file SHA256SUMS is missing here"; return 1; }
  shasum -a 256 -c SHA256SUMS > logs/sums 2>&1; st=$?
  grep -v ': OK$' logs/sums; cut -c 1-16,65- SHA256SUMS | grep -vE ' (kernel|licences)/'
  [ "$st" = 0 ] || { fail "a file is missing or damaged; please copy the package once more and unpack it again"; return 1; }
  apple || return 1
  case $(xattr ./*) in *com.apple.quarantine*)
    fail "macOS has marked these files as downloaded and would not start the program. Please type these two lines, each with Return:"
    echo "    cd mac-fourth; xattr -dr com.apple.quarantine ."
    echo "    bash fourth.sh"
    return 1 ;;
  esac
  pass "files: all $(grep -c ': OK$' logs/sums) are as they were packed"
  echo "== signing a copy of the program with codesign"
  rm -f fourth-signed; chmod u+x fourth || { fail "chmod"; return 1; }
  if ! cp fourth fourth-signed || ! codesign --sign - --entitlements entitlements.plist --force fourth-signed; then
    fail "program: codesign could not sign it"; return 1
  fi
  listed || return 1
  pass "program: signed here; its way out is for the five names of outside.names alone"
  echo "== Arbace's disk, unpacked"
  rm -f arbace.img
  if ! gunzip -c arbace.img.gz > arbace.img || [ "$(digest arbace.img)" != "$(size_of arbace)" ]; then fail "Arbace's disk could not be unpacked, or is not the one that was packed"; return 1; fi
  echo "== the machine's disk, unpacked"
  if ! unpacked practice.img; then fail "disk: it could not be unpacked, or is not the one that was packed"; return 1; fi
  n=$(($(du -k practice.img | cut -f 1) / 1024))
  if [ "$n" -gt 2000 ]; then fail "disk: it takes $n MB here, and should take some 30"; else pass "disk: unpacked, whole; it takes $n MB here and may grow to $(($(wc -c < practice.img) / 1048576)) MB"; fi

  # 2. memory: what the program no longer does is to read all of it at the start
  echo "== the start, and how much memory"
  if tree tree-a 16 && tree tree-b 16; then
    if ! grep -qE '^[0-9a-f]{16}( [0-9a-f]{16}){3}$' logs/tree-a.seed; then fail "chance: the machine was given none"
    elif cmp -s logs/tree-a.seed logs/tree-b.seed; then fail "chance: two starts were given the same"
    else pass "chance: two starts were given 32 random bytes each, and they differ"; fi
  fi
  free=$(free_mb)
  if tree tree-most 64512; then pass "memory: 64512 MB can be given, up to the last byte; free before: $free MB, now: $(free_mb) MB"; fi
  rm -f logs/tree-a.seed logs/tree-b.seed logs/tree-most.seed
  free=$(free_mb) low=0 high=0
  if [ "$free" -lt 10240 ]; then
    fail "memory: only $free MB are free on this Mac, and the machine with 8192 MB was not started. Please close some programs and type: bash fourth.sh"
  else
    each=memory_now
    if session memory "memory: a Linux with 8192 MB starts" 120 8192 ""; then
      n=$((free - low)); [ "$n" -ge 0 ] || n=0
      info "memory: free before $free MB, at the least meanwhile $low MB; the program itself had $high MB at the most"
      if [ "$n" -gt 6000 ] && [ "$high" -gt 6000 ]; then fail "memory: that Linux took $n MB of the Mac, and should take only what it touches"; fi
    fi
    each=""
  fi

  # 3. the end by force in the middle of writing, by us; then what is there
  until=12; linux cut 120 2048 lispm.init=arbace; st=$?; until=""
  n=$(sed -nE 's/^kept ([0-9]+)$/\1/p' logs/cut.lines | tail -n 1)
  if [ "$cut" = 1 ] && [ -n "$n" ]; then
    info "cut: ended by force after $n files were flushed and named"
    sed "s/FILES/$n/" session/after.txt > logs/after.asked # nothing that SHA256SUMS holds is ever changed
    linux after 120 2048 lispm.init=arbace; st=$?
    sed -E "/^user=> /{s/\(inc $n\)/(inc FILES)/; s/\(\+ ([0-9]*) $n\)/(+ \1 FILES)/;}" logs/after.lines > logs/after.files
    leveled logs/after.files > logs/after.said
    if diff expected/after.txt logs/after.said > logs/after.diff && [ "$st" = 0 ]; then
      if closed practice.img; then pass "after: all $n files are there and whole, and the machine closed its disk"; else fail "after: the machine left its disk open"; fi
    else differs after "$st"; fi
  else last_lines cut; fail "cut: this script did not end it in the middle of writing: it ended by itself, or its time was over, after ${n:-0} files (status $st)"; fi

  # 4. the wall
  question wall-first; if [ "$st" = 0 ] && answers wall-first; then pass "wall-first: the wall goes on and holds, and a machine can be made within it"; wall=1; else fail "wall-first: status $st"; fi
  question wall; if [ "$st" = 0 ] && answers wall; then pass "wall: it goes on around a machine that is there and holds, and the machine goes on"; else fail "wall: status $st"; wall=0; fi
  # what this Mac says of more than is needed: told, and nothing rests on it
  for n in strict-files strict-services strict-starts strict; do
    question "$n"
    if [ "$st" = 0 ] && grep -qxF 'the wall is on' "logs/$n.out" && grep -qxF 'a guest within the wall: the end, x0 0x0' "logs/$n.out"; then info "$n: a machine runs within this stricter wall too"
    else info "$n: no machine within this stricter wall (status $st); nothing here needs one"; fi
  done
  for n in 9 53; do info "the wall and another machine's port $n, by the connect of a datagram's socket, nothing sent: $(sed -n "s/^behind the wall, another machine's port $n, [^:]*: //p" logs/wall.out | head -n 1)"; done
  echo "== what must be refused"
  ok=1
  refuses "no list" " without -net-names and -net-log" "$prog" -on hvf -timeout 20s $open tree || ok=0
  { cat outside.names; echo "example.com 443"; } > logs/other.names
  refuses "another list" "is not the list that this monitor was built for" "$prog" -on hvf -timeout 20s $open -net-names logs/other.names -net-log logs/refuses.log tree || ok=0
  # sandbox-exec puts a wall around it that forbids nothing; macOS lets a program have one alone, so ours can't be put on
  refuses "a wall that can't be put on" ": the wall can't be put on" sandbox-exec -p '(version 1)(allow default)' "$prog" -on hvf -timeout 20s $open -net-names outside.names -net-log logs/refuses.log tree || ok=0
  if [ "$ok" = 1 ]; then pass "refused: the way out without a list, with another, and without the wall"
  elif offline > logs/offline; then fail "refused: this Mac has lost its network meanwhile, and without a server for names the last of these starts ends before it comes to the wall. Connect it, and type: bash fourth.sh"; wall=0
  else fail "refused: see above"; wall=0; fi

  # 5. a whole Linux within the wall, with nothing let out
  if [ "$wall" = 1 ]; then
    new_watch; each=see
    session console "console: within the wall bash and git work, curl reaches the invented outside, and what must be refused is" 180 2048 "" -net inside -net-log logs/console.log; st=$?
    cut -f 2-4 logs/console.log | grep -a 'refused: ' | sort -u > logs/console.refused
    if [ "$st" = 0 ]; then
      if diff expected/refused.txt logs/console.refused > logs/refused.diff; then pass "log: the program refused what it should, by its own word: $(wc -l < logs/console.refused | tr -d ' ') lines"
      else head -n 20 logs/refused.diff; fail "log: the program's own word on what was refused is another"; fi
    fi
    no_socket console
    new_watch
    linux first 240 2048 lispm.init=arbace -net inside; st=$?
    if [ "$st" = 0 ] && grep -a -qx '\[13 \[\]\]' logs/first.lines; then pass "first: Arbace is the first program, and all 13 statements on who may do what hold"
    else grep -a -E '^NOT (REFUSED|TRIED)|^false$|^\[[0-9]+ \[' logs/first.lines | cut -c 1-300; last_lines first; fail "first: not all 13 statements hold (status $st)$(ended_so "$st")"; fi
    no_socket first
    each=""
  else info "the machine within the wall is left out"; fi

  echo "== all in all"
  printf '%s' "$summary"
  if [ "$bad" = 0 ]; then rm -f practice.img; if mark > passed.new && mv passed.new passed; then echo "PASS: the whole test"; else bad=1; echo "FAIL: the whole test: all its parts passed, but the file \"passed\" could not be written, and without it claude.sh does not start. Is there room on the disk?"; fi; else echo "FAIL: the whole test"; fi
  return "$bad"
}

# Nothing is connected to. But one test starts the way out where no wall can be put on, and the program wants to know a server for names before it comes to the wall
while why=$(offline); do
  echo "$why"
  echo "fourth.sh makes no connection, but one of its tests has to know such a server. Nothing was tried yet."
  [ -t 0 ] || exit 1
  printf '%s' "Connect the Mac and press Return, or type anything else to stop: "; IFS= read -r got || got=stop
  [ -z "$got" ] || exit 1
done

mkdir -p logs || exit 1
rm -f passed practice.img practice.img.part.*
[ ! -e passed ] || { echo "The file \"passed\" of an earlier start can't be deleted, and would stand for this one. Nothing was tried."; exit 1; }
# the one place where this script names the way out: three starts that must each be refused before there is a guest, and whose guest would ask for nothing
open="-net outside"
# what an earlier start has learned stays
if [ -e fourth.txt ]; then n=1; while [ -e "fourth-$n.txt" ]; do n=$((n + 1)); done; mv fourth.txt "fourth-$n.txt" || { echo "The report of last time can't be renamed, and would be written over. Nothing was tried."; exit 1; }; fi
rm -f logs/*
# the Mac stays awake until this script is gone, however it goes (-w)
awake=""
if command -v caffeinate > /dev/null; then caffeinate -i -w $$ 9>&- & awake=$!; fi
main 2>&1 | (trap '' INT TERM HUP; tee fourth.txt)
st=${PIPESTATUS[0]}
[ -z "$awake" ] || { kill "$awake"; wait "$awake"; } 2> /dev/null
echo
# whether the test has passed and whether its report may be sent are two things
if lookover fourth.txt; then echo "Please paste or send the whole file fourth.txt from the directory mac-fourth. It was looked over: no name of yours or of this Mac, and no address."; fi
[ "$st" != 0 ] || echo "All has passed: when you like, type  bash claude.sh"
exit "$st"
