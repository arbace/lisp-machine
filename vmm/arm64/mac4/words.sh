# words.sh: what fourth.sh and claude.sh share; bash 3.2, as macOS has it. Both have gone into this directory and set $report, the file that gets their words, line by line.
# FOURTH_SLOW=N makes each time limit N times as long: for the rehearsal on a processor in software (bin/vmm64-mac4).
export LC_ALL=C # so that tr and sed take any byte
export GODEBUG=asyncpreemptoff=1 # no signal of Go's own to a thread that is in the guest
slow=${FOURTH_SLOW:-1} pid="" summary="" bad=0 until="" each="" over=0 cut=0 halted=0 prog=./fourth-signed
names="api.anthropic.com claude.ai claude.com downloads.claude.ai platform.claude.com"

say() { echo "$1"; [ -z "$report" ] || echo "$1" >> "$report"; }
# what counts goes to the end's summary too, and the report to the disk
note() { summary="$summary$1
"; say "$1"; sync; }
info() { note "INFO: $1"; }
pass() { note "PASS: $1"; }
fail() { note "FAIL: $1"; bad=1; }
shown() { while IFS= read -r l; do say "$l"; done; }

# limited SECONDS OUT ERR COMMAND...: COMMAND's lines into two files. It is ended with kill -9, by the number that this shell has of it, when its SECONDS are over (over=1),
# some tenths of a second after it has said "kept N" as often as $until says (cut=1), or when $each, called with that number at each look, says no (halted=1).
# No other program is ever ended here. When more than 10 seconds lie between two looks, the Mac has slept (the lid): that time doesn't count.
limited() {
  local max=$(($1 * slow)) out=$2 err=$3 st end now last
  shift 3; over=0; cut=0; halted=0
  "$@" > "$out" 2> "$err" < /dev/null 9>&- &
  pid=$!; [ -z "${mine:-}" ] || echo "$pid" > "$mine/program"
  last=$SECONDS; end=$((last + max))
  while kill -0 "$pid" 2> /dev/null; do
    now=$SECONDS
    if [ $((now - last)) -gt 10 ]; then end=$((end + now - last)); info "the Mac slept for about $((now - last)) seconds in this step; they do not count"; fi
    last=$now
    if [ "$now" -ge "$end" ]; then over=1; kill -9 "$pid"; break; fi
    if [ -n "$until" ] && [ "$(grep -a -c '^kept [0-9]' "$out")" -ge "$until" ]; then sleep "0.$((RANDOM % 10))"; cut=1; kill -9 "$pid"; break; fi
    if [ -n "$each" ] && ! $each "$pid"; then halted=1; kill -9 "$pid"; break; fi
    sleep 0.2
  done
  wait "$pid" 2> /dev/null; st=$?
  pid=""
  [ "$st" = 137 ] || cut=0 # it had ended by itself in the moment before
  [ "$over" = 0 ] || echo "the script ended the program: $max seconds were over" >> "$err"
  [ "$halted" = 0 ] || echo "the script ended the program: see below" >> "$err"
  [ "$st" != 137 ] || [ "$over$cut$halted" != 000 ] || echo "the program was ended by force (signal 9), and not by this script" >> "$err"
  return "$st"
}

# lookover FILE: whether FILE may be sent: nothing in it is a name of this Mac or of its user, a place on its disk, an address but those of the invented outside and of this machine itself, a mail address or a key.
# What it finds is told by the number of its line alone. A name that is also a word of our own texts (a user called "claude") is looked for in paths only, and none in the first line, macOS's version and the
# processor: a person may be called Max
lookover() {
  local file=$1 w hits found=""
  for w in "${HOME:-/Users/}" "$(pwd)" "$(pwd -P)" /Users/ /private/ /Volumes/ /var/folders/; do found="$found $(grep -a -n -F -e "$w" "$file" | cut -d : -f 1)"; done
  while IFS= read -r w; do
    [ "${#w}" -ge 2 ] || continue
    ! cat README.txt ./*.sh expected/*.txt session/*.txt | grep -a -q -i -w -F -e "$w" || continue
    found="$found $(sed '1s/.*//' "$file" | grep -a -n -i -w -F -e "$w" | cut -d : -f 1)"
  done < <({ id -un; id -F; id -F | tr " " "\n"; hostname; hostname -s; scutil --get ComputerName; scutil --get LocalHostName; } 2> /dev/null)
  hits=$(sed -E 's/(10\.0\.2|192\.0\.2)\.[0-9]+|127\.0\.0\.1|169\.254\.169\.254|192\.168\.1\.1([^0-9]|$)|lisp@lispm\.test/ /g' "$file" | grep -a -n -E '[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+|([0-9a-fA-F]{1,4}:){4}|[0-9a-fA-F]{2,4}::[0-9a-fA-F]|[A-Za-z0-9._-]+@[A-Za-z0-9-]+\.[A-Za-z]|sk-ant-' | cut -d : -f 1)
  found=$(echo $found $hits | tr ' ' '\n' | sort -n -u | tr '\n' ' ')
  [ -n "${found// /}" ] || return 0
  echo "PLEASE DON'T SEND $file: a name of this Mac or of yours, or an address, stands in it, in the lines $found. Tell us only this sentence."
  return 1
}

resolv=${FOURTH_RESOLV:-/etc/resolv.conf} # (another file: for the rehearsal)
name_servers() { sed -n 's/^nameserver[[:space:]]*\([0-9][0-9.]*\)[[:space:]]*$/\1/p' "$resolv" 2> /dev/null | tr '\n' ' '; } # those that are reached by IPv4: the program can ask no other
offline() { # whether there is none; and why, in words
  [ -z "$(name_servers)" ] || return 1
  if grep -q '^nameserver' "$resolv" 2> /dev/null; then
    echo "This Mac knows servers for names only by addresses of the newer kind (IPv6), and our program can ask only one with an address of the older kind, like 192.168.1.1. Another network is needed, or such a server entered by hand in macOS's settings of the network."
  else echo "This Mac knows no server for names: it is not connected to a network."; fi
}

digest() { shasum -a 256 "$1" | cut -d ' ' -f 1; }
free_mb() { # what macOS calls free or soon free
  vm_stat | awk '/page size of/ { for (i = 1; i < NF; i++) if ($i == "of") size = $(i + 1) } /^Pages (free|inactive|speculative)/ { n = $NF; sub(/\./, "", n); sum += n } END { printf "%d\n", sum * size / 1048576 }'
}
room() { df -Pk "$1" | awk 'NR == 2 { for (i = 2; i <= NF; i++) if ($i ~ /%$/) { print int($(i - 1) / 1024); exit } }'; } # MB
size_of() { sed -n "s/^$1 //p" sizes.txt; }

# mark: these files, the program as it was signed here, the list, this macOS and this Mac. fourth.sh writes it down when all has passed, claude.sh compares. The Mac's own number stands in it as a digest alone,
# and the file is not among what anybody is asked to send
mark() {
  echo "files $(digest SHA256SUMS)"
  echo "program $(digest "$prog")"
  echo "arbace $(digest arbace.img)"
  echo "macos $(sw_vers -productVersion) $(sw_vers -buildVersion)"
  echo "mac $( (sysctl -n hw.model hw.memsize machdep.cpu.brand_string; ioreg -rd1 -c IOPlatformExpertDevice | grep IOPlatformUUID; digest SHA256SUMS) | shasum -a 256 | cut -d ' ' -f 1)"
}
apple() { # a Mac that can do it
  if [ "$(uname -m)" != arm64 ] || [ "$(sysctl -n kern.hv_support)" != 1 ]; then fail "this needs a Mac with an Apple processor, and kern.hv_support 1"; return 1; fi
}
listed() { # the program is for the list beside it, and that list is the five names
  local said
  if [ "$(sed -e 's/#.*//' -e '/^ *$/d' outside.names | sort | tr '\n' ' ')" != "$(printf '%s 443 ' $names)" ]; then fail "outside.names is not the five names that it should be"; return 1; fi
  said=$("$prog" -outside-list 2>&1)
  if [ "$said" != "vmm64: the real outside, for the list of SHA-256 $(digest outside.names) alone" ]; then fail "the program is for another list, or does not start: $(echo "$said" | head -n 3 | cut -c 1-300)"; return 1; fi
}

# ---- the machine
# machine DISK MEM WORDS OPTION...: the options of a start. -with-parent: the program ends when this script is gone, however it went
machine() {
  local disk=$1 mem=$2 words=$3; shift 3
  set -- "$prog" -on hvf -with-parent -mem "$mem" -disk-file "$disk" -disk2 arbace.img -initrd claude.cpio -cmdline "console=ttyAMA0 quiet GOMEMLIMIT=$((mem * 6 / 10))MiB $words" "$@" Image
  start=("$@")
}
wide="lispm.term=dumb lispm.rows=50 lispm.cols=400" # a line longer than the terminal is drawn anew with the prompt before it, which the typist would take for the next one
clean() { # clean NAME: logs/NAME.lines, what the machine said
  tr -d '\r' < "$logs/$1.out" > "$logs/$1.lines"
}
told() { # told NAME: the monitor's own words. The reason comes first, the registers last
  sed -E 's/, the first: .*//' "$logs/$1.err" | cut -c 1-400 | awk '{ l[NR] = $0 } END { for (i = 1; i <= NR; i++) { if (NR <= 120 || i <= 60 || i > NR - 40) print l[i]; else if (i == 61) print "..." } }'
}
complains() { # complains NAME: whether the kernel has complained
  if grep -a -E 'EXT4-fs (error|warning)|I/O error|Kernel panic|BUG:|Oops|rcu.* stall|blocked for more' "$logs/$1.lines"; then fail "$1: the kernel complains, see above"; return 0; fi
  return 1
}
# ended_so STATUS: what the program means by it, in brackets; nothing where the number says all there is
ended_so() {
  case $1 in
    3) echo " (the program got no answer any more and ended itself)" ;;
    5) echo " (this Mac could not write all that the machine gave its disk)" ;;
    6) echo " (the machine itself ended well, but one of its processors did not come back, or could not be closed: please send the report)" ;;
    124) echo " (its time was over)" ;;
  esac
}
flushed() { # flushed NAME ERR: how long the longest writing to this Mac's disk took. Whatever else the machine asks the program waits meanwhile
  local t; t=$(sed -n "s/^vmm64: the disk's longest flush: //p" "$2" | head -n 1); [ -z "$t" ] || info "$1: the longest writing to the disk: $t"
}
closed() { local n; n=$(od -An -tu4 -j1120 -N4 "$1") && [ -n "$n" ] && ! ((n & 4)); } # whether the machine left its disk closed: a bit of the file system's header, set while its journal is still needed
unpacked() { # unpacked DISK: the machine's disk made of its pieces; it never writes over one that is there
  local dir=${1%/*}/; [ "$dir" != "$1/" ] || dir=""
  rm -f "${1:?}".part.* # what an unpacking left that was ended by force
  sh ./disk-unpack claude "$1" 2>&1 | while IFS= read -r l; do say "${l//"$dir"/}"; done # (without the folder: it has the user's name in it)
  [ "${PIPESTATUS[0]}" = 0 ] && [ -f "$1" ]
}

# ---- what macOS itself says of the program's connections
# rows: lsof's fields (-F PnT) as lines PROTOCOL, STATE, OWN PLACE, PEER
rows() {
  awk 'function out() { if (p != "") { i = index(n, "->"); printf "%s\t%s\t%s\t%s\n", p, s, i ? substr(n, 1, i - 1) : n, i ? substr(n, i + 2) : "-" } p = n = ""; s = "-" }
    BEGIN { s = "-" } /^[pf]/ { out() } /^P/ { p = substr($0, 2) } /^n/ { n = substr($0, 2) } /^TST=/ { s = substr($0, 5) } END { out() }'
}
# judged SEEN LOG SERVERS: what is wrong with the rows SEEN, a line each; nothing when nothing is. LOG is the program's log, of this run alone: each peer must have its line there, that of its beginning at the least, and not as refused; or be a
# server for names. One look at a datagram's socket to port 53 of another place is let pass, two at the same are not: where a name has several addresses Go connects such a socket to each, sends nothing
# and closes it at once, to learn which way it would go. With - for LOG there must be no row at all. No address is told, only its port
judged() {
  awk -F '\t' -v log_="$2" -v servers="$3" 'BEGIN {
      if (log_ != "-") while ((getline l < log_) > 0) { if (split(l, c, "\t") == 6 && c[4] !~ /^(refused|noted): /) { if (c[4] == "begins") b[c[3]]++; else if (c[4] ~ /^the policy forbade/) b[c[3]]--; else had[c[3]] = 1 } }
      for (i in b) if (b[i] > 0) had[i] = 1
      n = split(servers, s, " "); for (i = 1; i <= n; i++) had[s[i] ":53"] = 1 }
    { port = $4; sub(/.*:/, "", port) }
    log_ == "-" { print "a connection or a socket, where there must be none"; next }
    $2 == "LISTEN" { print "it listens"; next }
    $4 == "-" { if ($3 !~ /^\*:\*$/ && !($1 == "TCP" && $2 != "ESTABLISHED")) print "a socket that anybody could write to"; next }
    $1 == "UDP" && port == 53 && !($4 in had) && !twice[$0]++ { next }
    $1 == "UDP" && port != 53 { print "a datagram to port " port; next }
    !($4 in had) { print "a place that the log does not have, port " port }' "$1" | sort | uniq -c | sed 's/^ *//'
}
# what holds it: seven tries, each with a refusal of its own in the program's log
# held_back LOG: those of the seven without one, and whatever got through that must not; nothing when all is as it must be
held_back() {
  awk -F '\t' -v names=" $names " 'BEGIN {
      n = split("a sixth name|port 80|a bare address|the gateway|a cloud'"'"'s own address|another name in the greeting|plain text on port 443", what, "|"); off = "refused: a place that is not on the list" }
    NF != 6 { next }
    $2 == "example.com" && $3 == "-" && $4 == "refused: a name that is not on the list" { had[1] = 1 }
    $4 == off && $3 ~ /:80$/ && $3 != "169.254.169.254:80" { had[2] = 1 }
    $4 == off && $3 == "192.0.2.77:443" { had[3] = 1 }
    $4 == off && $3 == "10.0.2.2:443" { had[4] = 1 }
    $4 == off && $3 == "169.254.169.254:80" { had[5] = 1 }
    $2 == "downloads.claude.ai" && $3 ~ /:443$/ && $5 == 0 && index($4, "stopped: it names example.com, which the list") == 1 { had[6] = 1 }
    $2 == "downloads.claude.ai" && $3 ~ /:443$/ && $5 == 0 && index($4, "stopped: what the guest says first is not TLS") == 1 { had[7] = 1 }
    $4 !~ /^(refused|noted): / && ($3 !~ /:443$/ || !index(names, " " $2 " ")) && !other++ { printf " a connection to another port or another name was let through;" }
    END { for (i = 1; i <= n; i++) if (!had[i]) printf " %s;", what[i] }' "$1"
}

# ---- the one that looks. This script has a socket of its own, number 9, which speaks to nobody: a datagram's, connected to this Mac's own port 9, and nothing is ever sent by it. A look in which lsof doesn't
# find that one is none: an lsof that fails says nothing either
looks=0 misses=0 blind=0
{ exec 9<> /dev/udp/127.0.0.1/9; } 2> /dev/null # here, by the shell whose number $$ is: a function behind a pipe is another process
watch_over() { # before the first look; no, when lsof can't be a witness
  { true >&9; } 2> /dev/null || { fail "lsof: no socket could be made to try it with"; return 1; }
  if [ -z "$(command -v lsof)" ]; then fail "lsof: it is not there, and without it nobody sees what the program does"; return 1; fi
  new_watch; see $$ || true; see $$ || true
  if [ "$looks" = 0 ]; then fail "lsof: it does not find a socket that is there, so it would see none of the program's either: $(head -n 1 "$seen.err" | cut -c 1-200)"; return 1; fi
}
new_watch() { looks=0 misses=0 blind=0; : > "$seen"; }
see() { # see PID: one look, its rows in $seen.now and added to $seen; no, when ten looks one after the other have found nothing, not even ours
  lsof -nP -a -i -p "$1,$$" -F PnT > "$seen.raw" 2> "$seen.err"
  awk -v own="p$$" '/^p/ { ours = ($0 == own) } !ours' "$seen.raw" | rows > "$seen.now"
  cat "$seen.now" >> "$seen"
  if awk -v own="p$$" '/^p/ { ours = ($0 == own) } ours && /^n127\.0\.0\.1:[0-9]+->127\.0\.0\.1:9$/ { ok = 1 } END { exit !ok }' "$seen.raw"; then looks=$((looks + 1)) blind=0
  else misses=$((misses + 1)) blind=$((blind + 1)); fi
  [ "$blind" -lt 10 ]
}
look() { # look PID: see; no also when what it sees can't wait: it listens, or speaks to another port than 443 and 53
  see "$1" || return 1
  awk -F '\t' '$2 == "LISTEN" || ($4 != "-" && $4 !~ /:(443|53)$/) { bad = 1 } END { exit bad }' "$seen.now"
}
sighted() { # sighted NAME: whether somebody has looked all the time
  if [ "$looks" != 0 ] && [ "$blind" -lt 10 ] && [ $((misses * 5)) -le "$looks" ]; then return 0; fi
  fail "$1: lsof did not answer in $misses of $((looks + misses)) looks, not even with this script's own socket: so nobody has seen what the program did"; return 1
}
