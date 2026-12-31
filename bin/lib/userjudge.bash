# The judge of a typed session (bin/boot-user; test/userversion-test): it is the recorded one, byte for byte, but for one word. A session's first line names the
# Arbace that runs; that version is held to what the executable says of itself when asked here, never to the recorded one, for the next Arbace has another.
# Sourced; `own` runs init/machine.ae on that executable, repo is the checkout.
# judged NAME RECORD SESSION DIFF: 0 when it is; DIFF.wanted is the record as this executable has to say it, DIFF what differs
judged() {
  rm -f "$4" "$4.wanted"
  own wanted "$2" "$4.wanted" || { echo "FAIL: $1: the executable doesn't say its version"; return 1; }
  diff "$4.wanted" "$3" > "$4" || { echo "FAIL: $1: the session differs:"; cat "$4"; return 1; }
  echo "ok: $1: the session is ${2#"$repo/"}, $(wc -l < "$2") lines$(cmp -s "$2" "$4.wanted" || echo ", with the version of the Arbace that runs")"
}
