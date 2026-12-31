#!/usr/bin/env python3
"""The kernel's sources and their index for the disk of Arbace as process 1 (bin/boot-user kernel; plan/USER.md, "Its own kernel").

  userkernel.py BUILD SRC OUT CC [IMAGE [LAID]]
                                     BUILD, a reference's build tree (work/VERSION/b4/a/out), SRC the sources it was made of: OUT/linux gets every file of SRC
                                     that a C unit of BUILD's vmlinux read, by Kbuild's own lists (.NAME.o.cmd), OUT/build the made ones, and OUT/index.edn
                                     the units: {ID {:source :by :opts :functions [[NAME ADDRESS BYTES] ...]}}, the addresses those of BUILD's vmlinux.
                                     IMAGE: of this vmlinux, a kernel of the same sources and configuration; LAID: the objects it was linked of, a tree
                                     laid out as BUILD's. A unit whose object there is not BUILD's says who compiled it, by that object. All of it is
                                     the kernel's: it goes to the store and to the disk made of it, never into the repository.
"""
import os, re, shutil, subprocess, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from userkernel_opts import opts, READ_OPTS


def nm(*a): return subprocess.run(['nm', *a], capture_output=True, text=True, check=True).stdout.splitlines()


def compiler(o):
    """Who made the object, as it says itself; what Arbace's own back end writes says nothing (no .comment), what gcc writes does."""
    t = subprocess.run(['readelf', '-p', '.comment', o], capture_output=True, text=True, check=True).stdout
    who = ', '.join(dict.fromkeys(x.strip() for x in re.findall(r'^  \[ *[0-9a-f]+\]  (.*)$', t, re.M)))
    return who or 'Arbace, its own back end'


def main(build, src, out, by, image=None, laid=None):
    build, src = os.path.realpath(build), os.path.realpath(src)
    read_opts = READ_OPTS.split()
    at = {}                              # name: its addresses in the image
    for l in nm('-S', image or build + '/vmlinux.unstripped'):
        f = l.split()
        if len(f) == 4 and f[2] in 'tTwW': at.setdefault(f[3], []).append((int(f[0], 16), int(f[1], 16)))
    files, units, lost = {'include/generated/autoconf.h'}, [], 0      # the one header Kbuild's lists leave out (fixdep)
    for o in subprocess.run(['ar', 't', 'vmlinux.a'], cwd=build, capture_output=True, text=True, check=True).stdout.split():
        o = os.path.relpath(os.path.join(build, o), build)
        d, b = os.path.split(o)
        t = open('%s/%s/.%s.cmd' % (build, d, b)).read()
        m = re.search(r'^source_\S+ := (\S+)', t, re.M)
        if not m or not m[1].endswith('.c'): continue
        deps = re.search(r'^deps_\S+ :=(.*?)\n\n', t, re.S | re.M)
        files.add(m[1])
        files.update(x for x in deps[1].split() if x != '\\' and not x.startswith(('$(', 'include/config/')) and not x.endswith(')'))
        comp = re.search(r'^savedcmd_\S+ := (.*)$', t, re.M)[1].partition(' ; ')[0]
        fns = []
        theirs = os.path.realpath('%s/%s' % (laid or build, o))
        for l in nm('-S', '--defined-only', theirs):
            f = l.split()
            if len(f) != 4 or f[2] not in 'tTwW': continue
            # of a static name several units have, the one of this size, when there is one alone
            a = [x for x, n in at.get(f[3], []) if n == int(f[1], 16)]
            if len(a) != 1: lost += 1
            fns.append((f[3], a[0] if len(a) == 1 else None, int(f[1], 16)))
        units.append((o[:-2], m[1].replace(src + '/', ''), read_opts + opts(comp, src), fns, None if theirs == os.path.realpath('%s/%s' % (build, o)) else compiler(theirs)))
    for f in sorted(files):
        a = os.path.join(build, f)
        to = out + ('/linux/' + os.path.relpath(a, src) if a.startswith(src + '/') else '/build/' + f)
        os.makedirs(os.path.dirname(to), exist_ok=True)
        shutil.copyfile(a, to)
    q = lambda s: '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'
    with open(out + '/index.edn', 'w') as f:
        f.write('{:by %s\n :units {\n' % q(by))
        for i, s, o, fns, who in units:
            f.write('%s {:source %s%s :opts [%s] :functions [%s]}\n' % (q(i), q(s), ' :by ' + q(who) if who else '', ' '.join(map(q, o)),
                    ' '.join('[%s %s %d]' % (q(n), '"%016x"' % a if a is not None else 'nil', z) for n, a, z in fns)))
        # a unit of our own, no part of the kernel
        f.write('}\n :own {"own" {:source "/src/own.c" :opts ["-std=gnu11" "-ffreestanding"] :functions []}}}\n')
    if laid: print('userkernel: %d units by another compiler than the reference\'s' % sum(1 for u in units if u[4]))
    print('userkernel: %d units, %d functions (%d without an address of their own), %d files, %d bytes' % (len(units), sum(len(u[3]) for u in units), lost, len(files),
          sum(os.path.getsize(os.path.join(build, x)) for x in files)))


main(*sys.argv[1:])
