# The Claude Code program in a machine

The machine's application is to be the Claude Code program (`claude`), beside Arbace. This page is the first state: the program runs in a machine of its own, on Alpine's files, put in by its own installer.
The program is closed source. Neither it, its installer's text nor Alpine's packages are in this repository, and none of them counts as held in forms.

    bin/boot-user claude             a machine with the internet, five hosts, and you at its console; the disk stays
    bin/boot-user claude-reset       that disk deleted, and a sign-in with it
    bin/boot-claude disk FILE [PROGRAM] | session FILE NAME DIR | tty FILE       a disk of your own, without a network
    bin/boot-claude online FILE NAME DIR                                         a session typed by a script, with the internet, watched by strace

## The machine

- **The kernel**: Alpine's configuration by gcc. Memory 4 GiB, one processor; `CPUS=2` gives two, up to 4.
- **The disk**: an ext4 of 8 GiB, sparse, read and written in place (`plan/LASTING.md`). On it 27 packages as this host has them installed: busybox, musl, bash, curl, git, the certificates, and what they need. `bin/lib/alpine-root.ae` takes a file only when its digest
  is the one in apk's database; nine files of `/etc` that differ on this host stay out, and the ones needed are written anew.
- **The start** (`init/claude/`): busybox's init, no services. At the console the user `lisp`, not root and without a password; root is locked. When that user leaves, the machine is off. Arbace is there as `/arbace`, and does not start anything here yet.
- **The network**: only in `person` and `online`, by the monitor and the list of `plan/SERVE.md`: five names, port 443. What the list can't do is said there.

## What was tried, on 2026-12-31, release 2.1.358

- **Without a network**, with a copy of the program of this host: `--version` in 0.08 s, `--help`, `doctor`. Its screen at 34 lines of 110: true colours, arrows, umlauts, two lines pasted, the menu, Ctrl-C once and twice, Ctrl-Z and `fg` at another width, a command by its own shell.
- **The installer**, as its page gives it, but saved and read before it was run, once, as the user `lisp`: one host, `downloads.claude.ai`, five connections, 317.8 MB in, 30 s in all, the download itself 13 s at most. The program has the digest of the manifest. Outside the home it left a
  socket's directory in `/tmp`.
- **Not tried**: `claude` with the network. That begins with a sign-in, and the sign-in is the user's.

## The sign-in

`claude` shows an address. It is opened in the browser of your own computer, where the checks of the sign-in's pages run too, and the code you get is pasted at the console. According to the program's documentation the credentials then lie in `~/.claude/.credentials.json` on the machine's disk, mode 0600,
and `/logout` deletes them. The disk is a file of the store, `kept/claude.img`, mode 0600; the scripted steps refuse to take it, and no transcript of what you type is kept. What stays beside it is `claude.img.log`, the connections by name, address and bytes.

`~/.profile` sets five variables that the documentation names: `DISABLE_TELEMETRY`, `DISABLE_ERROR_REPORTING`, `DISABLE_AUTOUPDATER`, `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC`, `CLAUDE_CODE_DISABLE_OFFICIAL_MARKETPLACE_AUTOINSTALL`. The effect of the first, third and fourth was seen in `doctor`'s words. They are yours to
undo there.

## What is known to be missing

- A window made larger or smaller is not noticed, for a serial line has no word for it: Ctrl-Z, then `size`, then `fg`.
- What a second processor is worth for a whole session with it: not known. For a start of the program nothing (`plan/MONITOR.md`).
- Pages of other sites: the machine can't reach them.
- To come: the program started from Arbace's prompt; a working session with a repository in the machine.
