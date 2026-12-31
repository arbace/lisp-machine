#!/usr/bin/env python3
"""usermods.py SAID OUT RECORD KO...: a session of `bin/boot-user module` on a kernel whose three modules aren't the record's (KERNEL=FILE KO=DIR): the bytes each
KO takes in the kernel, which (modules) says, must be what follows from the file itself; then they are written to OUT as RECORD has them. All else stays as it was said.
What follows: the sections that stay are laid in four areas, code, data never written, data written during the start alone, data; behind the last the names kept
for kallsyms; each area takes whole pages. Status 1 when a size said is another one: OUT has it as it was said."""
import re, struct, sys


def size(ko):
    b = open(ko, 'rb').read()
    shoff, n, names = struct.unpack_from('<Q', b, 40)[0], *struct.unpack_from('<HH', b, 60)
    S = [struct.unpack_from('<IIQQQQIIQQ', b, shoff + 64 * i) for i in range(n)]
    word = lambda t, o: b[S[t][4] + o:b.index(b'\0', S[t][4] + o)].decode()
    name = [word(names, s[0]) for s in S]
    W, A, X = 1, 2, 4
    stays = [bool(s[2] & A) and not nm.startswith(('.init', '.modinfo', '__versions', '.data..percpu')) and nm != '__version_ext_crcs' and nm != '__version_ext_names' for s, nm in zip(S, name)]
    late = {'.data..ro_after_init', '__jump_table', '.static_call_sites'}
    area = [0, 0, 0, 0]
    for s, nm, k in zip(S, name, stays):
        if not k: continue
        a = 0 if s[2] & X else 2 if nm in late else 3 if s[2] & W else 1
        area[a] = -(-area[a] // max(s[8], 1)) * max(s[8], 1) + s[5]
    t = next(i for i, s in enumerate(S) if s[1] == 2)
    kept = [('', 0)]
    for o in range(S[t][4] + 24, S[t][4] + S[t][5], 24):
        at, _, _, sec = struct.unpack_from('<IBBH', b, o)
        if at and sec and sec < 0xff00 and stays[sec]: kept.append((word(S[t][6], at), sec))
    area[3] = -(-area[3] // 8) * 8 + 24 * len(kept) + sum(len(x) + 1 for x, _ in kept) + len(kept)
    return sum(-(-a // 4096) * 4096 for a in area)


def main(said, out, record, *kos):
    kept, t, bad = open(record).read(), open(said).read(), 0
    for ko in kos:
        nm = re.sub(r'.*/|\.ko$', '', ko); w = r'(?<=\["%s" )\d+' % nm
        was, got, want = re.search(w, kept), re.findall(w, t), size(ko)
        if not was or not got or set(got) != {str(want)}: bad = 1; print('FAIL: usermods: %s takes %s bytes, said the kernel; its file says %d' % (nm, ' '.join(got) or 'no', want)); continue
        t = re.sub(w, was[0], t)
    open(out, 'w').write(t)
    if not bad: print('ok: usermods: the %d modules take what their files say' % len(kos))
    return bad


if __name__ == '__main__':
    sys.exit(main(*sys.argv[1:]))
