#!/usr/bin/env python3
"""userkept.py REPO DIR IMAGE: the user's own disk (bin/boot-user tty) tried in guests, in DIR, a place of its own; IMAGE the machine's disk as it is made now.
It says one line a trial, the same each time, and ends with 1 when one fails. A machine is typed at through a pseudo-terminal, as a person has it."""
import fcntl, hashlib, os, pty, random, re, select, shutil, signal, struct, subprocess, sys, termios, time

repo, d, image = sys.argv[1:4]
# an older image's init.ae, kept here for the trial of a disk of an older image; a changed one is refused before any boot (test/older-user-test)
if hashlib.sha256(open(repo + '/test/older-user.ae', 'rb').read()).hexdigest() != open(repo + '/test/older-user.txt').read().split()[0]:
    sys.exit('userkept: test/older-user.ae is not the file that test/older-user.txt names')
shutil.rmtree(d, ignore_errors=True); os.makedirs(d)
shutil.copy(image, d + '/prompt.img')
kept, after = d + '/kept.img', d + '/kept.img.after'
bad = 0


def say(ok, what, more=''):
    global bad
    print('%s: %s' % ('ok' if ok else 'FAIL', what), flush=True)
    if not ok: bad = 1; sys.stderr.write('%s\n%s\n' % (what, more[-3000:]))


def sha(f): return hashlib.sha256(open(f, 'rb').read()).hexdigest()


def debugfs(f, *cmds):
    for c in cmds: subprocess.run(['debugfs', '-w', '-R', c, f], capture_output=True, check=True)


def inside(f):
    """The text of the file F on the kept disk as it is on the host now, or None."""
    x = subprocess.run(['debugfs', '-R', 'cat ' + f, kept], capture_output=True, text=True)
    return None if 'File not found' in x.stderr else x.stdout


def whole_disk(): return subprocess.run(['e2fsck', '-fn', kept], capture_output=True).returncode == 0 and b'clean\n' in subprocess.run(['dumpe2fs', '-h', kept], capture_output=True).stdout.split(b'Filesystem state:')[1][:40]


class Machine:
    """`bin/boot-user tty` at a terminal of 24 lines of 100."""
    def __init__(self, shell=False, at=repo, **env):
        self.m, s = pty.openpty(); self.out = b''; self.code = None
        fcntl.ioctl(s, termios.TIOCSWINSZ, struct.pack('4H', 24, 100, 0, 0))
        def own(): os.setsid(); fcntl.ioctl(0, termios.TIOCSCTTY, 0)
        # SHELL: started from one that lives on, as a person's does; without it the terminal hangs up when the script ends
        self.p = subprocess.Popen(['bash', '-c', '"$0" tty; read -r', at + '/bin/boot-user'] if shell else [at + '/bin/boot-user', 'tty'], stdin=s, stdout=s, stderr=s, env=dict(os.environ, DIR=d, **env), preexec_fn=own)
        os.close(s)

    def read(self, t):
        if select.select([self.m], [], [], t)[0]:
            try: self.out += os.read(self.m, 65536)
            except OSError: return False
        return True

    def until(self, what, t=120):
        n, e = len(self.out), time.time() + t
        while time.time() < e:
            if what in self.out[n:]: return True
            if not self.read(.1) or self.p.poll() is not None and not select.select([self.m], [], [], 0)[0]: break
        return what in self.out[n:]

    def up(self): return self.until(b'\nuser=> ')

    def type(self, line):
        n = len(self.out); os.write(self.m, line.encode() + b'\r'); self.until(b'\nuser=> ', 60)
        return self.out[n:].decode(errors='replace').replace('\r', '')

    def end(self, keys=b'(halt)\r', t=60):
        if keys: os.write(self.m, keys)
        e = time.time() + t
        while time.time() < e and self.p.poll() is None: self.read(.05)
        while select.select([self.m], [], [], .2)[0] and self.read(0): pass
        if self.p.poll() is None: self.p.kill()
        self.code = self.p.wait(); os.close(self.m)
        return self.text()

    def text(self): return self.out.decode(errors='replace').replace('\r', '')

    def vm(self):
        """The machine's process, kdvmm of this terminal's session, and the script that started it."""
        for q in os.listdir('/proc'):
            try:
                st = open('/proc/%s/stat' % q).read().rsplit(')', 1)[1].split() if q.isdigit() else None
                if st and int(st[3]) == self.p.pid and '/vmm-bin/kdvmm' in os.readlink('/proc/%s/exe' % q): return int(q), int(st[1])
            except OSError: pass


def cut_off(b, vw=None):
    """The machine ended from outside this instant, and the script, so that nobody tidies up."""
    v, w = vw or b.vm()
    for p in (v, w): os.kill(p, signal.SIGKILL)
    gone(v)


def reported_then_cut(b, f):
    """A file written, (keep), and all of it killed when the prompt says :kept; whether the host has the file at that moment."""
    b.type('(spit "%s" "in time")' % f); os.write(b.m, b'(keep)\r'); said = b.until(b'\n:kept', 60); cut_off(b); have = inside(f); b.end(None)
    return said and have == 'in time'


def there(f): return '(println (try (slurp "%s") (catch Throwable _ "NOT THERE")))' % f


def gone(pid):
    e = time.time() + 20
    while time.time() < e and os.path.exists('/proc/%d' % pid): time.sleep(.05)


# ---- 1: kept
a = Machine(); up = a.up()
said = 'what you write is kept at (halt), at (keep) and when the editor saves, in %s; for a fresh disk, that one untouched: KEPT=0 bin/boot-user tty' % kept in a.text()
a.type('(spit "/my.ae" "(def answer 42)")'); t = a.end()
say(up and said and a.code == 0 and 'your disk is kept' in t, 'the first start says where the disk lies and how to start fresh; after (halt) it is kept', t)
b = Machine(); b.up(); got = b.type('(load-file "/my.ae") (println (inc answer))')
say('\n43\n' in got, 'the next start has the file that was written', got)
# ---- 2: two at once
c = Machine(); t = c.end(None)
say(c.code == 1 and 'another machine runs on your disk, ' + kept in t and 'KEPT=0' in t and 'Linux version' not in t, 'a second machine on the same disk is refused by name, and none starts', t)
c = Machine(KEPT='0'); c.up(); got = c.type(there('/my.ae')); f = sha(kept); c.type('(spit "/fresh" "x")'); t = c.end()
say('\nNOT THERE\n' in got and 'a fresh disk: what you write is gone at the end' in t and sha(kept) == f, 'KEPT=0 beside it: a fresh disk, which says so; the kept one untouched', t)
# ---- 3: the plug, a kill, a kill in the middle of the save
b.type('(spit "/lost" "x")'); t = b.end(b'\x1d')
say(sha(kept) == f and 'did not halt: your disk is as it was' in t, 'the plug pulled: the disk is what it was, byte for byte, and that is said', t)
b = Machine(); b.up(); got = b.type(there('/lost')) + b.type(there('/my.ae')); b.type('(spit "/lost" "x")'); v, _ = b.vm(); os.kill(v, signal.SIGKILL); t = b.end(None)
say('\nNOT THERE\n' in got and '\n(def answer 42)\n' in got and sha(kept) == f and 'did not halt' in t, 'kdvmm killed while the machine runs: the same', t)
size, cut = os.path.getsize(kept), None
for _ in range(6):                          # until the kill comes while the file is being written
    b = Machine(); b.up(); b.type('(spit "/lost" "x")'); v, w = b.vm(); os.write(b.m, b'(halt)\r'); e = time.time() + 60
    while time.time() < e:
        try:
            if os.stat(after).st_size: break
        except FileNotFoundError: pass
        if not int(time.time() * 1000) % 50: b.read(0)
    os.kill(v, signal.SIGKILL); os.kill(w, signal.SIGKILL); gone(v)       # the script too: nobody tidies up
    b.end(None); cut = os.path.getsize(after)
    if 0 < cut < size: break
    if sha(kept) != f: break
    os.remove(after)
b = Machine(); b.up(); got = b.type(there('/lost')) + b.type(there('/my.ae')); t = b.end()
say(0 < cut < size and '\nNOT THERE\n' in got and '\n(def answer 42)\n' in got and b.code == 0, 'kdvmm and the script killed in the middle of the save, the file cut short: the next start has the last whole disk', 'cut at %s of %s\n%s' % (cut, size, got))
# the script alone killed: the machine goes on, holds the disk, and what it leaves is taken at the next start
b = Machine(shell=True); b.up(); b.type('(spit "/late" "in time")'); v, w = b.vm(); os.kill(w, signal.SIGKILL); gone(w)
c = Machine(); t = c.end(None); held = c.code == 1 and 'another machine runs on your disk' in t
os.write(b.m, b'(halt)\r'); e = time.time() + 60
while time.time() < e and os.path.exists('/proc/%d' % v): b.read(.05)
b.end(b'\r')
c = Machine(); c.up(); got = c.type(there('/late')); t2 = c.end()
say(held and '\nin time\n' in got and 'the disk of your last machine, which halted, is kept' in t2, 'the script alone killed: its machine still holds the disk, and what it left after (halt) is taken at the next start', t + t2)
# the terminal closed while the machine runs, and right after (halt)
b = Machine(); b.up(); b.type('(spit "/lost" "x")'); v, w = b.vm(); f = sha(kept); os.close(b.m); b.m = os.open('/dev/null', os.O_RDWR); gone(v); b.p.wait(90); ok = sha(kept) == f
for i, wait in enumerate((None, .1, .3, .5, .8)):      # when the machine's process is gone, and so long after its last word, while its disk is being written and checked
    b = Machine(); b.up(); b.type('(spit "/closed" "in time %d")' % i); v, w = b.vm(); os.write(b.m, b'(halt)\r'); b.until(b'init: the end', 60)
    if wait is None: gone(v)
    else: b.until(b'System halted', 60); time.sleep(wait)
    os.close(b.m); b.m = os.open('/dev/null', os.O_RDWR); b.p.wait(90); ok = ok and inside('/closed') == 'in time %d' % i
b = Machine(); b.up(); b.type(there('/closed')); b.type(there('/lost')); got = b.end()
say(ok and '\nin time 4\n' in got and '\nNOT THERE\n' in got, 'the terminal closed: while the machine runs, the disk is what it was; after (halt), at five moments of the end, it is kept', got)
# ---- 4: kept in between
b = Machine(); b.up(); ok = reported_then_cut(b, '/k1'); b = Machine(); b.up(); got = b.type(there('/k1'))
say(ok and '\nin time\n' in got, '(keep): when the prompt says so the host has the file, for all is killed at that moment; the next start has it', got)
b.type('(spit "/k2" "x")'); f = sha(kept); t = b.end(b'\x1d')
say(sha(kept) == f and 'did not halt: your disk is as it was before this start' in t, 'what was written after it, and not kept, is lost with the plug', t)
b = Machine(); b.up(); os.write(b.m, b'(edit "/k3.txt")\r'); b.until(b'leaves', 30); os.write(b.m, b'typed here\x13'); ok = b.until(b'saved and kept: /k3.txt, 1 lines', 60)
os.write(b.m, b' and lost'); time.sleep(1); t = b.end(b'\x1d')
say(ok and inside('/k3.txt') == 'typed here' and 'did not halt: your disk is as the last (keep) or save in the editor left it, at ' in t, 'a save in the editor is kept, and says so; then the plug, in the open editor: only what was typed since is lost, and nothing is asked', t)
b = Machine(); b.up(); b.type('(spit "/k4" "4")'); b.type('(keep)'); b.type('(spit "/k5" "5")'); v, w = b.vm(); os.close(b.m); b.m = os.open('/dev/null', os.O_RDWR); gone(v); b.p.wait(90)
say(inside('/k4') == '4' and inside('/k5') is None and whole_disk(), 'the terminal closed after a (keep): the disk is as that left it')
random.seed(1); bad_at, partial = [], 0
for i in range(12):                         # killed somewhere in a keeping: before it, while the file is written or checked, after it
    b = Machine(); b.up(); b.type('(spit "/n" "%d")' % (2 * i)); b.type('(keep)'); b.type('(spit "/n" "%d")' % (2 * i + 1)); b.type('(spit "/n%d" "%d")' % (i, i)); vw = b.vm(); os.write(b.m, b'(keep)\r')
    if i < 6:                               # as the file is being written
        e = time.time() + 20
        while time.time() < e and not (os.path.exists(after) and os.path.getsize(after)): pass
    else: time.sleep(random.random() * .4)
    cut_off(b, vw); size_ = os.path.getsize(after) if os.path.exists(after) else None; partial += size_ is not None and size_ < size
    time.sleep(.5)                          # the host's part of it may still end
    if not (whole_disk() and (inside('/n'), inside('/n%d' % i)) in ((str(2 * i), None), (str(2 * i + 1), str(i)))): bad_at.append(i)
    b.end(None)
b = Machine(); b.up(); got = b.type(there('/n')); b.end()
say(not bad_at and partial and re.search(r'\n2[23]\n', got), 'killed in the middle of a (keep), twelve times, some with the file cut short: the disk is always the last one kept or the new one, whole', '%s %s %s' % (bad_at, partial, got))
b = Machine(); b.up(); os.mkdir(after); f = sha(kept); got = b.type('(spit "/k6" "6") (keep)'); ok = 'not kept: the host could not write its file' in got and sha(kept) == f; os.rmdir(after)
got += b.type('(def in (java.io.FileInputStream. "/k6")) (rm "/k6")') + b.type('(keep)'); ok = ok and 'not kept: a file that was removed is still open' in got and sha(kept) == f
got += b.type('(.close in)') + b.type('(keep)'); ok = ok and got.rstrip().endswith(':kept\nuser=>') and sha(kept) != f; t = b.end()
say(ok, 'a (keep) that fails, on the host or for a removed file still open, says why, the disk is as before; the next one keeps', got)
b = Machine(KEPT='0'); b.up(); got = b.type('(keep)'); b.end()
say('this machine has a fresh disk: nothing on it stays' in got, '(keep) on a fresh disk says that nothing stays', got)
# ---- 5: other disks
whole = open(kept, 'rb').read(); f = sha(kept)


def refused(why, name):
    f = sha(kept); m = Machine(); t = m.end(None)
    say(m.code == 1 and "your disk can't be used, " + why in t and 'KEPT=0' in t and 'Linux version' not in t and sha(kept) == f, name + ': refused by name, no machine starts, the file left as it is', t)
    open(kept, 'wb').write(whole)


subprocess.run(['tune2fs', '-L', 'demo-kept-0', kept], capture_output=True, check=True)
refused("it is of another version of the machine: its label is 'demo-kept-0'", 'a disk of an older form')
shutil.copy(image, kept); refused("it is of another version of the machine: its label is 'user'", 'a disk that is none of these')
os.truncate(kept, size // 2); refused('it is', 'a disk cut short')
open(kept, 'wb').write(b'no disk at all\n' * 100); refused('it is no whole ext2 disk', 'a file that is no disk')
debugfs(kept, 'set_super_value state 0'); refused('the machine that wrote it did not halt', 'a disk of a machine that did not halt')
debugfs(kept, 'clri /my.ae'); refused('e2fsck finds faults in it', 'a disk with a fault')
# an older image's: the machine's files as they were (test/older-user.ae: no words, no editor), the user's file with them
old = d + '/old.ae'
shutil.copy(repo + '/test/older-user.ae', old)
debugfs(kept, 'rm /init.ae', 'write %s init.ae' % old, 'set_inode_field /init.ae mtime 0', *('rm /' + f for f in ('words.ae', 'editor.ae', 'prompt.ae', 'serve.ae', 'net.ae', 'web.ae')))
b = Machine(); b.up(); got = b.type('(println (count (filter #{"my.ae" "words.ae" "editor.ae"} (map :name (ls "/")))))') + b.type(there('/my.ae')); t = b.end()
say("the machine's own files on your disk are the new ones: init.ae words.ae editor.ae prompt.ae serve.ae net.ae web.ae" in t and '\n3\n' in got and '\n(def answer 42)\n' in got and b.code == 0, "a disk of an older image: the demo's files made new, and said; the user's stay; it works", t)
b = Machine(KERNEL='b4c'); b.up(); got = b.type(there('/my.ae')); b.type('(spit "/other" "from B4c")'); b.end()
b = Machine(); b.up(); got += b.type(there('/other')); b.end()
say('\n(def answer 42)\n' in got and '\nfrom B4c\n' in got, "a disk of another kernel's machine (B4's, then B4c's, then B4's): it works", got)
# the user's own change of a file of the machine's
b = Machine(); b.up(); b.type(r'(spit "/words.ae" "\n(def mine 7)\n" :append true)'); b.end()
b = Machine(); b.up(); got = b.type('(println words/mine)'); t = b.end()
say("as you changed them, not the machine's: words.ae" in t and '\n7\n' in got, "a file of the demo's that the user changed stays, and is named", t + got)
r = subprocess.run([repo + '/bin/boot-user', 'kept-renew'], env=dict(os.environ, DIR=d), capture_output=True, text=True)
b = Machine(); b.up(); got = b.type('(println (some? (resolve (symbol "words" "mine"))) (.contains (slurp "/words.ae.yours") "mine 7"))'); t = b.end()
say(r.returncode == 0 and '\nfalse true\n' in got and 'as you changed' not in t, "kept-renew: the demo's in its place, the user's beside it", r.stdout + r.stderr + t)
# ---- 6: what is recorded starts fresh, whatever the user's disk holds
b = Machine(); b.up(); b.type('(spit "/note" "typed before")'); b.type(r'(spit "/words.ae" "(broken")'); b.end(); f = sha(kept)
r = subprocess.run([repo + '/bin/boot-user', 'run'], env=dict(os.environ, DIR=d, KEPT='1'), capture_output=True, text=True)
say(r.returncode == 0 and bool(re.search(r'the session is results/user/(alp/)?session\.txt', r.stdout)) and sha(kept) == f, "the recorded session passes beside a kept disk whose words don't load, and doesn't touch it", r.stdout + r.stderr)
b = Machine(); up = b.up(); t = b.end(None)
say(not up and 'Kernel panic' in t and 'stops it from starting: bin/boot-user kept-renew' in t and sha(kept) == f, 'the control: that disk itself does not start; the way out is said', t)
r = subprocess.run([repo + '/bin/boot-user', 'kept-renew'], env=dict(os.environ, DIR=d), capture_output=True, text=True)
b = Machine(); b.up(); got = b.type(there('/note')) + b.type('(println (count (ls "/words.ae.yours")))'); b.end()
say('\ntyped before\n' in got and '\n1\n' in got, 'after kept-renew it starts, with all that was written', r.stdout + r.stderr + got)
r = subprocess.run([repo + '/bin/boot-user', 'kept-reset'], env=dict(os.environ, DIR=d), capture_output=True, text=True)
say(r.returncode == 0 and not os.path.exists(kept), 'kept-reset forgets it', r.stdout + r.stderr)


# ---- 7: the trials see a fault: boot-user with one rule taken out
def faulty(a, b):
    at = d + '/faulty'; shutil.rmtree(at, ignore_errors=True); os.makedirs(at + '/bin')
    for x in os.listdir(repo):
        if x not in ('bin', '.tmp', '.git'): os.symlink(repo + '/' + x, at + '/' + x)
    for x in os.listdir(repo + '/bin'):
        if x != 'boot-user': os.symlink(repo + '/bin/' + x, at + '/bin/' + x)
    t = open(repo + '/bin/boot-user').read(); assert t.count(a) == 1, a
    with open(at + '/bin/boot-user', 'w') as f: f.write(t.replace(a, b))
    os.chmod(at + '/bin/boot-user', 0o755); return at


b = Machine(); b.up(); b.end(); f = sha(kept)
b = Machine(at=faulty("grep -q '^Filesystem state: *clean$' <<< \"$h\"", 'true')); b.up(); b.type('(spit "/lost" "x")'); time.sleep(6); t = b.end(b'\x1d')
say(sha(kept) != f, 'the control: without the question whether the machine halted, a pulled plug changes the disk', t)
subprocess.run([repo + '/bin/boot-user', 'kept-reset'], env=dict(os.environ, DIR=d), capture_output=True)
b = Machine(at=faulty('kept_adopt || exit 1 ;;', '(sleep 3; kept_adopt) > /dev/null 2>&1 & ;;')); b.up(); ok = reported_then_cut(b, '/early'); time.sleep(4)
say(not ok, 'the control: a (keep) that is reported before the host has the bytes: at that moment the file is not there')
b = Machine(); b.up(); c = Machine(at=faulty('flock -n 7 ||', 'true ||')); up = c.up(); c.end(); b.end()
say(up, 'the control: without the lock a second machine starts on the same disk')
b = Machine(); b.up(); b.type(r'(spit "/words.ae" "\n(def mine 7)\n" :append true)'); b.end()
b = Machine(at=faulty('"$date" != 00000000', '"$date" = no')); b.up(); got = b.type('(println (some? (resolve (symbol "words" "mine"))))'); b.end()
say('\nfalse\n' in got, "the control: without a look at its date, the user's change of a file of the demo's is lost", got)
shutil.rmtree(d)
sys.exit(bad)
