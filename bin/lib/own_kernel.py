"""bin/own-kernel's records and boots; test/own-kernel-test reads `held` of here.
  record NAME          results/k3/NAME.own.tsv (each file of the build, who made it, its digest), NAME.own.edn (what was asked of the compiler, what was started, whose bytes), build-NAME.edn
  boot NAME AS MORE    NAME's image on kdvmm with B4's archive and disk, judged against ref/boot-b4.txt: results/k3/AS.{txt,edn,said}
  refused NAME AS      the same of an image with a planted fault: 0 when the judge refuses it
  foreign NAME DIR SAID    what a build said that may start no compiler of another's and was given none of ours: refused, and nothing made"""
import hashlib, lzma, os, re, struct, subprocess, sys, zlib
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__)); REPO = os.path.dirname(os.path.dirname(HERE)); sys.path.insert(0, HERE)
import judge_boot as J
OURS = ('ours', 'our compiler', 'ours, run by ci')          # kernel-build's words for who made a file
BESIDE = '-'                                     # a file that comes with one of theirs
STARTED = ('arbace', 'cirun', 'xz')                         # the programs it may start
SETUP, WRAP = 'arch/x86/boot/', 'arch/x86/boot/compressed/'
sha = lambda p: hashlib.sha256(open(p, 'rb').read()).hexdigest()
q = lambda s: '"%s"' % str(s).replace('\\', '\\\\').replace('"', '\\"')


def sections(p):
    """[(NAME, FLAGS, SIZE, TYPE, BYTES' PLACE)] of an ELF file of 32 or 64 bits."""
    b = open(p, 'rb').read()
    if b[:4] != b'\x7fELF': return b, []
    wide = b[4] == 2
    at, = struct.unpack_from('<Q', b, 40) if wide else struct.unpack_from('<I', b, 32)
    n, names = struct.unpack_from('<HH', b, 60 if wide else 48); size = 64 if wide else 40
    row = lambda i: struct.unpack_from('<IIQQQQ' if wide else '<IIIIII', b, at + i * size)
    s = row(names)[4]; name = lambda o: b[s + o:b.index(b'\0', s + o)].decode('latin-1')
    return b, [(name(r[0]), r[2], r[5], r[1], r[4]) for r in map(row, range(n))]


def asked(t):
    """{FILE: OPTIONS} of a --cc-with file's text."""
    return dict(l.split('\t') for l in t.splitlines() if l.strip() and l[0] != '#')


def log_of(d):
    """[(FILE, WHO)] of a build that --resume may have gone on with: the last word said of a file counts."""
    r = {}
    for f in ('.kernel-build.done', '.kernel-build.log'):
        if not os.path.exists(d + '/' + f): continue
        for l in open(d + '/' + f):
            m = re.match(r'\[\d+/\d+\] ([^\t]*)\t(\S+)$', l)
            if m and not (m[1] == 'there before' and m[2] in r): r[m[2]] = m[1]
    return sorted(r.items())


def payload(d):
    """What of the image is not what was linked: [] when its payload is vmlinux.bin and vmlinux's code is in that."""
    z, v = open(d + '/arch/x86/boot/bzImage', 'rb').read(), open(d + '/arch/x86/boot/compressed/vmlinux.bin', 'rb').read()
    at = min((i, m) for m in (b'\xfd7zXZ\0', b'\x1f\x8b\x08') for i in [z.find(m)] if i >= 0)
    t = lzma.LZMADecompressor().decompress(z[at[0]:]) if at[1][0] == 0xfd else zlib.decompressobj(31).decompress(z[at[0]:])
    b, s = sections(d + '/vmlinux'); code = next(b[o:o + n] for nm, f, n, ty, o in s if nm == '.text')
    return ([] if t == v else ['the payload is not vmlinux.bin']) + ([] if code in v else ["vmlinux's code is not in vmlinux.bin"]) + ([] if z.startswith(open(d + '/arch/x86/boot/setup.bin', 'rb').read()[:0x1f1]) else ['the setup part is another'])


def account(d, rows):
    """{PLACE: {WHO: [OBJECTS, CODE, DATA]}}: the bytes the objects of the build bring to a link, by where they go; code is what runs, data what is loaded beside it and not zeros."""
    r = {}
    for f, who in rows:
        if not f.endswith('.o') or not who.startswith('our') or f.startswith('scripts/') or f == 'vmlinux.o' or f.endswith('.pi.o'): continue          # (those of scripts/ go nowhere; vmlinux.o is all of them once more, X.pi.o is X.o with other names)
        place = 'the vDSO' if '/vdso/' in f and 'image' not in f and 'vma' not in f and 'extable' not in f else 'the real-mode part' if '/realmode/rm/' in f else 'the wrapper' if f.startswith(WRAP) else 'the setup part' if f.startswith(SETUP) and '/startup/' not in f else 'the kernel'
        maker = "Arbace's compiler" if who.startswith('our compiler') else "Arbace's assembler or linker"
        c = r.setdefault(place, {}).setdefault(maker, [0, 0, 0]); c[0] += 1
        for nm, flags, n, ty, _ in sections(d + '/' + f)[1]:
            if flags & 2 and ty != 8: c[1 if flags & 4 else 2] += n
    return r


def slices(out):
    """[[BEGAN, SECONDS, JOBS, SECONDS OF THE PROCESSOR or None, EXIT, LOAD or None]] of the build OUT: what bin/own-kernel wrote of each slice."""
    n = lambda x: None if x == '-' else int(float(x))
    return [[b, int(s), int(j), n(c), n(e), n(l)] for b, s, j, c, e, l in (x.rstrip('\n').split('\t') for x in open(out + '.slices'))] if os.path.exists(out + '.slices') else []


def took(edn):
    """What the slices of the record EDN come to, in words; None when it has none."""
    r = [(int(s), int(j)) for s, j in re.findall(r'\["\S+Z" (\d+) (\d+) ', edn)]
    if not r: return None
    js = sorted({j for _, j in r})
    return '%.0f job-hours: %.1f hours in %d slices, %s jobs at a time' % (sum(s * j for s, j in r) / 3600, sum(s for s, _ in r) / 3600, len(r), js[0] if len(js) == 1 else '%d to %d' % (js[0], js[-1]))


SAID = r'(For b4-own that took )\[?[^].\n]*(?:\.\d[^].\n]*)*\]?(\.)'          # the sentence that `took` writes, in the files that say it
SAYS = ['bin/own-kernel', 'plan/OWN.md']


def record(name):
    out, res = os.environ['OWN_OUT'] + '/' + name, REPO + '/results/k3/'
    rows = log_of(out); at = open(out + '.arbace').read().strip(); ask = open(out + '/.kernel-build.cc-with').read(); of = asked(ask)
    if not os.path.exists(out + '/arch/x86/boot/bzImage'): sys.exit('own-kernel: %s has no image' % out)
    bad = payload(out)
    if bad: sys.exit('own-kernel: ' + '; '.join(bad))
    fault = {}
    if name.endswith('-fault'): fault = {'lib/sort.o': asked(open(out + '.asked').read())['lib/sort.o'].split()[1]}
    switches = lambda f: ' '.join(x for x in [of.get('*', '')] + ([re.sub(r' ?--alone', '', of[f]).strip()] if f in of else []) if x)
    with open(res + name + '.own.tsv', 'w') as o:
        o.write('file\twho\tsha256\tasked of the compiler\n')
        for f, who in rows: o.write('%s\t%s\t%s\t%s\n' % (f, who, sha(out + '/' + f) if os.path.isfile(out + '/' + f) else '-', switches(f) + (' --mutant ' + fault[f] if f in fault else '') if who.startswith('our compiler') else ''))
    started = {}
    for l in open(out + '/.kernel-build.started'):
        n, dg, p = l.rstrip('\n').split('\t'); k = (os.path.basename(p), dg); started[k] = started.get(k, 0) + int(n)
    acc = account(out, rows)
    with open(res + name + '.own.edn', 'w') as o:
        o.write(";; bin/own-kernel record: B4's kernel made from its configuration file by Arbace's bin/lib/kernel-build --only-ours, nothing copied from a build of another's\n")
        o.write('{:arbace %s :configuration-sha256 %s\n :asked-sha256 %s  ;; pin/b4-own.tsv\n' % (q(at), q(sha(out + '/.config')), q(hashlib.sha256(ask.encode()).hexdigest())))
        if fault: o.write(' :planted {%s}\n' % ' '.join('%s %s' % (q(f), q(m)) for f, m in fault.items()))
        o.write(' :started [  ;; every program the build started, its digest, how often; no shell\n%s]\n' % '\n'.join('  [%s %s %d]' % (q(p), q(dg), n) for (p, dg), n in sorted(started.items())))
        o.write(' :bytes {  ;; what the objects bring to their links: objects, bytes of code, bytes of data that are not zeros\n%s}\n' % '\n'.join('  %s {%s}' % (q(p), ' '.join('%s [%d %d %d]' % ((q(m),) + tuple(c)) for m, c in sorted(x.items()))) for p, x in sorted(acc.items())))
        o.write(' :vmlinux-sha256 %s\n :bzImage-sha256 %s :bzImage-bytes %d}\n' % (q(sha(out + '/vmlinux')), q(sha(out + '/arch/x86/boot/bzImage')), os.path.getsize(out + '/arch/x86/boot/bzImage')))
    z = slices(out)
    if z:
        t = open(res + name + '.own.edn').read().rstrip('\n'); v = lambda x: 'nil' if x is None else str(x)
        open(res + name + '.own.edn', 'w').write(t[:-1] + '\n :slices [  ;; when it began, seconds, jobs at once, seconds of the processor, exit (3: its time was over), the load of the host at its end; nil: not written down\n%s]}\n'
                                                % '\n'.join('  [%s]' % ' '.join([q(x[0])] + [v(y) for y in x[1:]]) for x in z))
    build_record(name, out, rows, at, fault)
    print('own-kernel: %s: %d files, %s' % (name, len(rows), ', '.join('%s %d' % (w, sum(x == w for _, x in rows)) for w in sorted({x for _, x in rows}))))


# what bin/judge-boot holds the numbers of a boot against
SYMBOLS = ('_text _stext _etext _sinittext _einittext __start_rodata __end_rodata __end_rodata_hpage_align _sdata _edata __init_begin __init_end __bss_start __bss_stop _brk_end '
           'kvm_guest_apic_eoi_write').split()


def symbols(vmlinux):
    """{NAME: ADDRESS} of an ELF file of 64 bits, by its own table."""
    b = open(vmlinux, 'rb').read(); at, = struct.unpack_from('<Q', b, 40); n, = struct.unpack_from('<H', b, 60)
    row = lambda i: struct.unpack_from('<IIQQQQIIQQ', b, at + i * 64)
    t = next(row(i) for i in range(n) if row(i)[1] == 2); s = row(t[6])[4]; out = {}
    for o in range(t[4], t[4] + t[5], 24):
        name, _, _, _, value, _ = struct.unpack_from('<IBBHQQ', b, o)
        if name: out[b[s + name:b.index(b'\0', s + name)].decode('latin-1')] = value
    return out


def build_record(name, out, rows, at, fault):
    """results/k3/build-NAME.edn: the facts of the build that a boot is judged by; every file, its maker and its digest are in NAME.own.tsv."""
    ref, pin, apin = (open(REPO + p).read() for p in ('/ref/build-b4.edn', '/pin/linux.edn', '/pin/alpine.edn'))
    v, b = out + '/vmlinux', out + '/arch/x86/boot/bzImage'; y = symbols(v); image = open(v, 'rb').read()
    lost = [x for x in SYMBOLS if x not in y]
    if lost: sys.exit('own-kernel: vmlinux has no ' + ' '.join(lost))
    banner = re.search(rb'Linux version [^\0\n]*', image)[0].decode('latin-1'); knobs = re.search(r':knobs \{[^}]*\}', ref)[0]
    with open(REPO + '/results/k3/build-%s.edn' % name, 'w') as o:
        o.write(";; The build record of a kernel by Arbace's own tools (bin/own-kernel record): the facts of the build, none of its products; who made each file: %s.own.tsv\n" % name)
        o.write('{:tree %s :arbace %s\n' % (q('k3/' + name), q(at)))
        if fault: o.write(' :planted {%s}\n' % ' '.join('%s %s' % (q(f), q(m)) for f, m in fault.items()))
        o.write(' :kernel {:pin "pin/linux.edn" :version %s :sha256 %s\n          :patches "pin/alpine.edn" :tree-sha256 %s}\n' % (
            q(field(pin, 'version')), q(field(pin, 'sha256')), q(re.search(r':tree \{:files \d+ :sha256 "(\w+)"', apin)[1])))
        o.write(' :config {%s :dotconfig-sha256 %s}\n %s\n' % (re.search(r':fragment "[^"]*" :fragment-sha256 "\w+"', ref)[0], q(sha(out + '/.config')), knobs))
        o.write(' :units {:c %d}  ;; the units our compiler made\n :banner %s\n' % (sum(w.startswith('our compiler') and f.endswith('.o') for f, w in rows), q(banner)))
        o.write(' :vmlinux {:bytes %d :sha256 %s}\n :bzImage {:bytes %d :sha256 %s}\n' % (len(image), q(sha(v)), os.path.getsize(b), q(sha(b))))
        o.write(' :symbols {%s}}\n' % ' '.join('%s "%016x"' % (q(x), y[x]) for x in SYMBOLS))


def machine():
    """The machine that ref/boot-b4.edn records: (command line, the monitor's other arguments, what a record says of them); its archive and its disk by their digests."""
    t = open(REPO + '/ref/boot-b4.edn').read(); d = os.environ['LISPM_WORK'] + '/b4/init/'
    ini, disk = re.search(r':initrd \{[^}]*\}', t)[0], re.search(r':disk \{:image-sha256 "(\w+)" :after "clean, by e2fsck -fn"\}', t)
    for f, want in ('initramfs.cpio', field(ini, 'archive-sha256')), ('disk.img', disk[1]):
        if not os.path.exists(d + f) or sha(d + f) != want: sys.exit('own-kernel: %s is not the one ref/boot-b4.edn records (bin/diskimage)' % (d + f))
    return field(t, 'cmdline'), ['-irq', '-initrd', d + 'initramfs.cpio', '-disk', d + 'disk.img'], ' :irq true ' + ini + '\n ' + disk[0]


def boot(name, as_, *more):
    """One boot, its record and the judge's word: what is wrong, [] when nothing is."""
    more = [x for x in more if x]; cmd, args, said = machine()
    img = os.environ['OWN_OUT'] + '/' + name + '/arch/x86/boot/bzImage'; at = 'results/k3/' + as_; n = REPO + '/' + at; after = os.environ['OWN_OUT'] + '/after.img'
    if '-setup' in more: said += ' :entry "the setup part, in real mode"'
    built = subprocess.run([REPO + '/bin/kdvmm', '--build'], capture_output=True, text=True, check=True).stdout.split()
    with open(n + '.txt', 'wb') as o: e = subprocess.run([built[0], '-mem', '128', '-timeout', '60s', '-cmdline', cmd, *args, *more, '-disk-out', after, img], stdout=o, stderr=subprocess.PIPE, text=True).stderr
    clean = os.path.exists(after) and subprocess.run(['e2fsck', '-fn', after], capture_output=True).returncode == 0
    if os.path.exists(after): os.unlink(after)
    if not clean: said = said.replace('clean, by', 'NOT clean, by')
    m = lambda p, other: (re.search(p, e, re.M) or [None, other])[1]; t = open(n + '.txt', 'rb').read()
    cpu = next(l.split(':', 1)[1].strip() for l in open('/proc/cpuinfo') if l.startswith('model name'))
    with open(n + '.edn', 'w') as o:
        o.write(";; A boot of a kernel by Arbace's own tools (bin/own-kernel boot): the monitor's run of the build results/k3/build-%s.edn.\n" % name)
        o.write('{:tree %s :boot 1 :build %s :transcript %s\n' % (q('k3/' + name), q('results/k3/build-%s.edn' % name), q(at + '.txt')))
        o.write(' :bzImage-sha256 %s\n :vmm {:source "vmm/" :build %s}\n :cmdline %s :mem-mib 128\n' % (q(sha(img)), q(' '.join(built[1:])), q(cmd) + said))
        o.write(' :stop %s :elapsed-ns %s :exits {%s}\n' % (q(m(r'^kdvmm: ([^;]*);', 'none')), m(r'; elapsed_ns (\d+);', '0'), re.sub(r'(\d+):(\d+)', r'\1 \2', m(r'; exits map\[(.*)\]$', ''))))
        o.write(' :lines %d :bytes %d :sha256 %s\n :host {:cpu %s :kernel %s}}\n' % (t.count(b'\n'), len(t), q(hashlib.sha256(t).hexdigest()), q(cpu), q(os.uname().release)))
    told = []; want = J.Side(REPO + '/ref/boot-b4.txt'); ok, summary, _ = J.judge(want, J.Side(n + '.txt'), J.classes_of(want), out=told.append)
    open(n + '.said', 'w').write(summary); print('own-kernel: %s: %s' % (as_, summary[:300]))
    r = ([] if ok else [summary] + [x.strip()[:240] for x in told]) + ([] if clean else ['the disk is not clean after the boot'])
    for x in r[:6]: print('  ' + x[:240])
    return r


def field(t, k):
    m = re.search(r':%s "([^"]*)"' % re.escape(k), t); return m and m[1]


def held(text, name, units):
    """What of the committed record is not as it must be, [] when all is. TEXT gives a file of the repository by its path."""
    d, bad = 'results/k3/', []
    rows = [l.split('\t') for l in text(d + name + '.own.tsv').splitlines()[1:]]; e = text(d + name + '.own.edn'); pin = text('pin/b4-own.tsv'); of = asked(pin)
    by = {r[0]: r for r in rows}
    for f, who, dg, sw in rows:
        if who == BESIDE and f == '.vmlinux.export.c': continue
        if not all(w in OURS for w in who.split(' + ')): bad.append('%s is made by: %s' % (f, who))
        if not re.fullmatch(r'[0-9a-f]{64}', dg): bad.append(f + ' has no digest')
        if '--mutant' in sw: bad.append(f + ' has a planted fault: ' + sw)
    if ':planted' in e: bad.append('the record has a planted fault')
    if field(e, 'configuration-sha256') != field(text('ref/build-b4.edn'), 'dotconfig-sha256'): bad.append("the configuration is not B4's")
    if field(e, 'asked-sha256') != hashlib.sha256(pin.encode()).hexdigest(): bad.append('pin/b4-own.tsv is not what was asked of the compiler')
    for f, r in by.items():
        if not r[1].startswith('our compiler'): continue
        want = ' '.join(x for x in (of['*'], re.sub(r' ?--alone', '', of.get(f, '')).strip()) if x)
        if r[3] != want: bad.append('%s was asked: %s' % (f, r[3]))
    for f in of:
        if f != '*' and f not in by: bad.append('%s, of pin/b4-own.tsv, is no file of the build' % f)
    for f in units:
        if f not in by or not by[f][1].startswith('our compiler'): bad.append("%s, a unit of B4's, is not Arbace's compiler's" % f)
    n16 = [f for f, r in by.items() if re.fullmatch(r'arch/x86/boot/[^/]+\.o', f) and r[1].startswith('our compiler')]
    if len(n16) != 20: bad.append('%d units of the setup part, not 20' % len(n16))
    st = re.findall(r'\["([^"]*)" "(\w+)" (\d+)\]', re.search(r':started \[(.*?)\]\n :', e, re.S)[1])
    if not st: bad.append('no program is said to be started')
    for p, dg, n in st:
        if p not in STARTED: bad.append('a program of another\'s was started: ' + p)
    im = by.get('arch/x86/boot/bzImage', [''] * 4)[2]
    if not (field(e, 'bzImage-sha256') == im and field(text(d + 'build-%s.edn' % name), 'sha256') and im in text(d + 'build-%s.edn' % name)): bad.append("the image is not the build's")
    if field(e, 'vmlinux-sha256') != by.get('vmlinux', [''] * 4)[2]: bad.append("vmlinux is not the build's")
    for b in (name, name + '-setup'):
        t = text(d + b + '.edn')
        if field(t, 'bzImage-sha256') != im: bad.append('%s booted another image' % b)
        if (':entry "the setup part' in t) != b.endswith('-setup'): bad.append('%s entered elsewhere' % b)
    return bad


def main(verb, name, *more):
    if verb == 'record': return record(name)
    if verb == 'took':
        w = took(open(REPO + '/results/k3/%s.own.edn' % name).read())
        if not w: sys.exit('own-kernel: the record of %s says nothing of its slices' % name)
        for p in SAYS:
            t = open(REPO + '/' + p).read(); u, n = re.subn(SAID, lambda m: m[1] + w + m[2], t)
            if n != 1: sys.exit('own-kernel: %s has %d places for what the build took' % (p, n))
            if u != t:
                f = REPO + '/' + p; open(f + '.new', 'w').write(u); os.chmod(f + '.new', os.stat(f).st_mode); os.rename(f + '.new', f)          # (a shell may be reading it)
        print('own-kernel: %s took %s' % (name, w)); return 0
    if verb == 'boot': return 1 if boot(name, *more) else 0
    if verb == 'refused':
        r = boot(name, *more)
        print('own-kernel: the planted fault: ' + ('refused' if r else 'NOT REFUSED')); return 0 if r else 1
    if verb == 'foreign':
        d, said = more; t = open(said).read(); files = [f for dp, _, fs in os.walk(d) for f in fs if not f.startswith(('.config', '.kernel-build'))]
        m = re.search(r'kernel-build: (\d+) files that no program of ours makes: (.*)', t)
        n = m and len(re.findall(r'\(gcc[^)]*\)', m[2]))
        ok = bool(m) and int(m[1]) >= 805 and n == int(m[1]) and not files and not os.path.exists(d + '/.kernel-build.started')
        with open(REPO + '/results/k3/%s-gcc.said' % name, 'w') as o: o.write("without --own-cc, under --only-ours: %s\n" % (m and "refused before a file was made: %s files are gcc's to make" % m[1] or 'NOT REFUSED: ' + t[-300:]))
        print(open(REPO + '/results/k3/%s-gcc.said' % name).read().strip()); return 0 if ok else 1
    sys.exit(__doc__)


if __name__ == '__main__': sys.exit(main(*sys.argv[1:]))
