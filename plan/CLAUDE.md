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

## The same machine on arm64

`bin/boot-claude` on an arm64 host makes the same disk of that host's packages and starts it by `bin/vmm64` on its processor in software. One text serves both; what the two have apart (the C library's name, the console, the modules, the monitor and its words) stands in one place of the script.
There is one processor, 2 GiB (`USER_MEM`, 64512 MiB at most), and no way out yet: `online` and `person` refuse. Alpine's commands in Arbace's forms aren't on this disk yet, neither the program nor the word `(commands)`.

    VMM64_LINUX=... VMM64_MODULES=... VMM64_ARBACE=... bin/boot-claude session FILE small DIR      bash, git, busybox, curl's help; no network
    NET=inside ... bin/boot-claude session FILE inside DIR                                         curl and git by name against the outside that is invented in the monitor
    bin/boot-claude pack FILE OUT; sh bin/lib/disk-unpack OUT FILE                                 a new disk as it can be carried: its blocks of 64 KiB that aren't zero, and where they go

**What is on a disk is read back**, for both machines, before the disk is given out (`bin/lib/claude-disk.ae`): each file is one of the packages', by apk's checksum, mode and owner, or the very one that our scripts write; every other byte of the image is searched for this host's names, addresses and
directories, for keys and for mail addresses. What is nobody's must be zero: each free block, the journal, the inodes without a name; and the file system says nothing of itself but what our script gives it. A copy of Claude Code's program is held to the file that it was copied from, and not searched.
The same files at the same time (`DISK_TIME`, else now) make the same disk, to the byte.

**`pack` takes a new disk alone.** It refuses the kept one, by whatever name, and one that a machine runs on; it judges the disk again, then makes it anew from the packages' files at the time that the disk gives as its own and compares every byte, so what the judge doesn't look at (a time, the slack behind a name) is told too; and the
packages must be those of `init/claude/packages-aarch64`, name, version and checksum, 27 of them, which somebody has looked at. After an `apk upgrade` it refuses until somebody has looked again. There is no such list for x86-64 yet, so nothing is packed there. `disk-unpack` holds the list of places to its own sum, never takes the place
of a disk that is there or comes meanwhile, says when there is no room, and leaves nothing half done.
`bin/boot-claude check` plants 33 things that the two must tell, and a program, a package and a version; `test/claude-pack-test` refuses 17 more. `FILE.packages` beside the disk names each package, its version, its licence and its checksum.

Tried on 31 December 2026, in software, 1 GiB: `small` (31 s from the host's start to the end), `inside` (2 min 36 s, 64 MiB by https among it), and `init/claude/first-program.session` with Arbace first: all 13 of its statements hold, 13 min 28 s, 12 min of them to the prompt.
A disk of 4,032 MiB is 11.2 MB as `pack` leaves it, and comes out again to the byte, sparse, in a second. On a Mac `disk-unpack` is untried. What is refused stands by its name in `DIR/inside.log`.
The invented outside answers HTTP/1.0 only (`curl -0`), and has no repository: `git` gets as far as the server's 404, with the certificate judged.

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
twice, Ctrl-Z, `(jobs)`, `(fg)`, Ctrl-C twice, `(halt)`. On a host: `bin/user-prompt`, with eighteen planted faults (`--controls`).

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

Tried in the machine: `init/claude/first-program.session`, whose last line lists what does not hold, and in it `init/claude/reach`, some 60 tries of a program at what it must not reach; as root nearly all of them succeed. Two things are open there and are said, not counted: io_uring, and user namespaces; within a namespace a program is called root and may mount, so the disk, `/dev/mem`,
process 1, `/etc/shadow` and the kernel's switches are tried from there too. Six faults planted in copies, a machine for each, were told by it: files worked on as root, futures too, a service or a program as root, a program that gets the console's descriptor, a disk without `nosuid`.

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

The disk stays, the scripts change. So the first root in memory brings this repository's own files with it, sixteen that a machine needs beside Alpine's (`bin/lib/claude-files.ae`, `ours`), and `init/claude/update` compares them by their digests with the disk's, once at each start, before anything of the disk runs:

- All as they should be: nothing is said, nothing is written.
- Missing, or a version that `init/claude/older` lists: the new ones are written beside their places, read back, and only when all are there each is renamed into its place. One line says so. The one that was replaced stays as `NAME.before-` and the first eight digits of its own digest (the version of 31 December wrote `NAME.before-0101`).
- Anything else in one of those places, one line more by hand for instance: none of the newer files is put on the disk, for they belong together; one line names the file, and the machine starts as it did. What was changed or added elsewhere on the disk doesn't matter to it, and stays.
- Alpine's commands in Arbace's forms come with them ([COMMANDS.md](COMMANDS.md)): their program has its version in its name, and of the links to it only those that are missing or lead to another version of ours (`commands-` and sixteen hex digits, so a link to a `commands-mine` of yours stays) are made anew. One that has this version's name and other bytes is damaged and is replaced, the damaged one kept beside it. The program of a version given out before goes once the links are made anew, if its key is in `init/claude/published` and it is a real file of root's with one name and no link on the whole disk leads to it. One whose key isn't there stays: a later checkout may have brought it. Which of two versions of the commands is the newer one the disk doesn't tell, so the line says "an older or a newer one" where only they differ.
- Too few inodes for all the new files and links: nothing is begun, and a line says how many are needed and how many there are. An empty folder of root's in the place of one of the files gives way to it, and is named.
- What came with the start is held to digests that were taken when it was put together; if it isn't whole, nothing is written. A link in the place of one of the folders counts as changed by somebody: from the first root it would lead elsewhere.
- Modes: a disk made by an earlier version has them by the umask of who made it, and by umask 000 any program in the machine could write to `/etc/passwd`. Of the sixteen files, their folders, the commands' program and the three folders of the commands' forms, where they are real ones and root's, one that others may write or the user can't read gets the mode of a new disk, and so do `passwd`, `group`, `fstab`, `hosts`, `hostname`, `resolv.conf` and `shells` in `/etc`; `securetty` loses the right of others to write. Each is said in a line, at the start where it happens, and no other file's mode is looked at. A disk is made the same by any umask now. Tried by `test/disk-update-test`, without a guest.
- Right before the first write, and again before the first rename: the file system must be mounted for writing, marked clean, and without an error that the kernel has counted. If not, or if there is no room, nothing is changed and one line says why.

Nothing under `/home` is changed or read, no account, no password; only where the links lead is looked at on the whole disk, before an older program of the commands goes. A start that is broken off leaves at each place the old file or the new one, whole; the next one does the rest. An earlier checkout starts the same disk before and after.
A disk that is in use is refused before anything is written: every monitor holds its disk's file by a lock, and every step of `bin/boot-claude` that starts a machine holds one of its own, `DISK.run.lock`, from before it makes anything. Where files can't be locked nothing starts, and that is said. What a person's machine leaves beside its disk is now `claude.img.run.log` and the like, apart from an earlier checkout's `claude.img.log`.
Whoever changes one of the sixteen files adds the digest of the version before to `init/claude/older`. `test/older-disk-test`, a line of `bin/check`, demands it for every version in `init/claude/published`; before a publication `test/older-disk-test --line NAME >> init/claude/published` adds the new one's line, with the key of its commands, and `--published` says whether that was done. An earlier checkout, started on a disk that a later one has updated, says that it doesn't know the files, changes nothing, and starts. Where nothing but Alpine's commands differs between the two, it leads their links back to its own version, and the later one leads them forward again.

Tried on 2026-12-31 on disks made for it by earlier checkouts, without a network: see the commit. A person's own disk is in no trial.

## The sign-in

`claude` shows an address. It is opened in the browser of your own computer, where the checks of the sign-in's pages run too, and the code you get is pasted at the console. According to the program's documentation the credentials then lie in `~/.claude/.credentials.json` on the machine's disk, mode 0600,
and `/logout` deletes them. The disk is a file of the store, `kept/claude.img`, mode 0600; the scripted steps refuse to take it, and no transcript of what you type is kept. What stays beside it is `claude.img.run.log`, the connections by name, address and bytes. All of it has mode 0600; older files that others could read are put right at the next start, and a line names them. One start at a time has the disk, by a lock on `claude.img.run.lock` that the kernel gives back when the last program of that start is gone, killed or not; the file itself locks nobody out.

`~/.profile` sets five variables that the documentation names: `DISABLE_TELEMETRY`, `DISABLE_ERROR_REPORTING`, `DISABLE_AUTOUPDATER`, `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC`, `CLAUDE_CODE_DISABLE_OFFICIAL_MARKETPLACE_AUTOINSTALL`. The effect of the first, third and fourth was seen in `doctor`'s words. They are yours to
undo there.

## On arm64, by a Mac's hardware

The package for a Mac is `vmm/arm64/mac4/`: `fourth.sh` makes no connection, `claude.sh` opens the way out and is started by the person alone. `bin/vmm64-mac4 DIR` makes it, `--rehearse DIR` plays both scripts here with macOS's part imitated and the outside invented, `--faults DIR` plants what can go wrong. **Nothing of it has run on a Mac.** Three rules for who changes it: no result file is called ready to send before `lookover` has read it; each look of `lsof` must find the script's own socket, or it is none; the program is always started with `-with-parent`, so that it ends with its script, however that went. How it is built:

- **Closed in every build but one.** `bin/vmm64 --outside`, or `--outside --mac OUT`, compiles the file that opens it (`open.ae`) and links the digest of `vmm/outside.names` in. Any other program lacks the code, and `bin/vmm64` looks each through for it: the one for macOS binds no call of a socket. The tests alone have it, in programs that end with them; one that is given a list closes this host's cage behind itself. What a rehearsal starts (`bin/vmm64 --sham`) lacks it. The host's own settings of Go are not read (`GOENV=off`), for they could open a closed build. `-outside-list` says which list
  a program is for. `-net outside -net-names LIST -net-log LOG` is refused in `kdvmm`'s words (`way.ae`), and a run says on stderr that the outside is open, and for which list.
- **What closes behind the program**, before the guest's first instruction: on Linux `kdvmm`'s cage (`cage.ae`), with the numbers of either architecture. On macOS its own sandbox (`wall.ae`): out by TCP to port 443 and to port 53, nothing in, no port bound, no program started; with `-net inside` in that same
  build nothing out either. Three things are tried behind it on the Mac itself: to bind a port, to start a program, to connect to its own port 9. Unless each is "operation not permitted", or when it can't be put on, the program ends and says why.
- **What the wall can't do**: it knows ports and no hosts. A wrong host on port 443 is held back by the policy and the greeting's check alone. It lets the program speak with macOS's own services, for the framework and Go's TLS may need them; a service asked to start something would do it outside of the wall. No code here asks one. **And it leaves the writing of files open**: whoever took the monitor over could write a line that the person's shell reads tomorrow. It is no jail for such a one, as Linux's cage is none. The questions `strict-files`, `strict-services`, `strict-starts` and `strict` ask a Mac whether the framework goes on within a stricter wall; `fourth.sh` tells the answers, and nothing rests on them. The three proofs are at the Mac itself; what the wall says of another machine is asked by the connect of a datagram's socket to 192.0.2.1, ports 9 and 53, by which nothing is sent, and is told too, for whether macOS asks its sandbox there isn't known here.

What `fourth.sh` does, the package's first command. **It makes no connection to another machine.**

1. Compare everything with `SHA256SUMS` first. The program is the one of `--outside --mac`; hold `-outside-list` to the digest of the `outside.names` that lies beside it, and that file to its five lines.
2. Ask `-on hvf -ask wall-first`, then `-on hvf -ask wall`, each a process of its own, and keep every word. To pass: "the wall holds: three of three not permitted"; behind it ports 443 and 53 of this Mac "connection refused" or connected, never "not permitted"; before it nothing "not permitted"
   (else the proofs prove nothing); and within it a guest to its end, more memory, the call back, both `destroy` without an error.
   - `wall` fails and `wall-first` passes: the wall must go on before the machine is made, a small change in `main.ae`. Both fail: a second process that alone has the sockets, a larger step. Nothing else of the package is offered then.
3. Run `-net outside` without a list, with another list, and the closed ways: the refusals word for word, status 2, not a word of the guest.
4. Run the sessions `console` and `first` in this program with `-net inside`, so within the wall: a whole Linux with bash, git and curl, then Arbace as its first program, on the practice disk, `lsof -nP -a -i -p PID` meanwhile: no socket.
5. Lay the kept disk out sparse, and say how much it really takes; try it here before the person's own is made.
6. Only when all have passed write the file that `claude.sh` looks for, with the digests of the program, the list and the Mac's version of macOS in it.

What `claude.sh` does, the second. **It asks first, in one sentence with the five names, and goes on at a typed `yes` alone.**

1. Refuse without `fourth.sh`'s file, or when a digest or macOS's version in it is another.
2. `umask 077`; the disk, its log and its report 0600. The disk is kept at each start, is in no `SHA256SUMS`, and is not among what the README asks to be sent. One option named for it deletes it, after a question; nothing else does.
3. Fetch one small file by a listed name. Then, in the same run: a sixth name, port 80, a bare address, the gateway, a cloud's metadata address, another name in the greeting, plain text on 443. Each is judged by the log's `refused:`, not by the guest's "unreachable", which a dead network gives too; without the
   small file none of them counts.
4. Look on with `lsof`, some times a second: none listens; each peer is one with its line in the log that isn't `refused:`, or a name server of `/etc/resolv.conf`. A judge with planted rows, as `bin/net-watch` has it. What is shorter than two looks isn't seen; say so.
5. Save the installer's text and show it, then run it as `lisp`, for `linux-arm64-musl`, and hold the program to the manifest's sum.
6. Give the person the console with `-tty`; say at the start that Ctrl-] is a pulled plug and `poweroff` the way out, that a Mac that changes its network needs a new start (the name servers are read once), and what to answer if macOS asks about the local network or about names.
7. At the end the log's `refused:` lines on the screen, and what is left on the Mac, with how to remove it.

Also open for it: the date after the Mac has slept.

## What is known to be missing

- In bash a window made larger or smaller is not noticed, for a serial line has no word for it: Ctrl-Z, then `size`, then `fg`. From Arbace's prompt it is (above).
- What a second processor is worth for a whole session with it: not known. For a start of the program nothing (`plan/MONITOR.md`).
- Pages of other sites: the machine can't reach them.
- To come: a working session with a repository in the machine.
