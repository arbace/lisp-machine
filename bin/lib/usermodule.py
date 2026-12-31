#!/usr/bin/env python3
"""What a module of alp's kernel needs of it, for the disk of Arbace as process 1 (bin/boot-user module; plan/USER.md, step 2.4).

  usermodule.py BUILD SRC OUT     BUILD, alp's build tree (work/VERSION/alp/a/out), SRC the sources it was made of: OUT/linux gets the headers of SRC that ext2's
                                  units and .module-common.c read, by Kbuild's own lists, OUT/build the made ones and Module.symvers' names with their CRCs,
                                  OUT/module.edn the options of a module's unit. All of it is the kernel's: it goes to the disk, never into the repository.
"""
import glob, os, re, shutil, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from userkernel_opts import opts, READ_OPTS

build, src, out = os.path.realpath(sys.argv[1]), os.path.realpath(sys.argv[2]), sys.argv[3]
files = {'include/generated/autoconf.h'}
for c in glob.glob(build + '/fs/ext2/.*.o.cmd') + [build + '/..module-common.o.cmd']:
    m = re.search(r'^deps_\S+ :=(.*?)\n\n', open(c).read(), re.S | re.M)
    if m: files.update(x for x in m[1].split() if x.endswith('.h') and not x.startswith(('$(', 'include/config/')))
n = 0
for f in sorted(files):
    a = os.path.join(build, f)
    to = out + ('/linux/' + os.path.relpath(a, src) if a.startswith(src + '/') else '/build/' + f)
    os.makedirs(os.path.dirname(to), exist_ok=True)
    shutil.copyfile(a, to); n += os.path.getsize(a)
comp = re.search(r'^savedcmd_\S+ := (.*)$', open(build + '/fs/ext2/.super.o.cmd').read(), re.M)[1].partition(' ; ')[0]
o = [x for x in opts(comp, src) if 'KBUILD_' not in x and 'fs/ext2' not in x]
q = lambda s: '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'
open(out + '/module.edn', 'w').write('[' + ' '.join(map(q, READ_OPTS.split() + o)) + ']\n')
with open(out + '/Module.symvers', 'w') as t:
    for l in open(build + '/Module.symvers'):
        f = l.rstrip('\n').split('\t')
        if f[2] == 'vmlinux': t.write('%s\t%s\n' % (f[0], f[1]))
print('usermodule: %d files, %d bytes, %d names' % (len(files), n, sum(1 for _ in open(out + '/Module.symvers'))))
