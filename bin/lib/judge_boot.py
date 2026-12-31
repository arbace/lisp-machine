"""The boot judge (bin/judge-boot): a transcript against the reference, byte for byte but test/classes-k0.edn's classes,
each classed line's masked numbers checked against its own source. Python's standard library alone; run with -I.

A transcript is judged with its boot record (the .edn beside it: the stop, elapsed-ns, the host) and the build record that
boot record names (:build: the banner, the symbols). The judge fails (exit 1) on:
  - a boot that did not stop where the reference did (the panic's end marker, or the kernel halted), or a last line that is not that;
  - a boot with another initial RAM disk, or another disk, than the reference's;
  - a different number of lines;
  - an unclassed line that differs by one byte;
  - a classed line whose text with its numbers masked differs, or whose number disagrees with its own source, on either side;
  - a Memory line whose free and reserved pages are not the reference's but for the image's own size;
  - a "Linux version" line that is not its build record's banner;
  - where the kernel puts its clock before its lines (CLOCKED, PRINTK_TIME): a line that has it on one side alone, a time before
    the last one's, or one after the boot's end. The rest of such a line is judged as any other.
"""
import os
import re
import sys

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


# where a boot may stop (the VMM's word for it, vmm/main.go) and how its last line begins
CLOCKED = ('b4',)  # the references whose kernel puts its clock before its lines, and runs a first program
STOPS = {'panic end marker': (b'---[ end Kernel panic',),
         'system halted': (b'reboot: System halted', b'reboot: Power off not available: System halted instead'),
         'powered off': (b'reboot: Power down',)}


def clj_str(s):
    return s.replace('\\\\', '\0').replace('\\"', '"').replace('\0', '\\')


def read_classes(path):
    classes = []
    for line in open(path, encoding='utf-8'):
        if not line.startswith('{:id'):
            continue
        cid = re.match(r'\{:id :([\w-]+)', line).group(1)
        rule = re.search(r':rule :([\w-]+)', line).group(1)
        pat = clj_str(re.search(r':pattern "((?:[^"\\]|\\.)*)"', line).group(1))
        classes.append((cid, rule, re.compile(pat)))
    return classes


def edn_field(text, key, kind='str'):
    if kind == 'str':
        m = re.search(r':%s "((?:[^"\\]|\\.)*)"' % re.escape(key), text)
        return clj_str(m.group(1)) if m else None
    m = re.search(r':%s (\d+)' % re.escape(key), text)
    return int(m.group(1)) if m else None


def classes_of(ref):
    """The classes the reference's lines may fall in: K0's, and for a kernel that runs a first program those of classes-b2.edn."""
    names = ['k0'] + (['b2'] if edn_field(ref.build, 'fragment') in ['plan/%s.config' % n for n in CLOCKED] else [])
    return [c for n in names for c in read_classes(os.path.join(REPO, 'test/classes-%s.edn' % n))]


class Side:
    """One transcript with its boot record and build record."""

    def __init__(self, txt_path, text=None, boot_edn=None, label=None):
        self.label = label or os.path.relpath(txt_path, REPO)
        self.data = text if text is not None else open(txt_path, 'rb').read()
        edn_path = boot_edn or re.sub(r'\.txt$', '.edn', txt_path)
        self.boot = open(edn_path, encoding='utf-8').read()
        root = os.path.dirname(os.path.abspath(edn_path))  # the repository (or copy) that holds the record
        while root != '/' and not os.path.exists(os.path.join(root, 'pin', 'linux.edn')):
            root = os.path.dirname(root)
        self.build = open(os.path.join(root, edn_field(self.boot, 'build')), encoding='utf-8').read()
        self.syms = {k: int(v, 16) for k, v in re.findall(r'"(\w+)" "([0-9a-f]{16})"', self.build)}
        self.host = re.search(r':host \{[^}]*\}', self.boot).group(0)
        self.elapsed = edn_field(self.boot, 'elapsed-ns', 'num')
        m = re.search(r':initrd \{[^}]*:archive-sha256 "(\w+)"', self.boot)
        self.initrd = m.group(1) if m else None
        m = re.search(r':disk \{:image-sha256 "(\w+)"', self.boot)
        self.disk = m.group(1) if m else None
        self.stack = None  # the stack pointer the first :stack line names
        self.lines = self.data.split(b'\r\n')
        if self.lines and self.lines[-1] == b'':
            self.lines.pop()
        self.times = [None] * len(self.lines)  # each line's clock, in microseconds
        if edn_field(self.build, 'fragment') in ['plan/%s.config' % n for n in CLOCKED]:
            for i, ln in enumerate(self.lines):
                m = re.match(rb'\[ *(\d+)\.(\d{6})\] ', ln)
                if m:
                    self.times[i], self.lines[i] = int(m.group(1) + m.group(2)), ln[m.end():]

    def clock_problems(self):
        last, bad = 0, []
        for i, t in enumerate(self.times, 1):
            if t is not None and not last <= t <= (self.elapsed or 0) / 1000:
                bad.append((i, 'line %d on %s: the time %d.%06d, the one before %d.%06d, the boot\'s end %d ns' % (
                    i, self.label, t // 1000000, t % 1000000, last // 1000000, last % 1000000, self.elapsed or 0)))
            last = max(last, t or 0)
        return bad


def page_align(x):
    return (x + 4095) & ~4095


def expected_memory(s):
    """mem_init_print_info's numbers from the image's symbols (mm/mm_init.c), in KiB."""
    y = s.syms
    code = y['_etext'] - y['_stext']
    data = y['_edata'] - y['_sdata']
    ro = y['__end_rodata'] - y['__start_rodata']
    bss = y['__bss_stop'] - y['__bss_start']
    initd = y['__init_end'] - y['__init_begin']
    initc = y['_einittext'] - y['_sinittext']

    def adj(start, end, size, pos, a):
        return size - a if y[start] <= y[pos] < y[end] and size > a else size
    initd = adj('__init_begin', '__init_end', initd, '_sinittext', initc)
    code = adj('_stext', '_etext', code, '_sinittext', initc)
    data = adj('_sdata', '_edata', data, '__init_begin', initd)
    code = adj('_stext', '_etext', code, '__start_rodata', ro)
    data = adj('_sdata', '_edata', data, '__start_rodata', ro)
    return {'code': code // 1024, 'rwdata': data // 1024, 'rodata': ro // 1024, 'init': (initd + initc) // 1024,
            'bss': bss // 1024}


def image_end(s):
    """The memory the kernel's image keeps from memblock's free ranges (arch/x86's setup_arch: _text to __end_of_kernel_reserve, the
    .bss's end), in KiB. The brk after it is a reservation of its own."""
    return page_align(s.syms['__bss_stop']) - s.syms['_text'] >> 10


def third_fill(total):
    """What the third fill of a processor's own list of free pages takes on a machine of TOTAL KiB, in KiB (mm/page_alloc.c: the batch is a 4096th of the zone's pages, 64 at most, made 2^n - 1 from half as
    much again, and doubles at each fill): 252 pages from 688 MiB on. Below it nothing is said."""
    b = min(total // 4 >> 12, 64)
    return 1008 if b >= 43 else None


def one_fill(total, ma, mb):
    """Is the difference of the two Memory lines' sums exactly that one fill (KiB, signed), or 0?
    The pages on a processor's own list are free, only not counted in `available`: a kernel that asks for one single page more before the line may have fetched 252."""
    d = sum(int(mb.group(k)) - int(ma.group(k)) for k in ('avail', 'reserved'))
    return d if d and abs(d) == third_fill(total) else 0


def compare_memory(ref, res, ma, mb, total=0):
    """The Memory line's free and reserved pages against the reference's: the sum is the reference's (a page is one or the other), but for one fill of the processor's own list (`one_fill`),
    and what is reserved differs by the two images' sizes and nothing else."""
    a, r = [int(ma.group(k)) for k in ('avail', 'reserved')], [int(mb.group(k)) for k in ('avail', 'reserved')]
    bad = []
    if sum(a) != sum(r) and not one_fill(total, ma, mb):
        bad.append('available %dK + reserved %dK = %dK, the reference\'s %dK' % (r[0], r[1], sum(r), sum(a)))
    want = a[1] + image_end(res) - image_end(ref)
    if r[1] != want:
        bad.append('reserved %dK, the reference\'s %dK and the image\'s %+dK say %dK' % (r[1], a[1], image_end(res) - image_end(ref), want))
    return bad


def expected_freeing(s, what):
    y = s.syms
    if what == 'initmem':
        b, e = y['__init_begin'], y['__init_end']
    elif what == 'text/rodata gap':
        b, e = page_align(y['_etext']), page_align(y['__start_rodata'])
    else:
        b, e = page_align(y['__end_rodata']), y['_sdata']
    return (e & ~4095) - page_align(b) >> 10


def check_source(side, rule, m, line):
    """The masked numbers of one classed line against their own source; returns a list of problems."""
    g = {k: v for k, v in m.groupdict().items()}
    bad = []
    if rule == 'clock':
        n = int(g['offset'])
        if not (0 < n < (side.elapsed or 0)):
            bad.append('sched offset %d not within (0, elapsed-ns %s)' % (n, side.elapsed))
    elif rule == 'wall-clock':
        t0 = re.search(r':started "(\d+\.\d+)"', side.boot)
        if not t0:
            bad.append('the boot record does not say when the boot started')
        elif not -0.01 <= float(g['wall']) - float(t0.group(1)) <= (side.elapsed or 0) / 1e9 + 0.01:
            bad.append('the time %s is not within the boot, started at %s, %s ns long' % (g['wall'], t0.group(1), side.elapsed))
    elif rule == 'symbol':
        want = side.syms.get('kvm_guest_apic_eoi_write')
        if int(g['addr'], 16) != want:
            bad.append('address 0x%s is not kvm_guest_apic_eoi_write (%x)' % (g['addr'], want or 0))
    elif rule == 'memory':
        exp = expected_memory(side)
        for k, v in exp.items():
            if int(g[k]) != v:
                bad.append('%sK %s, the image says %dK' % (g[k], k, v))
        total = int(re.search(rb'K/(\d+)K available', line).group(1))
        if int(g['avail']) + int(g['reserved']) > total:
            bad.append('available %s + reserved %s > total %d' % (g['avail'], g['reserved'], total))
    elif rule == 'freeing':
        v = expected_freeing(side, g['what'])
        if int(g['kib']) != v:
            bad.append('%s %sK, the image says %dK' % (g['what'], g['kib'], v))
    elif rule == 'write-protect':
        v = (side.syms['__end_rodata_hpage_align'] - (side.syms['_text'] & ~4095)) >> 10
        if int(g['kib']) != v:
            bad.append('%sk, the image says %dk' % (g['kib'], v))
    elif rule == 'stack':
        sp = int(g['sp'] or g['sp2'], 16)
        side.stack = side.stack or sp
        if sp % 16 or not 0x7ffffffff000 - (16 << 30) - (8 << 20) <= sp < 0x7ffffffff000:
            bad.append('sp %x is no place of the first process\'s stack' % sp)
        elif sp != side.stack:
            bad.append('sp %x, the faults before it %x' % (sp, side.stack))
    return bad


def masked(m, line):
    """The line with its named groups replaced by <NAME>, but a group named what (a name, not a number)."""
    out, pos = [], 0
    for name in sorted(m.re.groupindex, key=lambda n: m.start(n)):
        if name == 'what' or m.start(name) < 0:
            continue
        out.append(line[pos:m.start(name)])
        out.append('<%s>' % name)
        pos = m.end(name)
    out.append(line[pos:])
    return ''.join(out)


def classify(classes, line):
    for cid, rule, pat in classes:
        m = pat.match(line)
        if m:
            return cid, rule, m
    return None


def judge(ref, res, classes, out=print):
    """Returns (ok, summary, first_difference_line_or_None)."""
    problems, first = [], None
    equal = classed = 0
    for side in (ref, res):
        st = edn_field(side.boot, 'stop')
        want = edn_field(ref.boot, 'stop')
        if st != want or st not in STOPS:
            problems.append('%s: the boot stopped at %r, not the %s' % (side.label, st, want))
        if not side.lines or not side.lines[-1].startswith(STOPS.get(want, (b'\0',))):
            problems.append('%s: the last line is not the %s' % (side.label, want))
        banner = edn_field(side.build, 'banner')
        for ln in side.lines:
            if ln.startswith(b'Linux version ') and ln.decode('latin-1') != banner:
                problems.append('%s: the banner is not its build record\'s' % side.label)
    if ref.initrd != res.initrd:
        problems.append('the initial RAM disk is %s, the reference\'s %s' % (res.initrd, ref.initrd))
    if ref.disk != res.disk:
        problems.append('the disk is %s, the reference\'s %s' % (res.disk, ref.disk))
    for side in (ref, res):
        for i, p in side.clock_problems():
            problems.append(p)
            first = first or (i, side.lines[i - 1].decode('latin-1'))
    ref.stack = res.stack = None
    if len(ref.lines) != len(res.lines):
        problems.append('%d lines, the reference %d' % (len(res.lines), len(ref.lines)))
    same_host = ref.host == res.host
    for i, (a, b) in enumerate(zip(ref.lines, res.lines), 1):
        sa, sb = a.decode('latin-1'), b.decode('latin-1')
        if (ref.times[i - 1] is None) != (res.times[i - 1] is None):
            problems.append('line %d has the kernel\'s clock on one side alone: %r, the reference %r' % (i, sb, sa))
            first = first or (i, sb)
            continue
        ca = classify(classes, sa)
        if ca is None or (ca[1] == 'same-host' and same_host):
            if a == b:
                equal += 1
                continue
            problems.append('line %d differs: %r, the reference %r' % (i, sb, sa))
            first = first or (i, sb)
            continue
        cid, rule, ma = ca
        classed += 1
        if rule == 'same-host':
            out('  line %d: class :%s, masked (the hosts differ)' % (i, cid))
            continue
        mb = ca[2].re.match(sb)
        if mb is None or masked(ma, sa) != masked(mb, sb):
            problems.append('line %d (class :%s) differs beyond its numbers: %r, the reference %r' % (i, cid, sb, sa))
            first = first or (i, sb)
            continue
        for side, m, ln in ((ref, ma, a), (res, mb, b)):
            for p in check_source(side, rule, m, ln):
                problems.append('line %d (class :%s) on %s: %s' % (i, cid, side.label, p))
                first = first or (i, sb)
        if rule == 'memory':
            total = int(re.search(rb'K/(\d+)K available', b).group(1))
            if one_fill(total, ma, mb):
                out('  line %d (class :%s): %+dK available against the reference: 252 free pages on the processor\'s own list, which this line doesn\'t count' % (i, cid, one_fill(total, ma, mb)))
            for p in compare_memory(ref, res, ma, mb, total):
                problems.append('line %d (class :%s) on %s: %s' % (i, cid, res.label, p))
                first = first or (i, sb)
    n = len(ref.lines)
    summary = '%s against %s: %d of %d lines byte for byte, %d in classes (each checked against its source), %d problems' % (
        res.label, ref.label, equal, n, classed, len(problems))
    for p in problems[:20]:
        out('  ' + p)
    return not problems, summary, first


def main(argv):
    if argv[:1] in (['--controls'], ['--records']) and argv[1:] in ([], ['b4']):
        which = argv[1] if argv[1:] else 'k0'
        return records(which) if argv[0] == '--records' else {'k0': controls, 'b4': controls_disk}[which]()
    if len(argv) != 2 or argv[0].startswith('-'):
        print('usage: judge-boot [--controls [b4] | --records [b4] | REF.txt RESULT.txt]', file=sys.stderr)
        return 2
    ref = Side(argv[0])
    ok, summary, _ = judge(ref, Side(argv[1]), classes_of(ref))
    print(('judge-boot: pass: ' if ok else 'judge-boot: FAIL: ') + summary)
    return 0 if ok else 1


PROGRAM = 'init/init.c', 'init/init4.c', 'init/mkcpio.py', 'bin/diskimage'  # what B4's first program, its archive and its disk are made of


def program_source():
    """The digest of PROGRAM's files."""
    import hashlib
    h = hashlib.sha256()
    for f in PROGRAM: h.update(open(os.path.join(REPO, f), 'rb').read())
    return h.hexdigest()


def records(which='k0'):
    """The committed records against the pins and each other: every build record names the kernel's pin, the fragment's
    and the toolchain pin's current digests; every boot record's transcript is the committed file (lines, bytes, SHA-256),
    names its build record, and its bzImage is that build's; B4's
    boots besides were given a program made of the files that pin/first-program.edn says are these (its own words)."""
    import glob
    import hashlib
    R = lambda p: os.path.join(REPO, p)
    sha = lambda p: hashlib.sha256(open(R(p), 'rb').read()).hexdigest()
    pin = open(R('pin/linux.edn')).read()
    problems, n = [], 0
    apin = open(R('pin/alpine.edn')).read()
    tree = re.search(r':tree \{:files \d+ :sha256 "(\w+)"', apin).group(1)
    listed = lambda kind: sorted(os.path.relpath(p, REPO) for p in glob.glob(R('ref/%s/%s-*.edn' % (which, kind))))
    builds = ['ref/build-%s.edn' % which] + listed('build')
    for b in builds:
        t = open(R(b)).read()
        n += 1
        for what, want, got in (
                ('the kernel pin', edn_field(pin, 'sha256'), re.search(r':kernel \{[^}]*:sha256 "(\w+)"', t).group(1)),
                ('the patched tree', tree, edn_field(t, 'tree-sha256')),
                ('the fragment', sha('plan/%s.config' % which), edn_field(t, 'fragment-sha256')),
                ('the toolchain pin', sha('pin/toolchain.edn'), edn_field(t, 'pin-sha256'))):
            if want != got:
                problems.append('%s: %s digest %s, now %s' % (b, what, str(got)[:16], want[:16]))
    boots = ['ref/boot-%s.edn' % which] + listed('boot')
    first = open(R('pin/first-program.edn')).read() if which != 'k0' else ''
    if first and edn_field(first, 'now') != program_source():
        problems.append('pin/first-program.edn: %s are not the files it names' % ' '.join(PROGRAM))
    stop = 'panic end marker' if which == 'k0' else 'system halted'
    for e in boots:
        t = open(R(e)).read()
        n += 1
        txt, b = edn_field(t, 'transcript'), edn_field(t, 'build')
        d = open(R(txt), 'rb').read()
        if hashlib.sha256(d).hexdigest() != edn_field(t, 'sha256') or len(d) != edn_field(t, 'bytes', 'num') \
                or d.count(b'\n') != edn_field(t, 'lines', 'num'):
            problems.append('%s: %s is not the transcript it records' % (e, txt))
        bz = re.search(r':bzImage \{:bytes \d+ :sha256 "(\w+)"', open(R(b)).read()).group(1)
        if bz != edn_field(t, 'bzImage-sha256'):
            problems.append('%s: its bzImage is not %s\'s' % (e, b))
        if which != 'k0' and edn_field(t, 'source-sha256') != edn_field(first, 'recorded'):
            problems.append('%s: its first program is made of other files' % e)
        if edn_field(t, 'stop') != stop:
            problems.append('%s: stopped at %r' % (e, edn_field(t, 'stop')))
    for p in problems:
        print('  ' + p)
    print('judge-boot --records: %d of %d records agree with the pins and their transcripts (%d builds, %d boots)' % (
        n - len(set(p.split(':')[0] for p in problems)), n, len(builds), len(boots)))
    return 0 if not problems else 1


def controls():
    R = lambda p: os.path.join(REPO, p)
    classes = read_classes(R('test/classes-k0.edn'))
    ref = Side(R('ref/boot-k0.txt'))
    a2 = R('ref/k0/boot-a-2.txt')
    rows, bad = [], 0
    quiet = lambda s: None

    def row(name, want_pass, res, expect_line=None):
        nonlocal bad
        ok, summary, first = judge(ref, res, classes, out=quiet)
        good = ok == want_pass
        note = ''
        if good and expect_line is not None:
            good = first is not None and expect_line in first[1]
            note = '; first difference at line %s: %r' % (first[0], first[1]) if first else '; no difference found'
        if not good:
            bad += 1
        verdict = ('passes' if ok else 'fails')
        print('%s: %s: %s (must %s)%s: %s' % ('ok' if good else 'WRONG', name, verdict, 'pass' if want_pass else 'fail',
                                             note, summary))
        rows.append(good)

    def copy_with(label, old, new):
        d = open(a2, 'rb').read()
        if d.count(old) != 1:
            raise SystemExit('controls: %r occurs %d times in %s' % (old, d.count(old), a2))
        return Side(a2, text=d.replace(old, new), label=label)

    # the positives: the reference's second boot, and the build at another path
    row('the reference, boot 2', True, Side(a2))
    row('the reference built at another path (tree b), boot 1', True, Side(R('ref/k0/boot-b-1.txt')))
    # the negative controls
    for name, path, line in (
            ('control crossed: plan/k0.config with one line changed (CONFIG_PRINTK_TIME=y)', 'ref/k0/boot-crossed-1.txt', None),
            ('control mutant: one letter of the line that names the first program changed in init/main.c', 'ref/k0/boot-mutant-1.txt',
             'Ran /sbin/init as init process')):
        if not os.path.exists(R(path)):
            bad += 1
            rows.append(False)
            print('NOT RECORDED: %s: %s is absent' % (name, path))
            continue
        row(name, False, Side(R(path)), expect_line=line)
    row('control tampered: one byte of an unclassed line (ttyS0 -> ttys0 in the Kernel command line)', False,
        copy_with('tampered', b'Kernel command line: console=ttyS0', b'Kernel command line: console=ttys0'))
    a2d = open(a2, 'rb').read()
    code = re.search(rb'\((\d+)K kernel code', a2d).group(1)
    row('control masked size: the Memory line\'s kernel code %sK -> %dK' % (code.decode(), int(code) + 1), False,
        copy_with('size-mutant', b'(' + code + b'K kernel code', b'(%dK kernel code' % (int(code) + 1)))
    off = re.search(rb'sched offset of (\d+) cycles', a2d).group(1)
    el = Side(a2).elapsed
    row('control masked clock: the sched offset -> elapsed-ns + 1', False,
        copy_with('clock-mutant', b'offset of ' + off + b' cycles', b'offset of %d cycles' % (el + 1)))
    addr = re.search(rb'replaced with 0x([0-9a-f]+)\(\)', a2d).group(1)
    row('control masked address: the eoi address + 0x10', False,
        copy_with('address-mutant', b'0x' + addr + b'()', b'0x%x()' % (int(addr, 16) + 0x10)))
    # the memory's numbers, on an image larger than the reference's: the kernel by Arbace's own tools as it is, and what a loss of memory would print
    own = R('results/k3/b4-own.txt')
    if os.path.exists(own):
        ref, a2 = Side(R('ref/boot-b4.txt')), own
        classes = classes_of(ref)
        row('the kernel made by Arbace\'s own tools, a larger image', True, Side(a2))
        av, rs = (int(x) for x in re.search(rb'Memory: (\d+)K/.* (\d+)K reserved', open(a2, 'rb').read()).groups())
        for x, y in (60000, rs), (1, rs), (av, 1), (av - 4, rs), (av - 4, rs + 4), (av - 1008, rs), (av - 112, rs):
            d = open(a2, 'rb').read().replace(b'Memory: %dK/' % av, b'Memory: %dK/' % x).replace(b' %dK reserved' % rs, b' %dK reserved' % y)
            row('control masked memory: available %dK, reserved %dK -> %dK, %dK' % (av, rs, x, y), False, Side(a2, text=d, label='memory-mutant'))
    # one fill of the processor's own list of free pages: said on a machine of a gibibyte (no reference here is of one that large), nothing near it, and nothing below 688 MiB
    m = lambda x, y: re.match(r'(?P<avail>\d+) (?P<reserved>\d+)$', '%d %d' % (900000 + x, 50000 + y))
    ok = [one_fill(n, m(0, 0), m(x, y)) for n, x, y in ((1 << 20, 1008, 0), (1 << 20, -1008, 0), (1 << 20, 1004, 0), (1 << 20, -1012, 0), (1 << 20, -2016, 0), (1 << 17, 1008, 0))] == [1008, -1008, 0, 0, 0, 0]
    rows.append(ok); bad += not ok; print('%s: one fill of the processor\'s own list, and what is not one' % ('ok' if ok else 'WRONG'))
    # the build's reproducibility: tree b's vmlinux and bzImage are tree a's
    ba, bb = open(R('ref/build-k0.edn')).read(), open(R('ref/k0/build-b.edn')).read()
    sha = lambda t, k: re.search(r':%s \{:bytes \d+ :sha256 "(\w+)"' % k, t).group(1)
    for k in ('vmlinux', 'bzImage'):
        good = sha(ba, k) == sha(bb, k)
        bad += 0 if good else 1
        print('%s: %s of tree b (another path) equal to tree a\'s: %s' % ('ok' if good else 'WRONG', k, sha(bb, k)[:16]))
        rows.append(good)
    print('judge-boot --controls: %d of %d checks as they must be' % (sum(rows), len(rows)))
    return 0 if bad == 0 else 1


def rower(ref, classes, good):
    """A function that judges one side against REF, prints whether it came out as it must, and adds that to GOOD."""
    def row(name, want_pass, res, expect=None):
        ok, summary, first = judge(ref, res, classes, out=lambda s: None)
        fine = ok == want_pass and (expect is None or first is not None and expect in first[1])
        good.append(fine)
        print('%s: %s: %s (must %s)%s: %s' % ('ok' if fine else 'WRONG', name, 'passes' if ok else 'fails', 'pass' if want_pass else 'fail',
                                             '; first difference at line %d: %r' % (first[0], first[1][:120]) if first else '', summary))
    return row


def same_images(which, good):
    """Tree b's vmlinux and bzImage, built at another path, are tree a's."""
    ba, bb = (open(os.path.join(REPO, p)).read() for p in ('ref/build-%s.edn' % which, 'ref/%s/build-b.edn' % which))
    for k in ('vmlinux', 'bzImage'):
        x, y = (re.search(r':%s \{:bytes \d+ :sha256 "(\w+)"' % k, t).group(1) for t in (ba, bb))
        good.append(x == y)
        print('%s: %s of tree b (another path) equal to tree a\'s: %s' % ('ok' if x == y else 'WRONG', k, y[:16]))


def controls_disk():
    """B4's controls: its further boots and tree b's pass; ext2 with one place changed, and a boot from a disk with one byte of a file changed,
    fail at their lines, the latter for the disk's digest alone too; a result of the program changed fails."""
    R = lambda p: os.path.join(REPO, p)
    ref, a2, good = Side(R('ref/boot-b4.txt')), R('ref/b4/boot-a-2.txt'), []
    row, d = rower(ref, classes_of(ref), good), open(a2, 'rb').read()
    row('the reference, boot 2', True, Side(a2))
    row('the reference, boot 3', True, Side(R('ref/b4/boot-a-3.txt')))
    row('the reference built at another path (tree b), boot 1', True, Side(R('ref/b4/boot-b-1.txt')))
    row('control mutant: ext2 counts its own tables among the blocks', False, Side(R('ref/b4/boot-mutant-1.txt')), 'mounted: ')
    row('control one byte of a file on the disk', False, Side(R('ref/b4/boot-changed-1.txt')), 'what is there: ')
    other = Side(a2, label='another record')
    other.disk = '0' * 64
    row('control another disk in the record, the same lines', False, other)
    old = b'the file taken away -2 '
    assert d.count(old) == 1
    row('control the file taken away still there', False, Side(a2, text=d.replace(old, b'the file taken away ok '), label='changed'), 'again, to read: ')
    same_images('b4', good)
    print('judge-boot --controls b4: %d of %d checks as they must be' % (sum(good), len(good)))
    return 0 if all(good) else 1


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
