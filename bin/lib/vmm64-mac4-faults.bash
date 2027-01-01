# vmm64-mac4-faults.bash: `bin/vmm64-mac4 --faults DIR [WORD]`, loaded by it: both scripts of the package, as they are in this checkout, with a stand-in for the program that answers at once, with words made up
# here (words); whole, then with one thing gone wrong at a time. No guest, no connection. WORD: only the faults whose names have it.
d=$(cd "$2" && pwd); word=${3:-} r="$d/the faults" n=0
sleep 77777 & by=$! # somebody else's program, which nobody may end
trap 'st=$?; kill "$by"; [ "$st" != 0 ] || rm -rf "${d:?}/the faults"' EXIT # (after a failure all is left as it was, to be looked at)
p=$r/$name mine=$r/home/claude-machine
wants() { [[ "$1" == *"$word"* ]]; }

words() { # words DIR: what a machine for which all goes well says, and the program's log of it; one start a file
  local f=$1/fourth c=$1/claude w x t n=2.1.400; t=$(printf '\t'); mkdir -p "$f" "$c"
  for w in wall-first wall strict-files strict-services strict-starts strict console memory cut after first; do : > "$f/$w.out"; : > "$f/$w.err"; done
  for w in wall-first wall strict-files strict-services strict-starts strict; do
    { printf 'before the wall, %s: <nil>\n' "to take a port of this machine" "to start a program" "this machine's port 53, a datagram's"; echo "before the wall, this machine's port 443: connection refused"
      sed 1q "$p/expected/wall.txt"; printf 'behind the wall, %s: operation not permitted\n' "to take a port of this machine" "to start a program" "another machine's port 9, by a datagram's socket, nothing sent"
      echo "behind the wall, this machine's port 443: connection refused"; echo "behind the wall, this machine's port 53: connection refused"; sed 1d "$p/expected/wall.txt"; } > "$f/$w.out"
  done
  cp "$p/expected/console.txt" "$f/console.out"; cp "$p/expected/memory.txt" "$f/memory.out"
  sed "s/^/2026-12-31 08:00:00$t/; s/\$/${t}0${t}0/" "$p/expected/refused.txt" > "$f/console.log"
  for ((x = 1; x <= 12; x++)); do echo "kept $x"; done > "$f/cut.out"; sed 's/FILES/12/; s,user/body$,user/body,' "$p/expected/after.txt" > "$f/after.out"
  printf 'user=> [(count @all) (vec (remove second @all))]\n[13 []]\nuser=> (halt)\ninit: the end\n' > "$f/first.out"
  printf '#!/bin/bash\n# made up \033[2J\033[8m and hidden\necho installed\n' > "$1/install.sh"; x=$(sha256sum "$1/install.sh" | cut -d' ' -f1)
  { echo "small file: status 0, 1 of it as expected"; for w in "a sixth name: status 6" "port 80: status 7" "a bare address: status 7" "the gateway: status 7" "a cloud's own address: status 7" "another name in the greeting: status 35" "plain text on port 443: status 56"; do echo "$w"; done
    echo "installer: status 0, 3 lines, $(wc -c < "$1/install.sh") bytes, sha256 $x"; echo "version: $n"; echo "size: 340000000 bytes"; echo "-----installer begins-----"; base64 "$1/install.sh"; echo "-----installer ends-----"; } > "$c/reach.out"
  printf 'the same text\ninstaller: status 0\nversion: %s\nthe program is the one of the list\n%s (Claude Code)\nit starts: status 0\n' "$n" "$n" > "$c/install.out"
  : > "$c/reach.err"; : > "$c/install.err"
  line() { printf '2026-12-31 08:00:00\t%s\t%s\t%s\t%s\t%s\n' "$@"; }
  passes() { line "$1" 192.0.2.21:443 begins 0 0; line "$1" 192.0.2.21:443 "${4:-ended}" "$2" "$3"; }
  { passes downloads.claude.ai 900 6000; line example.com - "refused: a name that is not on the list" 0 0; for w in 192.0.2.21:80 192.0.2.77:443 10.0.2.2:443 169.254.169.254:80; do line - "$w" "refused: a place that is not on the list" 0 0; done
    passes downloads.claude.ai 0 0 "stopped: it names example.com, which the list doesn't have for this address"; passes downloads.claude.ai 0 0 "stopped: what the guest says first is not TLS"; passes claude.ai 900 5000; } > "$c/reach.run"
  { passes downloads.claude.ai 900 340000000; passes claude.ai 900 5000; } > "$c/install.run"; passes api.anthropic.com 5000 4000000 > "$c/person.run"
}
fresh() { # the package with small things in the place of its largest, and the program's stand-in
  rm -rf "${d:?}/the faults"; mkdir "$r" "$r/home"; stubs "$r/bin"; tar -xf "$d/$name.tar" -C "$r" --exclude=arbace.img.gz --exclude=claude.gz --exclude=Image; : > "$p/Image"
  cp -r "$at/mac4/"{fourth.sh,claude.sh,words.sh,README.txt,session,expected} "$p/"; printf "nameserver 192.168.1.1\n" > "$r/resolv"
  # other tools than GNU's, where busybox is there: they are as strict as BSD's in some things
  if command -v busybox > "$r/left"; then for c in sed grep awk cut tr tail head diff df du od; do stub "$r/bin" "$c" "exec busybox $c \"\$@\""; done; fi
  echo "a small disk" > "$r/arbace.img"; gzip -n -c "$r/arbace.img" > "$p/arbace.img.gz"; printf 'arbace %s\nroom 100\n' "$(sha256sum "$r/arbace.img" | cut -d' ' -f1)" > "$p/sizes.txt"
  head -c 65536 /dev/zero | tr '\0' '\1' > "$r/piece"; gzip -n -c "$r/piece" > "$p/claude.gz"; printf 'blocks 2\nsha256 %s\n1 1\n' "$(sha256sum "$r/piece" | cut -d' ' -f1)" > "$r/lines"
  { echo "list $(sha256sum < "$r/lines" | cut -d' ' -f1)"; cat "$r/lines"; } > "$p/claude.list"
  rm -rf "${d:?}/the faults/played"; words "$r/played"; : > "$r/played/asked"
  cat > "$p/fourth" <<'S'
#!/bin/bash
all=" $* " n="" log="" names=""; while [ $# -gt 1 ]; do case $1 in -ask) n=$2 ;; -session) n=${2##*/}; n=${n%.*} ;; -net-log) log=$2 ;; -net-names) names=$2 ;; -net) mode=$2 ;; -mem) mem=$2 ;; -disk-file) disk=$2 ;; esac; shift; done
echo "$all" >> "$PLAYED/asked"
[ -z "${NOPERMISSION:-}" ] || case $all in *" -on hvf "*) echo "vmm64: hv_vm_create: HV_DENIED (0xfae94007)" >&2; exit 2 ;; esac
case $all in *" -outside-list "*) echo "vmm64: the real outside, for the list of SHA-256 ${LISTED:-$(sha256sum < outside.names | cut -c1-64)} alone"; exit ;; esac
if [ -z "$n" ] && [[ "$all" == *" -tty "* ]]; then n=person; fi
if [ -z "$n" ]; then
  case $all in
    *" -net "*) [ -n "$names" ] || { echo "vmm64: -net $mode without -net-names and -net-log" >&2; exit 2; }
      cmp -s "$names" outside.names || { echo "vmm64: -net-names: $names is not the list that this monitor was built for" >&2; exit 2; }
      [ "${VMM64_WALL:-}" != refuses ] || [ -n "${TWOWALLS:-}" ] || { echo "vmm64: -net $mode: the wall can't be put on: Operation not permitted" >&2; exit 2; }; echo running; exit ;;
  esac
  [ "$mem" != "${NOMEM:-}" ] || { echo "vmm64: hv_vm_map: HV_BAD_ARGUMENT (0xfae94003)" >&2; exit 2; }
  seed=$(od -An -tx8 -N32 /dev/urandom | tr -s ' \n' ' ' | sed 's/^ //; s/ $//'); [ -z "${SEED:-}" ] || seed=$SEED
  sed "s/SEED/$seed/" "expected/tree-$mem.txt"; exit
fi
[ "$n" != "${HANG:-}" ] || exec sleep 1000
[ "$n" != after ] || sha256sum --quiet -c SHA256SUMS > logs/changed 2>&1 || exit 7 # a stop at this moment must leave a package that can start again
from=$PLAYED/fourth; [ -e "$from/$n.out" ] || from=$PLAYED/claude
if [ "$n" = person ]; then
  [ ! -s "$from/$n.run" ] || cat "$from/$n.run" >> "$log"; printf 'user=> '; l=$(head -c 6); printf '%s\r\n' "$l"; [ -z "${LSOF:-}" ] || sleep 5; echo "vmm64: SYSTEM_OFF; pc 0x0" >&2; [ ! -s "$from/person.err" ] || cat "$from/person.err" >&2; exit "${LEFT:-0}"
fi
case $n in console) [ -z "$log" ] || cat "$from/console.log" >> "$log" ;; reach | install) sleep 0.5; cat "$from/$n.run" >> "$log" ;; esac
cat "$from/$n.out"; cat "$from/$n.err" >&2
[ "$n" != after ] || [ -z "${OPEN:-}" ] || printf '\4' | dd of="$disk" bs=1 seek=1120 conv=notrunc 2> /dev/null
case $n in cut) [ -n "${EARLY:-}" ] || exec sleep 1000; exit 1 ;; console | memory | first | reach | install) sleep 0.6 ;; esac
case ${ENDED:-} in "$n":*) exit "${ENDED#*:}" ;; esac # NAME:STATUS
[ "$n" != "${KILLED:-}" ] || kill -9 $$
S
  sums "$p"; put=(X=1); s=$p/fourth.txt
}
run() { env PATH="$r/bin:$PATH" HOME="$r/home" PLAYED="$r/played" FOURTH_RESOLV="$r/resolv" SEATED=90 "${put[@]}" "$@"; } # with what is put in
ours() { # the programs that are at work in the package played here, by their directory: somebody else may play one of their own beside this, or have the same words in a command
  local q at_; for q in /proc/[0-9]*; do at_=$(readlink "$q/cwd" 2> /dev/null) || continue; case $at_/ in "$r"/* | "$r (deleted)/") echo "${q#/proc/}" ;; esac; done
}
alone() { local i l; for ((i = 0; i < 300; i++)); do l=$(ours); [ -n "$l" ] || return 0; sleep 0.1; done; die "$1: a program was left behind: $(ps -o pid=,args= -p "$(echo $l | tr ' ' ,)" | cut -c 1-200)"; }
without_lsof() { local c; rm "${r:?}/bin/lsof"; for c in /usr/local/bin/* /usr/bin/* /usr/sbin/* /bin/* /sbin/*; do [ "${c##*/}" = lsof ] || [ -e "$r/bin/${c##*/}" ] || ln -s "$c" "$r/bin/${c##*/}" 2> /dev/null || true; done; } # every command of this host but that one
told() { n=$((n + 1)); echo "told: $1"; }
play() { # play WHAT WANT: fourth.sh; WANT, an ERE, must stand in fourth.txt, the end be FAIL and nothing say that it passed; "": all must pass
  local st=0
  (cd "$r" && run bash "$name/fourth.sh") > "$r/screen" 2>&1 || st=$?
  alone "$1"
  if [ -z "$2" ]; then [ "$st" = 0 ] && grep -q '^PASS: the whole test$' "$s" && [ -s "$p/passed" ] && [ ! -e "$p/practice.img" ] || die "$1: $s"
  else [ "$st" != 0 ] && grep -qE -e "$2" "$s" && ! grep -q '^PASS: the whole test' "$s" && [ ! -e "$p/passed" ] || die "$1 isn't told: $s"; fi
  told "$1"
}
# one WHAT WANT VARIABLE DO [none SAID | sent]: none: it stops before it has tried anything, and says SAID; sent: all is well and has passed, but the report may not be sent
one() {
  wants "$1" || return 0
  fresh; [ -z "$3" ] || put=("$3"); [ -z "${4:-}" ] || eval "$4"; sums "$p"
  if [ -z "${5:-}" ]; then play "$1" "$2"; return; fi
  local st=0; (cd "$r" && run bash "$name/fourth.sh") > "$r/screen" 2>&1 < /dev/null || st=$?
  if [ "$5" = sent ]; then [ "$st" = 0 ] && [ -s "$p/passed" ]; else [ "$st" != 0 ] && [ ! -e "$p/passed" ]; fi || die "$1: status $st: $r/screen"
  alone "$1"; grep -qE -e "${6:-$2}" "$r/screen" && ! grep -q 'Please paste or send' "$r/screen" || die "$1 isn't told: $r/screen"
  [ "$5" = sent ] || { [ ! -e "$s" ] && [ ! -s "$r/played/asked" ]; } || die "$1: something was tried"
  told "$1"
}

if wants "nothing wrong"; then fresh; play "nothing wrong: PASS" ""; ! grep -q '[0-9a-f]\{16\} [0-9a-f]\{16\} [0-9a-f]\{16\}' "$s" || die "a seed is told"; ! grep -rqE '^seed [0-9a-f]{16}' "$p/logs" "$s" || die "a seed is kept"
  grep -q -e ' -net-names ' "$r/played/asked" || die "the refusals weren't tried"; fi
if wants "a wrong sum"; then fresh; echo x >> "$p/claude.cpio"; play "a wrong sum" '^FAIL: a file is missing or damaged'; ! grep -q '^== signing' "$s" || die "goes on after a wrong sum"; fi
if wants "a missing file"; then fresh; rm "${p:?}/session/console.txt"; play "a missing file" '^FAIL: a file is missing or damaged'; fi
if wants "a broken download"; then # the package cut off in its middle: what tar leaves of it, when it leaves the scripts
  fresh; rm -rf "${p:?}"; head -c $(($(stat -c %s "$d/$name.tar") / 2)) "$d/$name.tar" > "$r/half.tar"; ! tar -xf "$r/half.tar" -C "$r" 2> "$r/tar.log" || die "half a package is unpacked without a word"
  rm "${r:?}/half.tar"; if [ -e "$p/fourth.sh" ]; then play "a broken download" '^FAIL: a file is missing or damaged|SHA256SUMS is missing|No such file'; else told "a broken download: tar itself, and the script isn't there"; fi
fi
one "Arbace's disk isn't the packed one" "^FAIL: Arbace's disk could not be unpacked" "" 'printf "arbace 0\nroom 100\n" > "$p/sizes.txt"'
one "a disk whose pieces aren't whole" '^FAIL: disk: it could not be unpacked' "" 'gzip -n -c "$r/arbace.img" > "$p/claude.gz"'
one "no room" '^FAIL: not enough room: this test needs 100 MB more .* the disk has 87 MB' "" 'stub "$r/bin" df "echo \"Filesystem 1024-blocks Used Available Capacity Mounted on\"; echo \"/dev/disk3s5 971350180 900000000 90000 99% /System/Volumes/Data\""'
one "marked as downloaded" '^FAIL: macOS has marked' "" 'stub "$r/bin" xattr "echo \"./fourth: com.apple.quarantine\""'
one "a program that can't be signed" '^FAIL: program: codesign could not' NOSIGN=1
one "a program for another list" '^FAIL: the program is for another list' LISTED=0
one "a sixth name in the list" '^FAIL: outside.names is not the five names' "" 'echo "example.com 443" >> "$p/outside.names"'
one "a Mac without the framework's permission" '^vmm64: hv_vm_create: HV_DENIED' NOPERMISSION=1
one "two starts with the same chance" '^FAIL: chance: two starts were given the same' "SEED=00000000000000aa 00000000000000bb 00000000000000cc 00000000000000dd"
one "no chance" '^FAIL: chance: the machine was given none' SEED=none 'sed -i "s/^seed .*/seed none/" "$p"/expected/tree-*.txt; sed -i "s/\[0-9a-f \]/[0-9a-z ]/; s/seed SEED/seed none/" "$p/fourth.sh"'
one "a Mac that doesn't give 64512 MB" '^FAIL: tree-most: not as expected' NOMEM=64512
one "little free memory" '^FAIL: memory: only [0-9]+ MB are free' FREE=400000
for q in wall-first wall; do
  one "$q: it can't be put on" "^FAIL: $q: status" "" "sed -i \"s/^the wall is on\$/the wall can't be put on: Operation not permitted/\" \"\$r/played/fourth/$q.out\""
  one "$q: it doesn't hold" "^FAIL: $q: status" "" "sed -i \"s/^the wall holds: .*/the wall doesn't hold: to start a program: <nil>/\" \"\$r/played/fourth/$q.out\""
  one "$q: the framework doesn't go on within it" "^-- missing: a guest within the wall" "" "sed -i 's/^a guest within the wall: .*/a guest within the wall: hv_vcpu_run: HV_ERROR/' \"\$r/played/fourth/$q.out\""
done
one "wall: not permitted before it is on" '^-- above: it should not be so' "" 'sed -i "s/^\(before the wall, to start a program\): .*/\1: operation not permitted/" "$r/played/fourth/wall.out"'
one "wall: port 443 not permitted behind it" '^-- above: it should not be so' "" 'sed -i "s/^\(behind the wall, this machine.s port 443\): .*/\1: operation not permitted/" "$r/played/fourth/wall.out"'
if wants "a stricter wall within which nothing runs"; then # told, and no failure
  fresh; sed -i 's/^the wall is on$/the wall can'"'"'t be put on: no such rule/' "$r/played/fourth/strict.out"; sed -i 's/^\(behind the wall, another machine.s port 9, .*\): .*/\1: <nil>/' "$r/played/fourth/wall.out"
  play "a stricter wall within which nothing runs: PASS" ""; grep -q '^INFO: strict: no machine within' "$s" && grep -q '^INFO: strict-files: a machine runs' "$s" && grep -q "^INFO: the wall and another machine's port 9, .*: <nil>\$" "$s" || die "the stricter walls aren't told: $s"
fi
one "no network" '' "" ': > "$r/resolv"' none 'This Mac knows no server for names: it is not connected'
one "servers for names by IPv6 alone" '' "" 'printf "nameserver fd00::1\nnameserver fe80::1%%en0\n" > "$r/resolv"' none 'only by addresses of the newer kind'
one "the network lost meanwhile" '^FAIL: refused: this Mac has lost its network' "" 'stub "$r/bin" sandbox-exec ": > \"\$FOURTH_RESOLV\"; echo \"vmm64: -net outside: resolv.conf names no server that is reached by IPv4\" >&2; exit 2"'
one "lsof isn't there" '^FAIL: lsof: it is not there' "" 'without_lsof; put=("PATH=$r/bin")'
one "lsof fails" '^FAIL: lsof: it does not find a socket that is there' BLIND=0
one "lsof never names anything" '^FAIL: lsof: it does not find a socket that is there' "" 'stub "$r/bin" lsof :'
one "lsof fails in the middle" '^FAIL: console: lsof did not answer' BLIND=3
one "a name of this Mac in the report" "PLEASE DON'T SEND fourth.txt" "" 'echo "vmm64: open /x/adalovelace/y" >> "$r/played/fourth/console.err"' sent
one "the Mac's own name in the report" "PLEASE DON'T SEND fourth.txt" "" 'echo "vmm64: on Adas-MacBook.local" >> "$r/played/fourth/console.err"' sent
one "the same in small letters" "PLEASE DON'T SEND fourth.txt" "" 'echo "vmm64: on adas-macbook.local" >> "$r/played/fourth/console.err"' sent
one "a first name alone in the report" "PLEASE DON'T SEND fourth.txt" "" 'echo "vmm64: for Ada" >> "$r/played/fourth/console.err"' sent
one "a short address of IPv6 in the report" "PLEASE DON'T SEND fourth.txt" "" 'echo "vmm64: to fe80::1" >> "$r/played/fourth/console.err"' sent
one "another disk's place in the report" "PLEASE DON'T SEND fourth.txt" "" 'echo "vmm64: open /Volumes/x" >> "$r/played/fourth/console.err"' sent
if wants "a person called Max"; then # on an Apple M2 Max: no false alarm, in either report
  fresh; stub "$r/bin" id 'case $1 in -un) echo max;; -F) echo Max;; *) exit 1;; esac'; stub "$r/bin" scutil 'echo M2'; play "a person called Max: PASS" ""; grep -q 'Please paste or send' "$r/screen" || die "a false alarm: $r/screen"
fi
one "an address in the report" "PLEASE DON'T SEND fourth.txt" "" 'echo "vmm64: to 93.184.216.34" >> "$r/played/fourth/console.err"' sent
one "a start without a wall isn't refused" '^FAIL: refused: see above' TWOWALLS=1
one "a wrong answer" '^FAIL: console: not as expected' "" 'sed -i "s/^42\$/43/" "$p/expected/console.txt"'
one "a refusal that isn't in the log" '^FAIL: log: ' "" 'sed -i "/169\.254/d" "$r/played/fourth/console.log"'
one "a connection within the wall" '^FAIL: console: the program had a connection' 'LSOF=PTCP\nn10.0.0.2:5000->93.184.216.34:443\nTST=ESTABLISHED\n'
one "a statement that doesn't hold" '^FAIL: first: not all 13 statements hold' "" 'sed -i "s/^\[13 \[\]\]/[13 [\"nor a future'"'"'s\"]]/" "$r/played/fourth/first.out"'
one "a processor that did not come back" '^FAIL: memory: not as expected \(status 6\) \(the machine itself ended well, but one of its processors did not come back' "ENDED=memory:6" 'echo "vmm64: the disk'"'"'s longest flush: 12ms" >> "$r/played/fourth/memory.err"'
if wants "a processor that did not come back"; then grep -qx 'INFO: memory: the longest writing to the disk: 12ms' "$s" || die "the longest flush isn't told: $s"; fi
one "the kernel complains" '^FAIL: memory: the kernel complains' "" 'sed -i "1i [   20.000000] BUG: scheduling while atomic: init/1" "$r/played/fourth/memory.out"'
one "a step over its time" '^FAIL: console: its 3 seconds are over' HANG=console 'sed -i "s/ 180 2048/ 3 2048/; s/(max - 10)/(max - 1)/" "$p/fourth.sh"'
one "ended by force, not by us" 'was ended by force \(signal 9\), and not by this script' KILLED=console
one "an end before the cut" '^FAIL: cut: this script did not end it' EARLY=1
one "a file that isn't whole after the cut" '^FAIL: after: not as expected' "" 'sed -i "s/^true/false/" "$r/played/fourth/after.out"'
one "all passed, and its mark can't be written" '^FAIL: the whole test: all its parts passed, but the file' "" 'stub "$r/bin" mv "case \" \$* \" in *\" passed.new \"*) exit 1;; esac; exec /bin/mv \"\$@\""'
one "a disk left open" '^FAIL: after: the machine left its disk open' OPEN=1
if wants "stopped"; then for w in INT HUP; do # to the whole group, as a terminal sends it; then a new start in the same directory
  fresh; put=(HANG=after); (cd "$r" && run python3 -I -c "import os, signal; os.setsid(); signal.signal(signal.SIGINT, signal.SIG_DFL); os.execvp(\"bash\", [\"bash\", \"$name/fourth.sh\"])") > "$r/screen" 2>&1 & g=$!
  for ((i = 0; i < 600; i++)); do ! grep -q '^== after' "$s" 2> /dev/null || break; sleep 0.1; done; sleep 1
  g=""; for i in $(ours); do [ "$(tr '\0' ' ' < "/proc/$i/cmdline")" != "bash fourth.sh " ] || [ "$(ps -o pgid= -p "$i" | tr -d ' ')" != "$i" ] || g=$i; done # the one that leads a group of its own
  [ -n "$g" ] || die "stopped by $w: it isn't there"; kill "-$w" -- "-$g"; alone "stopped by $w"; [ ! -e "$p/passed" ] || die "stopped by $w: passed"
  [ "$w" = HUP ] || grep -q '^FAIL: fourth.sh was stopped' "$s" || die "stopped by $w: not said"
  put=(X=1); play "stopped by $w, and started again: PASS" ""; [ -e "$p/fourth-1.txt" ] || die "the first start's words are gone"
done; fi

# ---- claude.sh
ready() { fresh; [ -z "${1:-}" ] || eval "$1"; sums "$p"; (cd "$r" && run bash "$name/fourth.sh") > "$r/screen" 2>&1 || die "not ready: $s"; : > "$r/played/asked"; } # fourth.sh has passed
sat() { (cd "$r" && run bash -c "$(declare -f seated); seated \"\$@\"" seated "$r/screen" "$@" -- bash "$name/claude.sh" "${how[@]}"); } # a person at it: WANT=KEYS...
opened() { grep -v -e ' tree $' "$r/played/asked" | grep -q -e ' -net-names '; } # whether the way out was opened
how=() yes="$stops=yes\\r" go="$stops=install\\r" halt="user=> =(halt)\\r"
claude() { # claude WHAT WANT TURNS...: it must end badly, WANT stand on the screen, and no prompt come
  local st=0 what=$1 want=$2; shift 2
  sat "$@" || st=$?
  alone "$what"; [ "$st" != 0 ] && [ "$st" != 99 ] && grep -a -qE -e "$want" "$r/screen" && ! grep -a -q '^user=> ' "$r/screen" || die "$what isn't told (status $st): $r/screen"
  told "$what"
}
if wants "claude: whole"; then
  ready; sat "$yes" "$go" "$halt" || die "claude.sh: $r/screen"; [ "$(grep -c '^PASS: ' "$p/claude.txt")" = 3 ] || die "claude.sh: $p/claude.txt"
  ! grep -qE '[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+|example|halt' "$p/claude.txt" || die "claude.txt has an address, or what was typed"
  [ "$(stat -c %a "$mine" "$mine/claude.img" "$mine/net.log" "$p/claude.txt" | tr '\n' ' ')" = "700 600 600 600 " ] || die "others can read it"
  ! grep -qF -e / -e adalovelace <(grep disk-unpack "$p/claude.txt") && ! grep -qF -e "$r" -e adalovelace -e Adas "$p/claude.txt" || die "claude.txt has a place or a name"
  told "claude: whole, and its report has no address, no name and no place"
  ! grep -q "$(printf '\033')\[2J" "$r/screen" && grep -qF '^[[2J' "$r/screen" || die "the installer's text moves the cursor"; grep -q 'keeps your conversations' "$r/screen" || die "what lies where isn't said"; told "claude: a text that would hide itself is shown"
  # the second start: the same disk, no installer; and what only looks like a no
  echo mine >> "$mine/claude.img"; a=$(sha256sum "$mine/claude.img"); sat "$yes" "$halt" || die "the second start: $r/screen"
  [ "$a" = "$(sha256sum "$mine/claude.img")" ] || die "the disk is another after the second start"; [ -e "$p/claude-1.txt" ] || die "the first report is gone"; told "claude: the second start keeps the disk and installs nothing"
  (cd "$r" && run bash "$name/fourth.sh") > "$r/screen" 2>&1; [ "$a" = "$(sha256sum "$mine/claude.img")" ] || die "fourth.sh has touched the disk"; told "claude: fourth.sh doesn't touch the person's disk"
  how=(delete); sat "$stops=no\\r" || true; [ -e "$mine/claude.img" ] || die "deleted at a no"; sat "$stops=delete\\r" || die "delete: $r/screen"; [ ! -e "$mine" ] || die "not deleted: $(ls "$mine")"; how=(); told "claude: deleted at the word alone"
fi
if wants "claude: before"; then
  fresh; claude "claude: before fourth.sh has passed" 'First type  bash fourth.sh'; ! opened || die "opened"
  ready; echo "# x" >> "$p/words.sh"; claude "claude: a file changed since" 'missing or changed'
  ready; echo "# x" >> "$p/words.sh"; sums "$p"; claude "claude: other files with sums of their own" 'Something is another than when'
  ready; echo x >> "$p/fourth-signed"; claude "claude: another program" 'Something is another than when'
  ready; put=(MACOS=26.8); claude "claude: another macOS" 'Something is another than when'
  ready; put=(MAC=2); claude "claude: another Mac" 'Something is another than when'
  ready; put=(FREE=1); claude "claude: little memory" 'MB of memory are free'; ! opened || die "opened"
  ready; sat "$stops=no\\r" || true; grep -q 'Nothing was opened' "$r/screen" && [ ! -e "$mine" ] && ! opened || die "opened at a no"; told "claude: no is no"
  ready; sat "$stops=\\r" || true; grep -q 'Nothing was opened' "$r/screen" && ! opened || die "opened at nothing"; told "claude: nothing typed is no"
  ready; mkdir "$mine"; (exec -a "bash claude.sh" python3 -I -c "import time; time.sleep(60)") & g=$!; echo "$g" > "$mine/running"; claude "claude: a second one beside it" 'running already'; kill "$g"; ! opened || die "opened"
fi
if wants "claude: reach"; then
  ready 'sed -i "s/^small file: status 0, 1/small file: status 6, 0/" "$r/played/claude/reach.out"'; claude "claude: reach: no small file" '^FAIL: reach: the small file did not come' "$yes"
  while IFS='|' read -r w what; do # each of the seven lines alone
    ready 'sed -i "/$w/d" "$r/played/claude/reach.run"'; [ "$(grep -c . "$r/played/claude/reach.run")" = 12 ] || die "not one line: $w"
    claude "claude: reach: not refused by the log: $what" "^FAIL: NOT refused as it should be: $what;.?\$" "$yes"
  done <<'T'
example\.com	-	|a sixth name
192\.0\.2\.21:80	|port 80
192\.0\.2\.77:443	|a bare address
10\.0\.2\.2:443	|the gateway
169\.254\.169\.254:80	|a cloud's own address
stopped: it names example|another name in the greeting
stopped: what the guest says first|plain text on port 443
T
  ready 'printf "2026-12-31 08:00:00\tdownloads.claude.ai\t192.0.2.21:80\tbegins\t0\t0\n" >> "$r/played/claude/reach.run"'; claude "claude: reach: port 80 let through" '^FAIL: NOT refused as it should be: a connection to another port' "$yes"
  ready 'printf "2026-12-31 08:00:00\texample.com\t192.0.2.77:443\tended\t1\t1\n" >> "$r/played/claude/reach.run"'; claude "claude: reach: another name let through" '^FAIL: NOT refused as it should be: a connection to another port or another name' "$yes"
  ready 'sed -i "s/^small file: status 0, 1/small file: status 22, 0/" "$r/played/claude/reach.out"'; claude "claude: reach: the small file is taken away" '^FAIL: reach: downloads.claude.ai was reached, and does not have' "$yes"
  ready 'sed -i "/^IyEv/d" "$r/played/claude/reach.out"'; claude "claude: reach: half an installer" "^FAIL: the installer's text did not come whole" "$yes"
  ready 'sed -i "s/^the gateway: status .*/the gateway: status 0/" "$r/played/claude/reach.out"'; claude "claude: reach: not refused by the machine's word" '^FAIL: NOT refused' "$yes"
fi
if wants "claude: macOS sees"; then
  ready; put=('LSOF=PTCP\nn*:8080\nTST=LISTEN\n'); claude "claude: macOS sees that it listens" 'it listens' "$yes"
  ready; put=('LSOF=PTCP\nn10.0.0.2:5000->93.184.216.34:80\nTST=ESTABLISHED\n'); claude "claude: macOS sees another port" 'a place that the log does not have, port 80' "$yes"
  ready; put=('LSOF=PTCP\nn10.0.0.2:5000->93.184.216.34:443\nTST=ESTABLISHED\n'); claude "claude: macOS sees a place without a line" 'a place that the log does not have, port 443' "$yes"
  ready; put=('LSOF=PTCP\nn[fd00::2]:5000->[2606:4700::1]:443\nTST=ESTABLISHED\n'); claude "claude: macOS sees one of IPv6" 'a place that the log does not have, port 443' "$yes"
fi
if wants "claude: lsof"; then
  ready; without_lsof; put=("PATH=$r/bin"); claude "claude: lsof isn't there" 'lsof is not there'; ! opened || die "opened"
  ready; put=(BLIND=0); claude "claude: lsof fails" '^FAIL: lsof: it does not find' "$yes"; ! opened || die "opened"
  ready; : > "$r/bin/lsof.looks"; put=(BLIND=3); claude "claude: lsof fails in reach" '^FAIL: reach: lsof did not answer' "$yes"
  ready 'sed -i "s/reach | install) sleep 0.6/reach | install) sleep 1/" "$p/fourth"'; : > "$r/bin/lsof.looks"
  sat "$yes" "$stops=\\r" || true; w=$(wc -l < "$r/bin/lsof.looks"); put=("BLIND=$((w + 3))"); claude "claude: lsof fails in install" '^FAIL: install: lsof did not answer' "$yes" "$go"
  ready 'stub "$r/bin" lsof "$(sed 1d "$r/bin/lsof" | sed "s/^if .*LSOF.*/[ -n x ] || :/")"'; claude "claude: lsof never names the program's own" '^FAIL: install: 340 MB went .* macOS named none' "$yes" "$go"
  ready; sat "$yes" "$go" "$halt" || die "not ready: $r/screen"; : > "$r/bin/lsof.looks"; put=(BLIND=5); w=0; sat "$yes" "user=> =" || w=$?
  alone "person"; [ "$w" = 1 ] && grep -q '^FAIL: person: the program was ended by this script' "$p/claude.txt" && grep -q '^FAIL: person: lsof did not answer' "$p/claude.txt" || die "lsof fails in the person's session (status $w): $r/screen"; told "claude: lsof fails in the person's session"
fi
if wants "claude: a processor"; then # its line is the eighth; what is no trouble stays out behind the sixth
  ready '{ for i in 2 3 4 5 6 7; do echo "vmm64: line $i"; done; echo "vmm64: the disk'"'"'s longest flush: 12ms"; echo "vmm64: at the end: the processors [1] didn'"'"'t come back"; } > "$r/played/claude/person.err"'
  put=(LEFT=6); sat "$yes" "$go" "$halt" || true; alone "claude: a processor"
  grep -q "^INFO: the program's status was 6 (the machine itself ended well, but one of its processors did not come back" "$p/claude.txt" && grep -qx 'INFO: person: the longest writing to the disk: 12ms' "$p/claude.txt" \
    && grep -qF "vmm64: at the end: the processors [1] didn't come back" "$r/screen" && ! grep -q 'vmm64: line 7' "$r/screen" || die "a processor that isn't back: $r/screen"; told "claude: a processor that did not come back, in the person's session"
fi
if wants "claude: the report"; then
  ready 'echo "vmm64: on Adas-MacBook.local" >> "$r/played/fourth/console.err"'; grep -q "PLEASE DON'T SEND fourth.txt" "$r/screen" || die "not told: $r/screen"; sat "$yes" "$go" "$halt" || die "barred by its report: $r/screen"; told "claude: the report of fourth.sh may not be sent, and claude.sh starts"
  ready 'stub "$r/bin" id "case \$1 in -un) echo max;; -F) echo Max;; *) exit 1;; esac"'; sat "$yes" "$go" "$halt" && grep -q 'claude.txt.*may be sent' "$r/screen" || die "a false alarm: $r/screen"; told "claude: the report: a person called Max"
  ready 'sed -i "s/^version: .*/version: adalovelace/" "$r/played/claude/install.out"'; w=0; sat "$yes" "$go" "$halt" || w=$?
  [ "$w" = 0 ] && grep -q "PLEASE DON'T SEND claude.txt" "$r/screen" && ! grep -q 'may be sent' "$r/screen" || die "a name in the report: $r/screen"; told "claude: the report has the person's name"
fi
if wants "claude: alone"; then
  ready; sat "$yes" "$go" "$halt" || die "not ready: $r/screen"
  grep -e '-disk-file' "$r/played/asked" > "$r/starts"; [ "$(wc -l < "$r/starts")" = 3 ] && ! grep -v -e ' -with-parent ' "$r/starts" || die "a start that outlives its script"; told "claude: alone: each start ends with its script"
  (exec -a "./fourth-signed -disk-file $mine/claude.img" python3 -I -c "import time; time.sleep(60)") & g=$!; echo "$g" > "$mine/program"; : > "$r/played/asked"
  sat "$yes" || true; grep -q 'running already' "$r/screen" && ! opened || die "a second one beside a program without its script: $r/screen"; told "claude: alone: no start beside a program whose script is gone"
  how=(delete); sat "$stops=delete\\r" || true; grep -q 'The machine is running' "$r/screen" && [ -e "$mine/claude.img" ] || die "deleted under it: $r/screen"; told "claude: alone: no delete under a program whose script is gone"
  kill "$g"; wait "$g" 2> /dev/null || true; : > "$mine/claude.img.part.77"; sat "$stops=delete\\r" || die "delete: $r/screen"; [ ! -e "$mine" ] || die "left: $(ls "$mine")"; how=(); told "claude: alone: what an unpacking left is deleted too"
  ready; mkdir "$mine"; : > "$mine/claude.img.part.77"; : > "$mine/claude.img.part.77.pieces"; sat "$yes" "$stops=\\r" || true; [ -e "$mine/claude.img" ] && ! ls "$mine" | grep -q part || die "left: $(ls "$mine")"; told "claude: alone: or at the next start"
fi
if wants "claude: install"; then
  ready; sat "$yes" "$stops=\\r" || true; grep -q 'Nothing was installed' "$r/screen" && ! grep -q 'install.asked' "$r/played/asked" || die "installed at nothing"; told "claude: install: only at its word"
  ready 'sed -i "s/^the program is the one of the list/the program is NOT the one of the list/" "$r/played/claude/install.out"'; claude "claude: install: another sum" "^FAIL: install: the program's sum is not" "$yes" "$go"
  ready 'sed -i "/^the same text/d" "$r/played/claude/install.out"'; claude "claude: install: another text than the one shown" '^FAIL: install: the text on the machine' "$yes" "$go"
  words "$r/played"; : > "$r/played/asked"; sat "$yes" "$go" "$halt" && grep -q -e 'session/reach.txt' "$r/played/asked" || die "the text isn't fetched again: $r/screen"; told "claude: install: a lost text is fetched again and shown"
  for w in rm "sed -i 1d"; do ready; sat "$yes" "$stops=\\r" || true; $w "$mine/install.sh.txt"; sat "$yes" || true; grep -q 'not there any more, or is another' "$r/screen" && ! grep -qE 'cat:|No such file|Type install' "$r/screen" || die "the kept text by $w: $r/screen"
    sat "$yes" "$go" "$halt" || die "not fetched again: $r/screen"; told "claude: install: the kept text gone, or another ($w): fetched again"; done
  ready 'sed -i "s/^installer: status 0/installer: status 1/" "$r/played/claude/install.out"'; claude "claude: install: the installer fails" '^FAIL: install: the installer ended with status 1' "$yes" "$go"
  ready 'sed -i "s/^it starts: status 0/it starts: status 132/" "$r/played/claude/install.out"'; claude "claude: install: the program doesn't start" '^FAIL: install: the program does not start: status 132' "$yes" "$go"
fi
if wants "the judge"; then # rows as macOS's lsof has them, by the function itself
  fresh; tab=$(printf '\t'); printf "2026-12-31 08:00:00\tclaude.ai\t1.0.0.1:443\tended\t1\t2\n2026-12-31 08:00:00\t-\t1.0.0.2:443\trefused: a place that is not on the list\t0\t0\n" > "$r/log"
  while IFS='|' read -r what fields want; do
    printf "p1\nf7\n$fields" > "$r/fields"
    got=$(cd "$p" && report="" && . ./words.sh && rows < "$r/fields" > "$r/rows" && judged "$r/rows" "$r/log" "10.0.0.1 "); [ "$got" = "${want:+1 $want}" ] || die "the judge: $what: $got"; told "the judge: $what"
  done <<'T'
a peer with its line|PTCP\nn10.0.0.2:5000->1.0.0.1:443\nTST=ESTABLISHED\nTQR=0\nTQS=0\n|
the server for names|PUDP\nn10.0.0.2:5000->10.0.0.1:53\n|
a socket that isn't connected yet|PTCP\nn*:*\nTST=CLOSED\n|
nothing at all||
one that listens|PTCP\nn*:5000\nTST=LISTEN\n|it listens
a refused place|PTCP\nn10.0.0.2:5000->1.0.0.2:443\nTST=SYN_SENT\n|a place that the log does not have, port 443
a moment's look at which way it would go|PUDP\nn10.0.0.2:5000->8.8.8.8:53\n|
another server for names|PUDP\nn10.0.0.2:5000->8.8.8.8:53\nf7\nPUDP\nn10.0.0.2:5000->8.8.8.8:53\n|a place that the log does not have, port 53
a datagram to 443|PUDP\nn10.0.0.2:5000->1.0.0.1:443\n|a datagram to port 443
a datagram's open end|PUDP\nn*:5353\n|a socket that anybody could write to
T
fi
kill -0 "$by" || die "somebody else's program was ended"
[ "$n" != 0 ] || die "no fault has that word"
echo "vmm64-mac4: ok: $n things, each told as it should be, and nothing of anybody else's ended"
