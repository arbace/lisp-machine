# The Claude Code program in a machine

The machine's application is to be the Claude Code program (`claude`), beside Arbace. This page is the first state: the program runs in a machine of its own, on Alpine's files, put in by its own installer.
The program is closed source. Neither it, its installer's text nor Alpine's packages are in this repository, and none of them counts as held in forms.

    bin/boot-user claude             a machine with the internet, five hosts, and you at its console; the disk stays. It is made first, by `bin/boot-claude disk` (without one the script says where)
    bin/boot-user claude-reset       that disk deleted, and a sign-in with it
    GUEST_INIT=arbace bin/boot-user claude      the same machine and disk with Arbace as its first program (below)
    bin/boot-claude disk FILE [PROGRAM] | session FILE NAME DIR | tty FILE       a disk of your own, without a network
    GUEST_SHELL=arbace bin/boot-claude tty FILE                                  the same with Arbace's prompt at the console: (sh "claude"). GUEST_INIT=arbace goes here too
    bin/boot-claude online FILE NAME DIR                                         a session typed by a script, with the internet, watched by strace

## The machine

- **The kernel**: Alpine's configuration by gcc. Memory 4 GiB, one processor; `CPUS=2` gives two, up to 4.
- **The disk**: an ext4 of 8 GiB, sparse, read and written in place (`plan/LASTING.md`). On it 27 packages as this host has them installed: busybox, musl, bash, curl, git, the certificates, and what they need. `bin/lib/alpine-root.ae` takes a file only when its digest
  is the one in apk's database; nine files of `/etc` that differ on this host stay out, and the ones needed are written anew.
- **The start** (`init/claude/`): busybox's init, no services. At the console the user `lisp`, not root and without a password; root is locked. When that user leaves, the machine is off. Arbace is there as `/arbace`, and is the console's shell where the start says so (below).
- **The network**: only in `person` and `online`, by the monitor and the list of `plan/SERVE.md`: five names, port 443. What the list can't do is said there.

## What was tried, on 2026-12-31, release 2.1.358

- **Without a network**, with a copy of the program of this host: `--version` in 0.08 s, `--help`, `doctor`. Its screen at 34 lines of 110: true colours, arrows, umlauts, two lines pasted, the menu, Ctrl-C once and twice, Ctrl-Z and `fg` at another width, a command by its own shell.
- **The installer**, as its page gives it, but saved and read before it was run, once, as the user `lisp`: one host, `downloads.claude.ai`, five connections, 317.8 MB in, 30 s in all, the download itself 13 s at most. The program has the digest of the manifest. Outside the home it left a
  socket's directory in `/tmp`.
- **Not tried**: `claude` with the network. That begins with a sign-in, and the sign-in is the user's.

## From Arbace's prompt

In bash the word `arbace` gives Arbace's prompt, and `(halt)` there comes back to bash. `GUEST_SHELL=arbace bin/boot-user claude` (the kernel's word `lispm.shell=arbace`) starts with it in the place of bash, and `(halt)` ends the machine. Without the word it is bash, as before.

Ctrl-D on an empty line of the first prompt does as `(halt)`, unless a program of `(jobs)` is still there; then it says so. As the machine's first program Arbace doesn't heed it. However the prompt ends, the terminal is set back as it was: `init/claude/arbace` stays behind it for that,
since after a kill Arbace can't, and Arbace itself does it where it was started without that script. Until 2026-12-31 nobody did: bash then took what was typed and didn't show it, and `reset` helped. `init/claude/leave.session` leaves the prompt in each way and has what is typed after it seen.

At its first start Arbace lays some files of its own in `~/.cache/arbace`.

    user=> (sh "claude")          the program has the terminal until it ends; its exit status is the value
    user=> (sh "git log | head")  any line for the shell; (sh) alone is a shell
    user=> (jobs)  (fg)           what runs or is stopped; go on with it

| key, while a program has the terminal | |
|---|---|
| Ctrl-X | the other prompt of the same Arbace; the program goes on. Ctrl-X there comes back, and the program is told the window's size and draws itself anew |
| Ctrl-X twice, within a third of a second | one Ctrl-X for the program (Claude Code has key sequences that begin with it) |
| Ctrl-Z | stops the program and gives the prompt back; `(fg)` |
| all others, Ctrl-C among them | the program's |

What you type while a program leaves the screen, at its end, at Ctrl-Z and at Ctrl-X, is lost. A terminal answers questions that a program puts to it, and such an answer, coming after the program has gone, would be typed at Arbace's prompt and evaluated. So the prompt asks one more, for the cursor's
place, and drops all keys that come before the answer; where a terminal gives none, after half a second.

The first of these is said once, before the first program. How it is done (`init/program.ae`, `init/pty.ae`): the prompt alone reads the console. The program gets a pseudo-terminal, and a shell above it that gives it the terminal as a job; for a program
at the head of a session Linux ignores Ctrl-Z. What it writes goes to the line as the bytes it wrote. What it switched on (the other screen, pasting, the mouse, the keyboard's ways, a hidden cursor) is noted, undone when the prompt comes back, and said again on return.
When the program ends, a child that it leaves behind doesn't hold the prompt: its terminal is closed after a fifth of a second.

Tried on 2026-12-31, without a network, on a disk of its own: `init/claude/arbace.session`; and the program's screen at 34 lines of 110, by a script that reads the screen as a terminal would show it: umlauts, arrows, Ctrl-X to the other prompt and back to the same screen, Ctrl-X
twice, Ctrl-Z, `(jobs)`, `(fg)`, Ctrl-C twice, `(halt)`. On a host: `bin/user-prompt`, with thirteen planted faults (`--controls`).

The words that change files, `(mkdir "w")` or `(rm "x")`, refuse here, for they act only where Arbace is process 1; `(sh "mkdir w")` does it. `(sh "claude" :in "w")` begins in that directory.

### Arbace as the first program

A way of its own, chosen by a word at the start. Without the word it is Alpine's init and bash, as described above, and that stays the ordinary start.

    GUEST_INIT=arbace bin/boot-user claude      from the host's shell
    user=> (sh "claude")                        the program, as lisp; :in "w" behind it begins in that directory
    user=> (sh)                                 a shell, as lisp
    user=> (mkdir "w") (edit "w/a.txt")         files, as lisp
    user=> (as-root (spit "/etc/motd" "hi\n"))  a file, as root
    user=> (sh "ls /root" :as "root")           a program, as root
    user=> (halt)                               the end

There is no Alpine's init and no login: the first root in memory brings the disk's files up to date (below), mounts it and starts Arbace on it, `init/user.ae`, as process 1 (the kernel's word is `lispm.init=arbace`). The same disk can be started either way, in turns.

**The prompt is root**, by decision (2026-12-31): what is typed there has all rights, as on Arbace's own disk (`plan/USER.md`), and whoever has the console has the machine. Programs started from it, Claude Code among them, run as the ordinary user `lisp` and have no way to become root. The line is drawn between Arbace and the programs, and it is drawn by `init/who.ae`:

- **A program** is the user `lisp`, of no other group, unless `(sh "..." :as "root")` says so. Its environment is made new, `~/.profile` read; its terminal is its own, and it has no other descriptor, before Ctrl-Z and `(fg)` and after. It can't write Arbace, its files, the system's or the kernel's settings, can't open the console, the disk
  or process 1's memory, and can't send process 1 a signal. Nothing on that disk raises a program's rights (`nosuid`).
- **The prompt's own work on files** is `lisp`'s too, `(spit)`, `(mkdir)` and the editor among it: what it makes at home is theirs, and a link that a program planted there doesn't lead root's hand to another place. `(as-root (spit "/etc/motd" "hello\n"))` is the deliberate way. So are the threads of `(future)`, `(send)` and
  `(send-off)`. **A thread made otherwise, `(Thread. f)`, is root's in all**, and so is what a `go/func` begins.
- **A service**, `(serve ...)`, is `lisp`'s as well; `:as "root"` behind its words.
- **There is no sudo.** What needs root the person does at the other prompt, while the program waits.

All this guards against slips and planted links. **It is no wall against code evaluated at the prompt**: `(load-file "w/x.ae")` runs what stands in that file, whoever wrote it, with everything that process 1 may; `(sh "/arbace w/x.ae")` runs it as `lisp`.

Tried in the machine: `init/claude/first-program.session`, whose last line lists what does not hold, and in it `init/claude/reach`, some 57 tries of a program at what it must not reach; as root 54 of them succeed. Six faults planted in copies, a machine for each, were told by it: files worked on as root, futures too, a service or a program as root, a program that gets the console's descriptor, a disk without `nosuid`.

A useful session, by the script that reads the screen: a git repository made at the prompt, `(sh "claude" :in "w")`, its own shell line with `git diff`, `git commit`, `/tmp`; `touch /etc/x` refused, no `sudo`; the window made smaller and larger while nothing was typed; what it left, at the prompt. `claude doctor` calls its
search whole (the ripgrep within it). What its tools do when the model asks for them needs a sign-in, and is untried here.

With the internet this way is not tried. With the card and the outside that is invented in the monitor (`NET=inside bin/boot-claude session`) a program of `lisp` finds its way out as in the ordinary start; the list of five names is the monitor's, and is the same for both.

**The end.** `(halt)` ends all programs, closes what Arbace itself still has open for writing on the disk, by name, and makes the disk read-only, which leaves it clean. Until 2026-12-31 one open file at the prompt kept it writable, and the journal had to put it in order at the next start. If the kernel refuses all the same, the file system is
held still, which leaves it whole too; if that fails as well, a line in capitals says so. A machine that ends without closing its disk, by Ctrl-], by a kill or by `reboot -nf`, is told on the host in one line. A restart that the guest asks for ends the machine as a power-off does.

Tried on 2026-12-31, each on a disk of its own and without the internet: `init/claude/first-program.session` on a disk of an earlier version, the update in the same start, with everything a program of `lisp` tried to become root refused, and a file left open at `(halt)`; the program's start at the prompt with a second prompt beside it;
the end with a swap file on the disk, which the kernel won't make read-only, and then also with nothing left to hold it still by; `reboot -nf`. e2fsck found the disk clean but in the last two, where the machine or the host said so.

### The window's size

A window that changes its size: a serial line has no word for it, so the prompt asks for it as programs ask a terminal, by DEC's mode 2048 (`ESC [ ? 2048 h`), while a program is in front. The monitor, which sits at the host's terminal, answers with `-tty`: `ESC [ 48 ; lines ; columns ; ...t`, once and at
each change, and the program is told as on any terminal (SIGWINCH). A guest that doesn't ask, bash among them, is told nothing: `size` there.

## A disk made by an earlier version

The disk stays, the scripts change. So the first root in memory brings this repository's own files with it, sixteen that a machine needs beside Alpine's (`bin/boot-claude`, `ours`), and `init/claude/update` compares them by their digests with the disk's, once at each start, before anything of the disk runs:

- All as they should be: nothing is said, nothing is written.
- Missing, or a version that `init/claude/older` lists: the new ones are written beside their places, read back, and only when all are there each is renamed into its place. One line says so. The one that was replaced stays as `NAME.before-` and the first eight digits of its own digest (the version of 31 December wrote `NAME.before-0101`).
- Anything else in one of those places, one line more by hand for instance: none of the newer files is put on the disk, for they belong together; one line names the file, and the machine starts as it did. What was changed or added elsewhere on the disk doesn't matter to it, and stays.
- Alpine's commands in Arbace's forms come with them ([COMMANDS.md](COMMANDS.md)): their program has its version in its name, and of the links to it only those that are missing or lead to another version of ours are made anew. One that has this version's name and other bytes is damaged and is replaced, the damaged one kept beside it.
- What came with the start is held to digests that were taken when it was put together; if it isn't whole, nothing is written. A link in the place of one of the folders counts as changed by somebody: from the first root it would lead elsewhere.
- Modes: a disk made by an earlier version has them by the umask of who made it, and by umask 000 any program in the machine could write to `/etc/passwd`. Of the sixteen files, their folders, the commands' program and the three folders of the commands' forms, where they are real ones and root's, one that others may write or the user can't read gets the mode of a new disk, and so do `passwd`, `group`, `fstab`, `hosts`, `hostname`, `resolv.conf` and `shells` in `/etc`; `securetty` loses the right of others to write. Each is said in a line, at the start where it happens, and no other file's mode is looked at. A disk is made the same by any umask now. Tried by `test/disk-update-test`, without a guest.
- Right before the first write, and again before the first rename: the file system must be mounted for writing, marked clean, and without an error that the kernel has counted. If not, or if there is no room, nothing is changed and one line says why.

Nothing under `/home` is looked at, no account, no password. A start that is broken off leaves at each place the old file or the new one, whole; the next one does the rest. An earlier checkout starts the same disk before and after.
A disk that is in use is refused before anything is written: every monitor holds its disk's file by a lock. What a person's machine leaves beside its disk is now `claude.img.run.log` and the like, apart from an earlier checkout's `claude.img.log`.
Whoever changes one of the sixteen files adds the digest of the version before to `init/claude/older`. `test/older-disk-test`, a line of `bin/check`, demands it for every version in `init/claude/published`; before a publication `test/older-disk-test --line NAME >> init/claude/published` adds the new one's line, and `--published` says whether that was done. An earlier checkout, started on a disk that a later one has updated, says that it doesn't know the files, changes nothing, and starts. Where nothing but Alpine's commands differs between the two, it leads their links back to its own version, and the later one leads them forward again.

Tried on 2026-12-31 on disks made for it by earlier checkouts, without a network: see the commit. A person's own disk is in no trial.

## The sign-in

`claude` shows an address. It is opened in the browser of your own computer, where the checks of the sign-in's pages run too, and the code you get is pasted at the console. According to the program's documentation the credentials then lie in `~/.claude/.credentials.json` on the machine's disk, mode 0600,
and `/logout` deletes them. The disk is a file of the store, `kept/claude.img`, mode 0600; the scripted steps refuse to take it, and no transcript of what you type is kept. What stays beside it is `claude.img.run.log`, the connections by name, address and bytes.

`~/.profile` sets five variables that the documentation names: `DISABLE_TELEMETRY`, `DISABLE_ERROR_REPORTING`, `DISABLE_AUTOUPDATER`, `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC`, `CLAUDE_CODE_DISABLE_OFFICIAL_MARKETPLACE_AUTOINSTALL`. The effect of the first, third and fourth was seen in `doctor`'s words. They are yours to
undo there.

## What is known to be missing

- In bash a window made larger or smaller is not noticed, for a serial line has no word for it: Ctrl-Z, then `size`, then `fg`. From Arbace's prompt it is (above).
- What a second processor is worth for a whole session with it: not known. For a start of the program nothing (`plan/MONITOR.md`).
- Pages of other sites: the machine can't reach them.
- To come: a working session with a repository in the machine.
