# The Claude Code program in a machine

The machine's application is to be the Claude Code program (`claude`), beside Arbace. This page is the first state: the program runs in a machine of its own, on Alpine's files, put in by its own installer.
The program is closed source. Neither it, its installer's text nor Alpine's packages are in this repository, and none of them counts as held in forms.

    bin/boot-user claude             a machine with the internet, five hosts, and you at its console; the disk stays
    bin/boot-user claude-reset       that disk deleted, and a sign-in with it
    bin/boot-claude disk FILE [PROGRAM] | session FILE NAME DIR | tty FILE       a disk of your own, without a network
    GUEST_SHELL=arbace bin/boot-claude tty FILE                                  the same with Arbace's prompt at the console: (sh "claude")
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

With `GUEST_SHELL=arbace` (the kernel's word `lispm.shell=arbace`) the user `lisp` has Arbace's prompt in the place of bash. Without the word nothing is different, and `bin/boot-user claude` doesn't give it. A disk made before 2026-12-31, 13:00 UTC, has no files for it.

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

Not there yet: the words that change files, `(mkdir "w")` or `(rm "x")`, refuse here, for they act only where Arbace is process 1; `(sh "mkdir w")` does it.

A window that changes its size: a serial line has no word for it, so the prompt asks for it as programs ask a terminal, by DEC's mode 2048 (`ESC [ ? 2048 h`), while a program is in front. The monitor, which sits at the host's terminal, answers with `-tty`: `ESC [ 48 ; lines ; columns ; ...t`, once and at
each change, and the program is told as on any terminal (SIGWINCH). A guest that doesn't ask, bash among them, is told nothing: `size` there.

## The sign-in

`claude` shows an address. It is opened in the browser of your own computer, where the checks of the sign-in's pages run too, and the code you get is pasted at the console. According to the program's documentation the credentials then lie in `~/.claude/.credentials.json` on the machine's disk, mode 0600,
and `/logout` deletes them. The disk is a file of the store, `kept/claude.img`, mode 0600; the scripted steps refuse to take it, and no transcript of what you type is kept. What stays beside it is `claude.img.log`, the connections by name, address and bytes.

`~/.profile` sets five variables that the documentation names: `DISABLE_TELEMETRY`, `DISABLE_ERROR_REPORTING`, `DISABLE_AUTOUPDATER`, `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC`, `CLAUDE_CODE_DISABLE_OFFICIAL_MARKETPLACE_AUTOINSTALL`. The effect of the first, third and fourth was seen in `doctor`'s words. They are yours to
undo there.

## What is known to be missing

- A window made larger or smaller is not noticed, for a serial line has no word for it: Ctrl-Z, then `size`, then `fg`.
- What a second processor is worth for a whole session with it: not known. For a start of the program nothing (`plan/MONITOR.md`).
- Pages of other sites: the machine can't reach them.
- To come: Arbace as process 1 of this machine; a working session with a repository in the machine.
