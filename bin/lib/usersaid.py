#!/usr/bin/env python3
"""usersaid.py INDEX SAID OUT RECORD...: a session of the prompt on a kernel that isn't the records' (bin/boot-user with KERNEL=own), made one that their judges take.

INDEX is the units and functions of the kernel that ran, made on the host from its vmlinux and its objects (bin/lib/userkernel.py). An answer that tells of the image,
where a function stands, how large it is, who compiled the unit, must be the one INDEX gives; it is then written to OUT as the RECORDs, sessions on the C kernel, have
it. Every other line goes to OUT as it was said, so the judges see it. MADE=DIR: our own objects as the host made them (bin/boot-user made-host), for a function of ours
that the C kernel lacks and this one has. Status 1, each such answer named, when one is not INDEX's: OUT has it as it was said."""
import hashlib, os, re, subprocess, sys

STR = r'"((?:[^"\\]|\\.)*)"'


def index(f):
    units = {}
    for l in open(f):
        m = re.match(r'^%s \{:source %s(?: :by %s)? :opts \[.*\] :functions \[(.*)\]\}$' % (STR, STR, STR), l.rstrip('\n'))
        if m: units[m[1]] = {'source': m[2], 'by': m[3], 'fns': [(n, a or None, int(z)) for n, a, z in re.findall(r'\["([^"]*)" (?:"([0-9a-f]*)"|nil) (\d+)\]', m[4])]}
        elif l.startswith('{:by '): by = re.match(r'^\{:by ' + STR, l)[1]
    for u in units.values(): u['by'] = u['by'] or by
    return units


def turns(f):
    """[line typed, the lines after it]; what stands before the first line typed is its own."""
    out = [(None, [])]
    for l in open(f).read().splitlines():
        if l.startswith('user=> '): out.append((l[7:], []))
        else: out[-1][1].append(l)
    return out


def q(l): return '[%s]' % ' '.join('"%s"' % x for x in l)


def running(units, changed=None):
    fs = [(u, i, n, a) for u, d in units.items() for i, (n, a, _) in enumerate(d['fns'])]
    has = {(n, a) for _, _, n, a in fs if a}
    if changed: fs = [(u, i, n, changed[2] if (u, i) == changed[:2] else a) for u, i, n, a in fs]
    fs = [(n, a) for _, _, n, a in fs if a]
    no = [x for x in fs if x not in has]
    return '{:units %d, :functions %d, :there %d, :not-there [%s]}' % (sum(1 for d in units.values() if d['fns']), len(fs), len(fs) - len(no), ' '.join('["%s" "%s"]' % x for x in no[:10]))


def ours_size(uid, sha, names):
    """The sizes of these functions in our own object of the unit, the host's file of the record's sum; {} without that."""
    f = '%s/%s.o' % (os.environ.get('MADE', ''), uid.replace('/', '__'))
    if not os.path.isfile(f) or hashlib.sha256(open(f, 'rb').read()).hexdigest() != sha: return {}
    t = subprocess.run(['nm', '-S', '--defined-only', f], capture_output=True, text=True, check=True).stdout
    return {l[3]: int(l[1], 16) for l in map(str.split, t.splitlines()) if len(l) == 4 and l[2] in 'tTwW' and l[3] in names}


def made(units, uid, record):
    """A record's answer to (made ...) with the running kernel's part of it INDEX's: our own object is the same whatever runs."""
    m = re.match(r'^(.* :functions )\[(.*)\], :there \d+, :ours-alone \[(.*)\], :running-alone \[.*\]\}$', record)
    ours = dict((n, int(z)) for n, z in re.findall(r'\["([^"]*)" (\d+) \d+\]', m[2]))
    alone, fs = set(re.findall(r'"([^"]*)"', m[3])), units[uid]['fns']
    k = {n: z for n, _, z in fs}
    # (the size of one that stands alone in the record isn't in it: it is our own object's, or such a name in this kernel's unit can't be held)
    if more := alone & set(k): ours.update(ours_size(uid, re.search(r':sha256 "([0-9a-f]*)"', record)[1], more))
    if more - set(ours): raise SystemExit('usersaid: %s: this kernel has functions of ours whose size the record lacks: %s' % (uid, ' '.join(sorted(alone & set(k)))))
    return '%s[%s], :there %d, :ours-alone %s, :running-alone %s}' % (m[1], ' '.join('["%s" %d %d]' % (n, ours[n], k[n]) for n in sorted(ours) if n in k), sum(1 for _, a, _ in fs if a),
                                                                    q(sorted((set(ours) | alone) - set(k))), q(sorted(set(k) - set(ours) - alone)))


def expected(units, typed, record):
    """What this kernel's prompt has to answer, or None: the line doesn't tell of the image."""
    if m := re.fullmatch(r'\(unit %s\)' % STR, typed):
        u = units[m[1]]
        return '{:source "%s", :compiled-by "%s", :functions %s}' % (u['source'], u['by'], q(n for n, _, _ in u['fns']))
    if m := re.fullmatch(r'\(where %s\)' % STR, typed):
        return [(u, a, z) for u, d in units.items() for n, a, z in d['fns'] if n == m[1]]
    if typed == '(running)': return running(units)
    if m := re.fullmatch(r'\(running \(assoc-in @index \[:units %s :functions (\d+) 1\] "([0-9a-f]+)"\)\)' % STR, typed): return running(units, (m[1], int(m[2]), m[3]))
    if m := re.fullmatch(r'\(made %s(?: %s)?\)' % (STR, STR), typed): return record and made(units, m[1], record)


def main(f, said, out, *records):
    units, rec, bad, held, res = index(f), {}, 0, 0, []
    for r in records:
        for typed, ls in turns(r):
            if typed: rec.setdefault(typed, ls)
    for typed, ls in turns(said):
        if typed: res.append('user=> ' + typed)
        was = rec.get(typed) or []
        want = expected(units, typed, was[-1] if was else None) if typed else None
        if want is None: res += ls; continue
        got = ls[-1] if ls else ''
        # (the units that have a name come in the order of a hash table: any)
        if isinstance(want, list): same = sorted(want, key=str) == sorted(((u, a or None, int(z)) for u, a, z in re.findall(r'\["([^"]*)" (?:"([0-9a-f]*)"|nil) (\d+)\]', got)), key=str)
        else: same = got == want
        if not same or not was or len(ls) != len(was):
            bad += 1; res += ls
            print('FAIL: usersaid: %s\n  said %s\n  the image has %s' % (typed, got, want if was else '(no record of this line)'))
        else: held += 1; res += ls[:-1] + was[-1:]
    open(out, 'w').write(''.join(l + '\n' for l in res))
    if not bad: print('ok: usersaid: %d answers that tell of the image are what its own symbols and objects say' % held)
    return 1 if bad else 0


if __name__ == '__main__': sys.exit(main(*sys.argv[1:]))
