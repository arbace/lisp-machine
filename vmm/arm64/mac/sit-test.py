# sit-test.py DIR: sit.sh of the unpacked package DIR on a pseudo-terminal: a line typed at the prompt is answered and echoed once, Ctrl-] ends the machine, and the
# terminal is afterwards as it was; also when the program dies, and when the script is told to stop.
import os, pty, select, signal, subprocess, sys, termios, time

d = sys.argv[1]


def play(what, steps, status, limit=900):
    m, s = pty.openpty()
    was = termios.tcgetattr(s)
    p = subprocess.Popen(["bash", os.path.join(d, "sit.sh")], stdin=s, stdout=s, stderr=s, start_new_session=True)
    said, end, raw = b"", time.time() + limit, False
    while p.poll() is None and time.time() < end:
        if select.select([m], [], [], 0.2)[0]:
            said += os.read(m, 4096)
        raw = raw or not termios.tcgetattr(s)[3] & termios.ECHO
        if steps and steps[0][0] in said:
            steps.pop(0)[1](m, p)
    while select.select([m], [], [], 0.2)[0]:
        said += os.read(m, 4096)
    now = termios.tcgetattr(s)
    if p.poll() is None:
        os.killpg(p.pid, signal.SIGKILL)
    if p.returncode != status or steps or now != was or not raw:
        sys.exit("sit-test: FAIL: %s: status %s, %d steps left, the terminal %s, raw meanwhile %s\n%s"
                 % (what, p.returncode, len(steps), "as before" if now == was else "changed", raw, said[-2000:].decode("latin1")))
    print("sit-test: %s: as it must be" % what)
    return said


keys = lambda b: lambda m, p: os.write(m, b)
said = play("a line and Ctrl-]", [(b"user=> ", keys(b"(+ 40 2)\r")), (b"\n42\r\n", keys(b"\x1d"))], 0)
if said.count(b"(+ 40 2)") != 1:
    sys.exit("sit-test: FAIL: the line stands there %d times" % said.count(b"(+ 40 2)"))
with open(os.path.join(d, "second"), "w") as f:
    f.write("#!/bin/bash\necho here\nsleep 1\nkill -9 $$\n")
play("the program dies", [], 137)
with open(os.path.join(d, "second"), "w") as f:
    f.write("#!/bin/bash\necho here\nexec sleep 3\n")
play("the script is told to stop", [(b"here", lambda m, p: os.kill(p.pid, signal.SIGTERM))], 1)
