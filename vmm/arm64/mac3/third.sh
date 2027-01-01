#!/bin/bash
# bash third.sh: a Linux with Arbace on a disk that lasts and with a network card, in a virtual processor of Hypervisor.framework. Everything it learns goes to third.txt at once.
# It needs no root, opens no connection, reads no file but those beside it and writes none outside this directory. For macOS's bash 3.2.
# THIRD_SLOW=N makes each time limit N times as long: for the rehearsal on a processor in software (bin/vmm64-mac3).
cd "$(dirname "$0")" || exit 1
[ "$0" = third.sh ] || exec bash third.sh # bash's own messages name the script as it was called: no directory's name is to stand in third.txt
export LC_ALL=C # so that tr and sed take any byte
export GODEBUG=asyncpreemptoff=1 # no signal of Go's own to a thread that is in the guest
slow=${THIRD_SLOW:-1} pid="" summary="" bad=0 until="" over=0 cut=0 prog=./third-signed

# what counts goes to the end's summary too, and third.txt to the disk
note() { summary="$summary$1
"; echo "$1"; sync; }
info() { note "INFO: $1"; }
pass() { note "PASS: $1"; }
fail() { note "FAIL: $1"; bad=1; }

# limited SECONDS OUT ERR COMMAND...: COMMAND's lines into two files. It is ended with kill -9, by the number that this shell has of it, when its SECONDS are over (over=1),
# or some tenths of a second after it has said "kept N" as often as $until says (cut=1). No other program is ever ended here.
# When more than 10 seconds lie between two looks, the Mac has slept (the lid): that time doesn't count.
limited() {
  local max=$(($1 * slow)) out=$2 err=$3 st end now last
  shift 3; over=0; cut=0
  "$@" > "$out" 2> "$err" < /dev/null &
  pid=$!; last=$SECONDS; end=$((last + max))
  while kill -0 "$pid" 2> logs/wait; do
    now=$SECONDS
    if [ $((now - last)) -gt 10 ]; then end=$((end + now - last)); info "the Mac slept for about $((now - last)) seconds in this step; they do not count"; fi
    last=$now
    if [ "$now" -ge "$end" ]; then over=1; kill -9 "$pid"; break; fi
    if [ -n "$until" ] && [ "$(grep -a -c '^kept [0-9]' "$out")" -ge "$until" ]; then sleep "0.$((RANDOM % 10))"; cut=1; kill -9 "$pid"; break; fi
    sleep 0.2
  done
  wait "$pid" 2> logs/wait; st=$?
  pid=""
  [ "$over" = 0 ] || echo "third.sh ended the program: $max seconds were over" >> "$err"
  [ "$st" != 137 ] || [ "$over$cut" != 00 ] || echo "the program was ended by force (signal 9), and not by third.sh" >> "$err"
  return "$st"
}

# leveled FILE: what was typed and answered, without the kernel's lines, and with one word for each time, for Arbace's version and for the evaluator's numbers
leveled() {
  sed -nE '/^(init: process 1 is Arbace|Arbace .* is process 1$)/,$p' "$1" | grep -a -vE '^\[ *[0-9]+\.[0-9]+\] |^;; .* ms(;|,|$)' |
    sed -E -e 's/^Arbace .* is process 1$/Arbace VERSION is process 1/' -e 's/^(init: process 1 is Arbace) [^ ,]*/\1 VERSION/' -e 's,user/eval[0-9]*,user/evalN,' \
      -e 's/^"[0-9.]+ [0-9.]+\\n"$/"UPTIME"/'
}

# linux NAME SECONDS WORDS...: one start on the disk, session/NAME.txt, or logs/NAME.asked where there is one, typed at its prompt; what it said is in logs/NAME.lines. 0: it came to its end by itself. With "net" for NAME it has the card
linux() {
  local st name=$1 max=$2 t typed=session/$1.txt; shift 2
  [ ! -e "logs/$name.asked" ] || typed=logs/$name.asked
  echo "== $name: silent for up to $((max * slow)) seconds"
  # shellcheck disable=SC2046
  limited "$max" "logs/$name.out" "logs/$name.err" "$prog" -on hvf -kinds -mem 1024 -timeout "$(((max - 10) * slow))s" -clock "$(date +%s)" -disk-file disk.img \
    $([ "$name" != net ] || echo -net inside) -initrd first.cpio -session "$typed" -cmdline "console=ttyAMA0 panic=-1 GOMEMLIMIT=614MiB -- /init.ae $*" Image; st=$?
  tr -d '\r' < "logs/$name.out" > "logs/$name.lines"
  sed -E 's/, the first: .*//' "logs/$name.err" | cut -c 1-400 |
    awk '{ l[NR] = $0 } END { for (i = 1; i <= NR; i++) { if (NR <= 120 || i <= 60 || i > NR - 40) print l[i]; else if (i == 61) print "..." } }' # the reason comes first, the registers last
  t=$(grep -a -m 1 -E '^(Arbace .* is|init:) process 1' "logs/$name.lines"); [ -z "$t" ] || echo "$t"
  t=$(sed -nE 's/^vmm64: typed at \[([^] ]*).*/\1/p' "logs/$name.err"); [ -z "$t" ] || info "$name: from the program's start to the prompt: $t"
  if grep -a -E 'EXT4-fs (error|warning)|I/O error|Kernel panic|BUG:|Oops|rcu.* stall|blocked for more' "logs/$name.lines"; then fail "$name: the kernel complains, see above"; fi
  [ "$over" = 0 ] || fail "$name: its $((max * slow)) seconds are over"
  return "$st"
}
last_lines() { echo "-- the last lines of the machine"; tail -n "${2:-25}" "logs/$1.lines" | cut -c 1-300; echo; }

# session NAME SECONDS TEXT WORDS...: linux, and its answers must be the expected ones; TEXT says what that proves
session() {
  local st same name=$1 max=$2 text=$3; shift 3
  linux "$name" "$max" "$@"; st=$?
  leveled "logs/$name.lines" > "logs/$name.said"
  diff "expected/$name.txt" "logs/$name.said" > "logs/$name.diff"; same=$?
  if [ "$st$same" = 00 ]; then pass "$text"; return 0; fi
  echo "-- where the answers differ (<: expected)"; head -n 40 "logs/$name.diff" | cut -c 1-300; last_lines "$name"
  fail "$name: not as expected (status $st)"; return 1
}

at() { sed -nE "$1" "logs/$2.lines" | head -n 1; }
start_inside() {
  local a b c d e f
  a=$(at 's/^\[ *([0-9.]+)\] Run \/init as init process.*/\1/p' net); b=$(at 's/^\[ *([0-9.]+)\] EXT4-fs \(vda\): mounted filesystem.*/\1/p' net)
  c=$(at 's/^start: the first form at ([0-9.]+) s$/\1/p' net); d=$(at 's/^"([0-9.]+) [0-9.]+\\n"$/\1/p' net)
  e=$(sed -nE 's/^vmm64: typed at \[([^] ]*).*/\1/p' logs/net.err); f=$(sed -nE 's/^start: read [12] of 2: .* in ([0-9]+ ms)$/\1/p' logs/read.lines | tr '\n' ' ')
  info "the start inside, by the kernel's clock: /init at ${a:-?} s; the disk there and Arbace begun at ${b:-?} s; its first form at ${c:-?} s; the prompt of the machine's own init has answered at ${d:-?} s. The prompt by the monitor's clock: ${e:-?}. Reading all that init's forms, without evaluating one, first and second time: ${f:-?}"
}

room() { df -Pk . | awk 'NR == 2 { for (i = 2; i <= NF; i++) if ($i ~ /%$/) { print int($(i - 1) / 1024); exit } }'; } # MB
main() {
  local st same n need
  trap '[ -z "$pid" ] || kill -9 "$pid"; echo "FAIL: third.sh was stopped"; exit 1' INT TERM HUP
  echo "macOS $(sw_vers -productVersion) ($(sw_vers -buildVersion)), $(uname -m), $(sysctl -n machdep.cpu.brand_string)"
  sysctl kern.hv_support hw.ncpu hw.memsize hw.pagesize
  vm_stat | awk '/page size of/ { for (i = 1; i < NF; i++) if ($i == "of") size = $(i + 1) } /^Pages (free|inactive|speculative)/ { n = $NF; sub(/\./, "", n); sum += n } END { printf "memory free or soon free: %d MB\n", sum * size / 1048576 }'
  n=$(room); need=$(($(sed -n 's/^bytes //p' image.txt) / 1048576 + 100))
  echo "room on this disk: ${n:-?} MB"
  cat arbace.txt; cat image.txt
  [ -n "$n" ] || info "the room on this disk could not be read; going on"
  if [ "${n:-$need}" -lt "$need" ]; then
    fail "not enough room: this test needs $need MB more in this directory, and the disk has $n MB. Please make room and type: bash third.sh"; return 1
  fi
  echo "== the files"
  [ -s SHA256SUMS ] || { fail "the file SHA256SUMS is missing here"; return 1; }
  shasum -a 256 -c SHA256SUMS > logs/sums 2>&1; st=$?
  grep -v ': OK$' logs/sums; cat SHA256SUMS | cut -c 1-16,65- | grep -v ' kernel/'
  [ "$st" = 0 ] || { fail "a file is missing or damaged; please copy the package once more and unpack it again"; return 1; }
  echo "all $(grep -c ': OK$' logs/sums) files are as they were packed"
  if [ "$(uname -m)" != arm64 ] || [ "$(sysctl -n kern.hv_support)" != 1 ]; then
    fail "this needs a Mac with an Apple processor, and kern.hv_support 1"; return 1
  fi
  case $(xattr ./*) in *com.apple.quarantine*)
    fail "macOS has marked these files as downloaded and would not start the program. Please type these two lines, each with Return:"
    echo "    cd mac-third; xattr -dr com.apple.quarantine ."
    echo "    bash third.sh"
    return 1 ;;
  esac
  rm -f third-signed
  chmod u+x third || { fail "chmod"; return 1; }
  echo "== signing a copy of the program with codesign"
  if ! cp third third-signed || ! codesign --sign - --entitlements entitlements.plist --force third-signed; then
    echo "codesign failed; going on with the signature that the program came with"; prog=./third
  fi
  echo "== the machine's disk, unpacked"
  if ! gunzip -c disk.img.gz > disk.img || [ "$(shasum -a 256 disk.img | cut -d ' ' -f 1)" != "$(sed -n 's/^sha256 //p' image.txt)" ]; then
    fail "the machine's disk could not be unpacked, or is not the one that was packed"; return 1
  fi
  sync

  # 1. the disk: written, switched off, found again
  if ! session write 120 "write: Linux and Arbace from the disk, files written, switched off" plain && ! grep -a -q '^user=> ' logs/write.lines; then
    info "the machine did not come to a prompt: its other starts are left out"
  else
    session find 120 "find: the second start finds what the first wrote" plain
    # 2. the network
    session net 240 "net: names, pages, 64 MiB by http and https, and what is refused, as expected" outside cols=160
    sed -nE 's/^;; (64 MiB in [0-9]+ ms)$/INFO: net: \1, by http/p' logs/net.lines
  fi

  # 3. a word from another thread
  echo "== question: wake"
  limited 20 logs/wake.out logs/wake.err "$prog" -on hvf -ask wake; st=$?
  cat logs/wake.out logs/wake.err
  if [ "$st" = 0 ]; then pass "wake: about to run, in a loop and asleep"; else fail "wake: status $st"; fi

  if grep -a -q '^user=> ' logs/write.lines; then
    # 4. the end by force in the middle of writing, by us; then what is there
    until=12 linux cut 120 plain; st=$?
    n=$(sed -nE 's/^kept ([0-9]+)$/\1/p' logs/cut.lines | tail -n 1)
    if [ "$cut" = 1 ] && [ -n "$n" ]; then
      info "cut: ended by force after $n files were flushed and named"
      sed "s/FILES/$n/" session/after.txt > logs/after.asked # nothing that SHA256SUMS holds is ever changed
      linux after 120 plain; st=$?
      sed -E "/^user=> /{s/\(inc $n\)/(inc FILES)/; s/\(\+ ([0-9]*) $n\)/(+ \1 FILES)/;}" logs/after.lines > logs/after.files
      leveled logs/after.files > logs/after.said
      diff expected/after.txt logs/after.said > logs/after.diff; same=$?
      if [ "$st$same" = 00 ]; then
        pass "after: all $n files are there and whole"
        if grep -a -q 'EXT4-fs (vda): recovery complete' logs/after.lines; then info "after: the kernel read the disk's journal"; else info "after: the kernel had nothing to do for the journal"; fi
      else head -n 40 logs/after.diff | cut -c 1-300; last_lines after; fail "after: not as expected (status $st)"; fi
    else last_lines cut; fail "cut: it named only ${n:-0} files (status $st)"; fi

    # 5. the start inside
    session read 120 "read: the forms of the machine's own init read" read; start_inside
  fi

  echo "== all in all"
  printf '%s' "$summary"
  if [ "$bad" = 0 ]; then rm -f disk.img; echo "PASS: the whole test"; else echo "FAIL: the whole test"; fi
  return "$bad"
}

mkdir -p logs || exit 1
# what an earlier start has learned stays
if [ -e third.txt ]; then n=1; while [ -e "third-$n.txt" ]; do n=$((n + 1)); done; mv third.txt "third-$n.txt"; fi
rm -f disk.img logs/*
# the Mac stays awake until this script is gone, however it goes (-w)
awake=""
if command -v caffeinate > logs/wait; then caffeinate -i -w $$ & awake=$!; fi
main 2>&1 | (trap '' INT TERM HUP; tee third.txt)
st=${PIPESTATUS[0]}
[ -z "$awake" ] || { kill "$awake"; wait "$awake"; } 2> logs/wait; rm -f logs/wait
echo
echo "Please paste or send the whole file third.txt from the directory mac-third."
exit "$st"
