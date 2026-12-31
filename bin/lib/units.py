"""units.py OUT SRC FILE (bin/gcc-kernel b4 units): what vmlinux is made of, read from Kbuild's own .cmd files in the build tree OUT of the sources SRC. FILE: a line a unit,
C or S, its source (@out/ for one the build made), and for a C unit the SHA-256 of its gcc -E text, made by its own command (the text itself is counted, not kept).
Python's standard library alone; run with -I."""
import concurrent.futures as cf
import hashlib
import os
import re
import subprocess
import sys


def units(out, src):
    """[(kind, source as @src-relative or @out/, object, command)] of vmlinux.a's members, in its order."""
    rows = []
    for o in subprocess.run(['ar', 't', out + '/vmlinux.a'], capture_output=True, text=True, check=True).stdout.split():
        o = os.path.relpath(o, out) if o.startswith('/') else o
        d, b = os.path.split(o)
        saved = [l for l in open(os.path.join(out, d, '.%s.cmd' % b)) if l.startswith('savedcmd_')]
        cmd = saved[0].split(':=', 1)[1].strip().partition(' ;')[0].strip()
        last = cmd.split()[-1]
        if not last.endswith(('.c', '.S')):           # NAME.pi.o, made of NAME.o by objcopy: its source is NAME's
            p = o.replace('.pi.o', '.o')
            if p == o: sys.exit('units: %s: neither C nor assembler: %s' % (o, cmd[-120:]))
            d, b = os.path.split(p)
            saved = [l for l in open(os.path.join(out, d, '.%s.cmd' % b)) if l.startswith('savedcmd_')]
            cmd = saved[0].split(':=', 1)[1].strip().partition(' ;')[0].strip()
            last, o = cmd.split()[-1], p
            rows.append((last[-1].upper() + ' .pi', name(last, src), o, cmd))
            continue
        rows.append((last[-1].upper(), name(last, src), o, cmd))
    return rows


def name(path, src):
    return os.path.relpath(path, src) if path.startswith(src + '/') else '@out/' + path


def text(out, row):
    """gcc -E of the unit by its own command: (bytes, SHA-256)"""
    cmd = re.sub(r' -Wp,-MMD,\S+', '', row[3]).replace(' -c -o ' + row[2] + ' ', ' -E ')
    r = subprocess.run(cmd, shell=True, cwd=out, capture_output=True)
    if r.returncode: sys.exit('units: %s: gcc -E: %s' % (row[1], r.stderr.decode()[-400:]))
    return len(r.stdout), hashlib.sha256(r.stdout).hexdigest()


def texts(out, rows, jobs=8):
    with cf.ThreadPoolExecutor(jobs) as p: return list(p.map(lambda r: text(out, r), rows))


def main(out, src, to):
    src = os.path.realpath(src)          # (as the commands of a build name it, where the store's is a link)
    rows = units(out, src)
    cs = [r for r in rows if r[0].startswith('C')]
    ts = dict(zip([r[1] for r in cs], texts(out, cs)))
    with open(to, 'w') as f:
        f.write(";; vmlinux's units of the reference build (bin/gcc-kernel units), in the archive's order: C or S (.pi: position-independent, its names\n"
                ";; prefixed), the source (@out/: the build made it), and for C the SHA-256 of its gcc -E text by its own command\n")
        for r in rows: f.write('%s\t%s\t%s\n' % (r[0], r[1], ts[r[1]][1] if r[1] in ts else '-'))
    n = lambda k: sum(1 for r in rows if r[0] == k)
    print('units: %d: %d C and %d .pi, %d S and %d .pi' % (len(rows), n('C'), n('C .pi'), n('S'), n('S .pi')))
    return 0


if __name__ == '__main__':
    if len(sys.argv) != 4: sys.exit(__doc__)
    sys.exit(main(*sys.argv[1:]))
