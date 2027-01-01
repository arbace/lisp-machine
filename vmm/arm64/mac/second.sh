#!/bin/bash
# bash second.sh: runs guests in a virtual processor of Hypervisor.framework, at last a Linux with Arbace, and writes all it prints to second.txt.
# It needs no root, opens no connection, reads no file but those beside it and writes none outside this directory. For macOS's bash 3.2.
# SECOND_SLOW=N makes each time limit N times as long: for the rehearsal on a processor in software (bin/vmm64-mac).
cd "$(dirname "$0")" || exit 1
[ "$0" = second.sh ] || exec bash second.sh # bash's own messages name the script as it was called: no directory's name is to stand in second.txt
export LC_ALL=C # so that tr and sed take any byte
export GODEBUG=asyncpreemptoff=1 # no signal of Go's own to a thread that is in the guest
slow=${SECOND_SLOW:-1} pid="" said_first=""

# limited SECONDS OUT ERR COMMAND...: COMMAND's lines into two files, and its end after SECONDS (the program ends by itself before)
limited() {
  local max=$(($1 * slow)) out=$2 err=$3 st end
  shift 3
  "$@" > "$out" 2> "$err" < /dev/null &
  pid=$!; end=$((SECONDS + max))
  while kill -0 "$pid" 2> wait.txt; do
    if [ "$SECONDS" -ge "$end" ]; then echo "STOPPED: $max seconds are over, second.sh ends the program" >> "$err"; kill -9 "$pid"; break; fi
    sleep 0.2
  done
  wait "$pid"; st=$?
  pid=""; rm -f wait.txt
  return "$st"
}

# a line of the end's summary too; what stands in second.txt goes to the disk
verdict() { echo "$1: $2"; said_first="$said_first$1: $2
"; [ "$1" = PASS ] || bad=1; sync; }
info() { echo "INFO: $1"; said_first="${said_first}INFO: $1
"; }

# leveled: Arbace's session without the kernel's own lines, without its version and with one word for a time and for a number of the evaluator's
leveled() {
  sed -n '/^Arbace .* is process 1$/,$p' "$1" | grep -v '^\[ *[0-9]*\.[0-9]*\] ' | sed -e '1s/^Arbace .* is/Arbace VERSION is/' -e 's/Elapsed time: [0-9.E-]* msecs/Elapsed time: T msecs/' -e 's,user/eval[0-9]*,user/evalN,'
}

# boot NAME WORDS OPTION: the kernel to Arbace's prompt, with WORDS more on its command line and one more option of the monitor's; 0 when the session is the expected one
boot() {
  local st began=$SECONDS name=$1 words=$2 option=$3 t
  echo "== $name: Linux and Arbace${words:+, with $words on the command line}${option:+, with $option}: silent for some time"
  # shellcheck disable=SC2086
  limited 100 "$name.out" "$name.err" "$prog" -on hvf $option -kinds -mem 1024 -timeout "$((90 * slow))s" -clock "$(date +%s)" -initrd init.cpio -session prompt.session \
    -cmdline "console=ttyAMA0 earlycon=pl011,0x9000000 panic=-1 ${words:+$words }GOMEMLIMIT=300MiB -- /init.ae" Image; st=$?
  tr -d '\r' < "$name.out" > "$name.lines"
  leveled "$name.lines" > "$name.said"
  echo "-- what the machine said, $(wc -l < "$name.lines" | tr -d ' ') lines"; cat "$name.lines"; echo
  echo "-- the monitor (status $st, $((SECONDS - began)) seconds)"; cat "$name.err"
  t=$(sed -n 's/^vmm64: typed at \[\([^] ]*\).*/\1/p' "$name.err"); [ -z "$t" ] || info "$name: from the start to Arbace's prompt: $t"
  t=$(sed -n 's/^.*Elapsed time: \([0-9.E-]* msecs\).*/\1/p' "$name.lines"); [ -z "$t" ] || info "$name: the sum over a million squares: $t"
  if [ "$st" = 0 ] && diff prompt.txt "$name.said"; then
    printf '%s\n' "$prog" "$option" "$words" > how.txt # for sit.sh
    return 0
  fi
  echo "-- the last 15 lines of the machine once more"; tail -n 15 "$name.lines"; echo
  return 1
}

main() {
  local g st q prog=./second-signed bad=0 two="arm64.nopauth arm64.nobti"
  trap '[ -z "$pid" ] || kill -9 "$pid"; echo "FAIL: second.sh was stopped"; exit 1' INT TERM HUP
  echo "macOS $(sw_vers -productVersion) ($(sw_vers -buildVersion)), $(uname -m), $(sysctl -n machdep.cpu.brand_string)"
  sysctl kern.hv_support hw.ncpu hw.memsize hw.pagesize
  vm_stat | head -n 4
  echo "== the files"
  [ -s SHA256SUMS ] || { echo "FAIL: the file SHA256SUMS is missing here"; return 1; }
  shasum -a 256 -c SHA256SUMS || { echo "FAIL: a file is missing or damaged; please unpack mac-second.tar.gz once more"; return 1; }
  if [ "$(uname -m)" != arm64 ] || [ "$(sysctl -n kern.hv_support)" != 1 ]; then
    echo "FAIL: this needs a Mac with an Apple processor, and kern.hv_support 1"; return 1
  fi
  case $(xattr ./*) in *com.apple.quarantine*)
    echo "FAIL: macOS has marked these files as downloaded and would not start the program. Type these two lines:"
    echo "    xattr -dr com.apple.quarantine ."
    echo "    bash second.sh"
    return 1 ;;
  esac
  rm -f how.txt second-signed
  chmod u+x second || { echo "FAIL: chmod"; return 1; }

  echo "== signing a copy of the program with codesign"
  if ! cp second second-signed || ! codesign --sign - --entitlements entitlements.plist --force second-signed; then
    echo "codesign failed; going on with the signature that the program came with"
    prog=./second
  fi

  # (a) the guests of the first test, by the new program
  for g in hello idregs; do
    echo "== $g"
    limited 20 "$g.out" "$g.err" "$prog" -on hvf -kinds -timeout "$((10 * slow))s" "$g"; st=$?
    cat "$g.out"; echo "-- the monitor (status $st)"; cat "$g.err"
    if [ "$st" != 0 ]; then verdict FAIL "$g: status $st"
    elif [ "$g" = hello ]; then
      if cmp hello.out hello.want; then verdict PASS "hello, line for line"; else verdict FAIL "hello: its lines are not the expected ones"; fi
    elif [ "$(tail -n 1 idregs.out)" = end ] && [ "$(grep -c '^[a-z0-9_]* [0-9a-f]\{16\}$' idregs.out)" = 20 ]; then verdict PASS "idregs, 20 registers"
    else verdict FAIL "idregs: not 20 registers and the end"; fi
  done

  # (b) questions: whatever is answered is right, and one that isn't answered is a line
  for q in calls kick pending smc timer wfi pair cost touch brk registers written instructions; do
    echo "== question: $q"
    limited 20 "$q.out" "$q.err" "$prog" -on hvf -ask "$q"; st=$?
    cat "$q.out" "$q.err"
    [ "$st" = 0 ] || info "the question $q was not answered to its end (status $st)"
    sync
  done

  # (c) Linux, and Arbace as its only program: as it is, without two of the processor's features, and with the registers passed over that nobody has
  if boot linux "" ""; then verdict PASS "linux, and Arbace at its prompt"
  else
    verdict FAIL "linux: not as expected"
    if boot linux2 "$two" ""; then info "linux2, with $two: as expected"
    elif sync; boot linux3 "" -loose; then info "linux3, with -loose: as expected"
    elif sync; boot linux4 "$two" -loose; then info "linux4, with $two and -loose: as expected"
    else info "linux2, linux3 and linux4: not as expected either"; fi
  fi

  echo "== all in all"
  printf '%s' "$said_first"
  if [ "$bad" = 0 ]; then
    echo "PASS: the whole test"
    echo "To sit down at the prompt yourself, type:  bash sit.sh"
  else echo "FAIL: the whole test"; fi
  return "$bad"
}

# what an earlier start has learned stays
if [ -e second.txt ]; then n=1; while [ -e "second-$n.txt" ]; do n=$((n + 1)); done; mv second.txt "second-$n.txt"; fi
# the Mac stays awake until this script is gone, however it goes (-w)
awake=""
if command -v caffeinate > wait.txt; then caffeinate -i -w $$ & awake=$!; fi
rm -f wait.txt
main 2>&1 | (trap '' INT TERM HUP; tee second.txt)
st=${PIPESTATUS[0]}
[ -z "$awake" ] || { kill "$awake"; wait "$awake"; } 2> wait.txt; rm -f wait.txt
echo
echo "The file to send back is second.txt in this directory."
exit "$st"
