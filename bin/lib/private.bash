# A person's own files on their own host, for them alone. Sourced by bin/boot-user and bin/boot-claude; init/terminal.ae's Private is the same for init/machine.ae.
# private WHO FILE...: of the files that are there, are real ones and the caller's own, each that others could read or write is put right, and one line says which. Nothing is done through a link
private() {
  local who=$1 f m opened=""; shift
  for f; do
    [ -f "$f" ] && [ ! -L "$f" ] && [ -O "$f" ] || continue
    m=$(stat -c %a "$f") && [ $((0$m & 077)) != 0 ] && chmod go= "$f" || continue
    opened="$opened $f (was $m)"
  done
  [ -z "$opened" ] || echo "$who: others on this computer could read these files of yours, now only you can:$opened"
}
