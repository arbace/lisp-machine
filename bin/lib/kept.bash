# Your own disk (bin/boot-user tty), as far as a shell asks about it: sourced, with $kept the disk, $repo, $exe and $taking. Arbace's forms have the same rules, init/machine.ae, and all the others: a first disk, the machine's files
# made new, what becomes of a disk that can't take the place of yours. Here they stand a second time because somebody waits at each start, each (keep) and each save in the editor: 0.1 s by e2fsprogs, 1.5 s by the forms,
# which do it where the host has none. test/kept-rule-test gives both the same disks.
kept_label=demo-kept-1
tools=1; for f in dumpe2fs e2fsck debugfs; do [ -n "$(command -v $f)" ] || tools=; done
raw="" taking="" # raw: set while the terminal shows a line feed as nothing more than that; taking: where a machine waits for the answer to a save
kept_say() { printf 'boot-user: %s%s\n' "$*" "${raw:+$'\r'}" >&2; }
kept_forms() { KEPT_RAW=$raw KEPT_IMAGE=$kept "$exe" "$repo/init/machine.ae" "$1"; }
# kept_why FILE: why it can't be your disk; nothing when it can. All stands in its superblock: the label, its form's number in it, changed when a disk of before can't be used any more; and whether the machine halted, for ext2 is marked clean by a
# remount to read-only alone, or while it is held still (init/user.ae's Keep). The label is the guest's to write, and a terminal shows it: nothing but plain letters of it is said
kept_why() {
  local h label said
  h=$(dumpe2fs -h "$1" 2>/dev/null) || { echo "it is no whole ext2 disk"; return; }
  of() { sed -n "s/^$1: *//p" <<< "$h"; }
  label=$(of 'Filesystem volume name'); [ "$label" = "$kept_label" ] || { echo "it is of another version of the machine: its label is '$(tr -c '\040-\176\n' '?' <<< "$label")', not '$kept_label'"; return; }
  [ "$(stat -c %s "$1")" = $(($(of 'Block count') * $(of 'Block size'))) ] || { echo "it is cut short"; return; }
  grep -q '^Filesystem state: *clean$' <<< "$h" || { echo "it isn't marked closed: its machine did not halt, or could not close it"; return; }
  said=$(e2fsck -fn "$1" 2>&1) || { printf '%s\n' "$said" > "$kept.fsck" || true; echo "e2fsck finds faults in it ($kept.fsck)"; } # (a host without room for that text finds no fault by it)
}
# The disk that a machine left takes your disk's place when it is whole, its machine halted, and this computer wasn't started anew since, for then what looks whole may lack its blocks. It is whole on the host's disk before it takes the name.
# Whatever isn't as plain as that is for the forms: what was cut short while it was written (.after.part), and what can't be your disk and is put aside. Status 0: taken
kept_adopt() {
  [ -e "$kept.after" ] || [ -e "$kept.after.part" ] || return 1
  if [ -n "$tools" ] && [ -f "$kept.after" ] && [ ! -e "$kept.after.part" ] && cmp -s "$kept.boot" /proc/sys/kernel/random/boot_id && [ -z "$(kept_why "$kept.after")" ] &&
     sync "$kept.after" && mv -f "$kept.after" "$kept" && sync "$(dirname "$kept")"; then return 0; fi
  kept_forms "${taking:-kept-adopt}"
}
kept_take() { # kdvmm's, which holds the lock: the machine asked for its disk to be kept now. Status 3: it can't be the disk, and is put aside; the monitor tells the machine so
  local st=0; trap '' HUP TERM; umask 077; raw=1 taking=kept-take; kept_adopt || st=$?; [ $st = 0 ] || [ -e "$kept.after" ] || st=3; exit $st
}
kept_lock() { # one machine at a time: two would each write its own. kdvmm inherits the lock, so it holds as long as the machine runs
  kept_mask=$(umask); umask 077 # (what is made of this disk from here on, the monitor's file too, is for its person alone; kept_end)
  mkdir -p "$(dirname "$kept")"; exec 7> "$kept.lock"
  local i st said; for i in 1 2 3 4 5 6 7 8 9 10; do # (what a machine leaves behind may still be at its end)
    st=0; said=$(flock -n 7 2>&1) || st=$?
    # (1 without a word: somebody has it. Anything else: no locks here)
    [ $st = 0 ] || { [ $st = 1 ] && [ -z "$said" ]; } || { echo "boot-user: $kept can't be locked where it lies ($said), and two machines on it would take each other's disks: nothing was started or changed
boot-user: KEPT=0 bin/boot-user tty starts one with a fresh disk, which nothing keeps; a store on a file system with locks (LISPM_STORE) can keep one" >&2; exit 1; }
    [ $st != 0 ] || { private boot-user "$kept" "$kept".{after,after.part,new,boot,start,lock,fsck} "$kept".left-*; return 0; }
    sleep .5
  done
  echo "boot-user: another machine runs on your disk, $kept; KEPT=0 bin/boot-user tty starts one with a fresh disk beside it" >&2; exit 1
}
kept_end() { umask "$kept_mask"; exec 7>&-; }
# kept_begin: a machine begins on your disk: which start of this computer it is, and the name of the place where what it leaves is put aside if it must be (init/machine.ae, kept-named)
kept_begin() {
  local base n f i=1
  cat /proc/sys/kernel/random/boot_id > "$kept.boot" && base=$(date -u +%Y%m%dT%H%M%SZ)-$(cut -c1-8 /proc/sys/kernel/random/boot_id) && n=$base || return 1
  while for f in "$kept.left-$n"*; do [ -e "$f" ] || [ -L "$f" ] || f=; break; done; [ -n "$f" ]; do i=$((i + 1)) n=$base.$i; done
  echo "$n" > "$kept.start"
}
# kept_files DISK NAME...: one digest of these files of a disk
kept_files() { local d=$1 f; shift; for f in "$@"; do echo "cat /$f"; done | debugfs -f - "$d" 2>&1 | grep -av '^debugfs [0-9]' | sha256sum | cut -c1-64; }
# kept_ended ERR: whether the machine came to its own end, by the monitor's words; kept_end_said ERR: how it ended, for one whose disk didn't take the place of yours
kept_ended() { grep -qE '^kdvmm: (system halted|powered off|the machine ended)' "$1"; }
kept_end_said() {
  if grep -q '^kdvmm: the machine ended' "$1"; then echo "The machine ended, and its disk could not be written whole (above)."
  elif kept_ended "$1"; then echo "The machine halted, but its disk can't take the place of yours (above)."; else echo "The machine did not halt."; fi
}
