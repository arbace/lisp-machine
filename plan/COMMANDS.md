# Alpine's commands, written anew in Arbace's forms

The aim: Alpine's functionality and experience, held in Arbace's Lisp, at decent speed. Alpine's own busybox compiled by Arbace is the measure; this is the second half, our own commands. Here is how one is written, how it becomes a program, and how it is judged.

## The design

**One program of many names.** `cmd/` holds Go forms: the package `lispm/text` with the commands and what they share, and the program `lispm/commands`, a few lines that look at the name they were called by (`cat`, or `commands cat`). `bin/commands` prints the forms and compiles
them in seconds into one static executable, as `bin/kdvmm` does with the monitor; a link beside it for each name is all an installation is. The prompt itself can't serve: a process with all of Arbace in it needs 0.27 s to begin.

**It begins as fast as a small program.** The aim is twice Alpine's time at most. Go's runtime is made for servers: it takes over the signals, reads its group's limits, starts four threads. So six of its declarations are others in these commands (`cmd/overlay/go/runtime/commands.ae`, Go forms, each with its reason): one processor, no thread that
watches, no signal taken over. `cmd/overlay.ae` takes Go's six out of a copy of three files and puts ours beside it; each must be there once and be, by its digest, the one that was read when ours was written, so a new Go stops the build. One start of `echo`, in one run on a busy host of 64 threads, the three in turn, median of 1500 starts, run twice:

| | the usual runtime | with the six | busybox |
|---|---|---|---|
| all processors | 3.55 and 3.44 ms | 1.86 and 1.73 ms | 0.90 and 0.81 ms |
| one processor | 2.04 ms | 1.52 ms | 0.71 ms |

That is 2.1 times busybox's time, a little over the aim, and 3.9 to 4.3 times without. An empty Go program takes 3.2 ms there. What is ours is small: tables that one command needs are filled by that command (`od`, `wc`), not at every start, and nothing is imported that isn't used.

**The six are for the small commands alone.** So it was decided on 31 December 2026. Not Arbace, not the monitor, not a command that starts and watches other programs (`xargs`, the shell): of those each is decided by itself later, with a test. `test/commands-runtime-test`, a
row of `bin/check`, tells when anything else names the overlay, or a command here starts a program other than by the one function of `find` (below). What the six take away is asked of every command by `test/commands-manner`: Ctrl-C and SIGTERM end it as they end Alpine's, while it waits to read or to write; one whose reader has gone ends silently by SIGPIPE; a slow writer and a slow reader get everything
through it; `sort` of more than half its memory limit ends. A fault in our own forms, such as an index too large, now ends a command with the kernel's "Segmentation fault" at worst, where Go would tell the place.

**A command is a function.** It takes a call (its name, options, operands, and three streams) and returns its status. It never ends the process, opens standard output or keeps anything in a global. A row in one table (`cmd/go/lispm/text/table.ae`) says its name, its options, the line of its usage and its help, so reading options, `--help` and the
complaint about an unknown option exist once. A stream has a file behind it, or only memory.

**The prompt calls the same function.** `init/commands.ae` has a word for each name of the table: `(commands/grep "-n" "root" "/etc/passwd")` gives the text, `(commands/said "sort" ["-n"] "10\n9\n")` has something on its standard input, `(commands/names)` are the names, and `(doc commands/grep)` tells the use. No process begins.
At the start the table is read and nothing is loaded, which takes a quarter to three quarters of a second on a busy host; all the forms at once took 17 s there, and the first twenty commands before 9. The first call of a name loads its part: the files of its kind with those they share, as a Go package of its own, checked as any is. From then on the part's words are the real ones.
A load that takes longer than a second says so in one line. Two at a time aren't done: who comes meanwhile waits and finds it there. A load that fails names the file, leaves nothing behind, and the next call tries again. `find -exec` with one of our commands loads that one's part with `find`'s. `test/commands-load-test`, a row of `bin/check all`, asks all this, each with a planted fault.
In a machine of two processors the first `grep` at the prompt took 2.9 s on a quiet host and 5.5 on a busy one (with the regular expressions), then, on the busy one, the first `sed` 3.2 and the first `cp` 1.5; a second call took 0 to 73 ms. In a program that has loaded no Go forms yet the first call is some 5 s longer.

**The word `(commands)`.** The machine's own disk has the forms in `/commands`, a new disk of Claude's machine in `/usr/lib/lispm/commands` (`bin/commands --forms` puts them there). Nothing of them is read at a start. The first `(commands)` loads `commands.ae`, about a second, and prints the names by kind in some lines; the next ones only print. The names stay in their own namespace, `commands/`, so the language's `sort`, `find` and `test` are what they were.
They do as Alpine's do and refuse no more than these: `(commands/rm "-rf" "/x")` asks nothing, where the prompt's own `rm` does ([USER.md](USER.md)).
A disk that a person keeps gets the folder at its next start (`bin/boot-user tty`). A disk of Claude's machine made before doesn't: each of the commands is a program there already, and the word isn't listed. On a new one the forms stay those it was made with, while the programs are renewed.

**One `ls` with two faces.** For the commands that tell of the machine (`ls`, `stat`, `df`, `du`, `ps`) the cut is one step deeper. The package `lispm/look` (`cmd/go/lispm/look.ae`) finds out, by the kernel's calls and `/proc`, and gives rows of numbers, each at a place with a name; it draws nothing. The commands draw the rows as Alpine's do,
and the prompt's words of the same names (`init/words.ae`) make them the maps of a table. `init/look.ae` is a link to the one file, and on the machine's disk it stands beside `words.ae`. It imports Go's `syscall` alone, for the prompt reads it at every start: with the package `strings` that took more than a second longer, without it about a quarter of a second.

**Their place on the disk.** Claude's machine (`bin/boot-claude`) has them in a folder of their own, `/usr/lib/lispm/bin`: the program, `commands-` and the key of its forms, and a link to it for each name. A person's PATH names that folder before Alpine's: `which ls` gives ours, and `busybox ls` is Alpine's. No file of Alpine's gives way:

- `/bin/ls` and the others are links that belong to Alpine's packages, and an upgrade by `apk` may write them again; a folder no package knows stays. One word in PATH takes all of ours in or out: with the folder behind `/bin` in `~/.profile`, Alpine's come first again.
- What Alpine starts itself keeps Alpine's: the start (`/etc/start`), the console and the update set a PATH without the folder, and OpenRC sets its own, `/bin` first, for every service, ifupdown's scripts among them.
- What a person starts gets ours: bash and what runs under it, git's shell scripts for instance, scripts by `sh`, and what `(sh ...)` starts at Arbace's prompt. A program that names `/bin/ps` by its path gets Alpine's.
- At bash's prompt and at busybox's `sh` alike `echo` and `printf` are the shell's own, as on Alpine; the others are ours in both, for the `sh` of Alpine's build looks a command up in PATH before it takes its own.
- An older disk gets the folder at its next start (`init/claude/update`). Its `~/.profile` is the person's and isn't touched, so `/usr/lib/lispm/path`, read once behind it, puts the folder before `/usr/bin` where PATH doesn't name it. `~/.local/bin` stays before ours. A command of ours that somebody replaced in the folder, by a link to `/bin/busybox` for one, stays replaced;
  one that was deleted comes back.

Tried in machines on 31 December 2026: `init/claude/commands.session`, each of the first twenty by its name and as `busybox NAME`, the same answer, on a new disk and on one of an earlier version; on 1 January 2027 each of the eighty-nine, on a new disk. And harder than that place asks for: on a disk of Alpine's base with OpenRC, every one of those twenty in `/bin` and `/usr/bin` was ours, so that Alpine's scripts called them, from the start to the
halt: 644 lines, six times, the same as on that disk with Alpine's own, run six times too, but for one word of the login shell's, `Terminated`, that comes among the last lines in four of ours and in three of Alpine's: chance.

**Where the words come from.** What a command does is written from POSIX, from `busybox NAME --help` and from what the installed busybox does when it is tried. Nobody who wrote the commands that stand here had opened its source: the first draft of `cp`, `mv`, `rm` and their kind was by somebody who had, so it was thrown away, and another author wrote them anew from the documents and the trials; of the draft its test and its list of differences were kept. The first line of a complaint is Alpine's, for scripts and people read it; reasons are the C library's words for the error (`cmd/go/lispm/text/reason.ae`). The help texts are our own words.

## Regular expressions

`grep` and `sed` need POSIX's expressions, basic and extended, and Alpine's commands take them from the C library. So the measure is musl's `regcomp` and `regexec`, not the standard's text: a script that works there must work here. The package is `lispm/regex` (`cmd/go/lispm/regex.ae`), and `awk` and the shell can use it later.

**The groups come from musl's own way.** musl has TRE, by Ville Laurikari. Which text a group gets when several ways lead to the longest match follows from the order in which TRE gives its tags numbers, and no description of it is as exact as the code. So `regex/tre.ae` is derived from it, written anew in our forms (its notice is at the head and in `LICENSE.md`).
All ways are followed at once, so `(a*)*b` costs no more than any other. Only an expression with a group's text again (`\1`) tries one way after another, as TRE does, and can take very long, as there.

**The speed comes from our own part.** Most questions are "is it in this line", and no groups are asked for. `regex/pattern.ae` first looks for a text that every match must hold; then `regex/automaton.ae`, whose states are made as they are met and thrown away when they are too many, says whether there is a match and how long it is. The tags run only for the groups, from the place already known.

Turned down: Go's `regexp` (its groups differ, it has no `\1`, and its longest match is a mode that gives other groups); an engine of our own by the standard's words (it would have been right where Alpine isn't, and differ there); running the expression back and forth like a Perl one (it can take for ever on harmless input).

**What TRE does otherwise than POSIX, kept as Alpine has it:**

- `((ab*|a*b)ab*)b?` finds `abbab` in `bbabbab`, not the earlier `babb`: when two ways of a later match end at once, the better takes the place of the one found before.
- A group's text again isn't found where characters of several bytes are repeated: `echo éé | sed 's/\(é\)\1/x/'` changes nothing.
- A group that took no part counts as the empty text when it is asked for again, and with "any case" the text again must still have the same case.

**What is ours on purpose:**

- A byte that belongs to no character ends musl's search: nothing is found in such a line. Here it is a character by itself, so the rest of the line is searched.
- With a group's text again (`\1`) there are expressions for which the C library gives no answer that could be imitated. Here the search goes on with the next way.

`test/regex-test` asks both the same: expressions made by hand and 20,000 drawn over a few letters, so that many ways lead to one match, with four texts each. The words of a refusal, or the ends of the match and of nine groups, must agree, and so must the classes and cases of every character (`regex/table.ae` is made from musl's answers). `--controls` plants three faults, and each must be told.

## The small commands

Fifty-three more names, in four groups, each in files of its own beside the others: what scripts are made of (`small.ae`), texts and bytes (`texts.ae`, `diff.ae`, `hex.ae`), what the system says (`tell.ae`, `date.ae`), sums and codes (`sums.ae`). busybox 1.38.0 has no `crc32`, `base32` and `logname`, so neither have we; `sha384sum` came along, one row of the table.

**diff** is Hunt's and McIlroy's method (1976): the lines of one file are looked up in the other, and the longest sequence of pairs that rises in both is kept. Which of several equally long ones it is shows in the output, so two choices had to be the same: the order in which candidates take each other's place, and how many are tried when a line occurs very often. Both follow BSD's
`diffreg.c`, known from memory; no line of it was copied. Myers' method finds other shortest edits than Alpine's, so it was turned down.

**hexdump** is built as BSD's (`parse.c`, `display.c`; the Regents of the University of California, 1989): formats and their units, the size of a block, the last unit repeated, equal blocks folded into a star. That is more than an idea, so its notice is in `LICENSE.md`, though the forms were written anew from memory.

**date** reads a `TZ` as musl does, by `zoneFor` in `date.ae`: a rule (`CET-1CEST,M3.5.0,M10.5.0/3`), or a file of zones with the rule in its last line. Go's package `time` reads only the files. Writing and reading by a pattern (`%F`, `%+5Y`, `-D`) follow musl's `strftime` and `strptime`, whose notice stands in `LICENSE.md`. `date`, `hostname` only show: `-s`, `-F` and a name are refused.

**env** lets its program take its place by `execve`, as Alpine's does, so no process is started and none is waited for; the program finds the signals as env found them. At the prompt that would end Arbace, so there `env PROGRAM` is refused, and `yes` too, which has no end. `test/commands-runtime-test` allows that one call, in `tell.ae`, and tells of any other.

**The sums** with a standard are those of Go's library, `cksum`'s CRC is ours. The library makes the one program a tenth larger, and every command's start a tenth of a millisecond longer.

`test/commands-small`, a row of `bin/check all`, for it takes six minutes, judges them as the others are: cases by hand and drawn ones, output, error output, status and the files left, each in a folder of its own where files are written. `shuf` is judged by what it puts out, not by the order. The time and the memory move, so Alpine's is asked before and after ours. `id`, `groups` and `hostname` are asked with made-up files in `/etc` too, in a
folder that is the root of both; that needs root. A line with a zero byte ends there on Alpine, so what ours makes of it is compared with what Alpine's makes of the same line with byte 1. `--controls` plants a fault in each command, and each must be told.

What differs on purpose stands in `test/commands-small-known.ae`. The main ones:

- `test` with `(` and `)` reads three and four words as POSIX says; busybox reads four as if the last weren't there.
- A folder among the files is told and the status is 1; busybox takes it for an empty file in some commands.
- `diff -r` tells of a folder that one side alone has, and its status says so; busybox passes over it with status 0. When a file can't be read, the status isn't 0.
- `xxd -i -s` tells the length of what it shows; `xxd -i -c 1` writes `0x` as with other widths.
- `base64 -d` passes over what is no letter and loses none of those about it, as busybox sometimes does.
- `sha3sum -a` has the four sizes of the standard; busybox makes up others.
- `expr` with the smallest number divided by -1 has an answer.
- `date -Ins` has the nanoseconds of now; busybox writes zeros.

The time over 20 MB of text, ours divided by busybox's, the best of three, one run on a very busy host on 1 January 2027 (`test/commands-small --time`; `factor` is of 30,000 numbers of up to twelve digits):

| cmp | cmp -l | comm | diff | diff -b | expand | unexpand -a | fold | fold -s | nl | paste -s | rev | tac | shuf | strings | xxd | xxd -p | hexdump |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 0.05 | 0.40 | 0.23 | 0.44 | 0.43 | 0.26 | 0.14 | 0.49 | 0.90 | 0.21 | 0.26 | 0.49 | 0.09 | 0.40 | 0.47 | 0.50 | 0.10 | 0.47 |

| hexdump -C | hexdump -c | md5sum | sha1sum | sha256sum | sha512sum | sha3sum | cksum | sum | sum -s | base64 | paste of two | split -l | xxd -r | base64 -d | uuencode | uudecode | factor of 30000 numbers |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 0.27 | 1.43 | 0.47 | 0.52 | 0.19 | 0.42 | 0.66 | 0.23 | 0.84 | 0.70 | 0.31 | 0.15 | 0.21 | 0.46 | 0.20 | 0.07 | 0.47 | 0.92 |

One start, the middle of 200, is 1.55 to 1.96 times busybox's in the eighteen that were measured, from `id` to `true`. The host moves such numbers a good deal: `hexdump -c` took 1.43 times as long here, 0.43 and 0.28 in two other runs; `xxd` took 0.50 here, 0.14 in another.

## How it is judged

`test/commands-test` runs each command beside the installed busybox, as an ordinary user in a folder of its own: made cases, then random options over random input. Output, error output (up to the help text) and status must be the same. A difference that is meant stands in `test/commands-known.ae` or `test/commands-known-look.ae` with its reason, and is
recognised by the very input that brings it, or by what busybox itself says when it is asked in another way. One fault planted in each command must be found, and one behind each of the two differences that once were told loosely. `--time` measures both. It is a row of `bin/check`.

`ls`, `stat`, `du`, `df` and `ps` are judged by `test/commands-look.ae`. Both programs look at one tree: names, times, sizes, modes and links that matter, also at a terminal of a given width. What no ordinary host has is invented: a small system with its own `/proc`, mounts and users, which both enter by `chroot`; that needs root, and without it `ps` is said not to be
judged. The numbers of a disk others use move, so Alpine's is asked before and after ours. A line that never moved in the run must be the same; in one that did, a number may be a twentieth off; the time a process has run lies between Alpine's two answers. A wrong rounding in a line that moves would not be told there, but in one that doesn't.

The time over 20 MB of text, and for the last five over a tree of files, ours divided by busybox's, one run on a busy host on 31 December 2026 (`test/commands-test --time`):

| cat | cat -n | wc | sort | uniq -c | cut -f | od -x | tr | tee | seq | head -n -5 | tail -n | ls | ls -l | ls -lR | du | df | ps | stat |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 2.27 | 0.16 | 0.70 | 0.33 | 0.14 | 0.10 | 0.59 | 0.21 | 0.24 | 0.21 | 0.01 | 0.02 | 1.00 | 1.09 | 0.65 | 1.17 | 0.71 | 1.17 | 1.49 |

What busybox does and ours doesn't: `du -H` there follows every link, not only the operands. Ours shows process numbers of seven digits in any number of columns of `ps`. A zone given as a rule (`TZ=CET-1CEST`) is read as POSIX says since 1 January 2027; with a rule POSIX doesn't know the C library guesses, and ours takes UTC.

`grep` is judged by `test/commands-search`, in the same manner: cases made by hand, then drawn options, expressions and files. Where ours differs, busybox can't say what is right. So the test has a grep of its own, small and slow, that tries every place and every length, and a difference passes only if ours is what that one says. The differences stand in `test/commands-search-known.ae`:
`-w` finds a word anywhere in the line, where busybox gives up after a first match that is part of a longer word; `-o` with several expressions takes the leftmost match, the longest of those; a zero byte belongs to the line, and a byte that is no character doesn't end the search; `-Fi` knows `É`; `-R` doesn't go round in links that lead up.

`sed` and `find` are judged there too. Each case has a folder of its own, and what the files hold afterwards counts, for `find` which files there are. `sed` changes the files (`-i`, `w`), and its drawn scripts always end. For `find` the test makes a tree: names with blanks, a line's end and `[`, modes, times whole hours ago, links, a pipe, a folder that is shut. No other opinion than busybox's is asked;
where ours differs on purpose, the case stands in `test/commands-search-made.ae` under its reason, with what ours must write.

What busybox's `sed` doesn't know and ours does: the addresses `1~2`, `1,~4`, `0,/x/` and `/x/I`, `-s`, and `l`, which writes nothing there. What is different: two addresses end with their file under `-i`; an empty expression is the one that was used last; `s/a/b/2g` changes the second and all behind it; `s/^a/b/2` changes nothing; `-e` and `-f` stand in their order; a directory is told. A last line without its end stays without one, as there; but `p` and what
comes from the hold space give it one, as there too.

What busybox's `find` does and ours doesn't: `-atime` and `-ctime` look at the time a file was *written*; `-newer` forgets the parts of a second; `-depth` leaves out a folder it can't read; `-exec` with `+` is forgotten in parentheses, behind another one that failed and before `-quit`; `-o` or `!` with nothing to join counts as yes, where ours refuses the line, for with `-delete` that is dangerous; `-L` goes round in links that lead up until the kernel refuses.
As there, `-size 1` is exactly 512 bytes and not "up to", and a file that `-delete` can't delete is told, but the status doesn't tell, and an action behind it is done all the same.

**`find -exec` and `-ok` start other programs**, which the commands with the changed runtime weren't to do before it is tried and decided for each. One function does it (`cmd/go/lispm/text/start.ae`), and `test/commands-start` tries it beside busybox, with the changed runtime and with Go's own (`--usual`): the signals, open files, limits and environment a program is started with; the status of each of 300; none begins before the last has been waited for, also while the collector works all the time; 5,000 names with `+`; programs that fill a pipe, run on for a while, or leave another one behind;
no descriptor and no process left after 1,000 starts; Ctrl-C and SIGTERM while the program runs. On 31 December 2026 all 17 were as Alpine's with either runtime, and a program that doesn't wait is told. 1,000 starts of `true` one by one took 2.04 to 2.08 s with the changed runtime, 2.07 to 2.13 s with Go's own, 2.03 to 2.06 s with busybox, on a busy host, three rounds in turn. At the prompt, where no other program is on the disk, `-exec` does a command of this package in the same process. Until the user has decided, `bin/commands --install` leaves `find` out.

Times beside busybox (`test/commands-search --time`, the best of three, 31 December 2026, a busy host):

| | busybox | ours | |
|---|---|---|---|
| `grep`, 14 patterns over 2 MB of text | 46 to 118 ms | 11 to 42 ms | 0.11 to 0.40 times |
| `grep -r foo`, 3,000 files | 157 ms | 63 ms | 0.40 |
| `sed`, 11 scripts over the 2 MB | 47 to 218 ms | 9 to 67 ms | 0.12 to 0.46 |
| `find`, 6 tests over 3,000 files | 9 to 19 ms | 10 to 13 ms | 0.69 to 1.16 |
| `find -exec cat {} +`, 3,000 files | 52 ms | 54 ms | 1.04 |
| `find -exec true {} ;`, 60 starts | 129 ms | 141 ms | 1.10 |
| one short file: `grep`, `sed`; `sed 5q`; `find` in 50 files | 1.2 to 1.5 ms | 2.0 to 2.3 ms | 1.5 to 1.7 |

## The commands that change files

`cp`, `mv`, `rm`, `mkdir`, `rmdir`, `ln`, `chmod`, `chown`, `touch`, `readlink`, `realpath` and `mktemp` came on 1 January 2027: `cmd/go/lispm/text/alter.ae` has those that make, change and take away, `place.ae` those that put something at another place or say where a place leads. They are written as the others are, from POSIX, `busybox NAME --help` and what the installed
busybox did when it was tried, by an author who hadn't opened its source ("Where the words come from", above). They look by `lispm/look`, as `ls` does, and change by Go's `syscall` alone.

**What is left when one fails in the middle.** As Alpine's leave it, where nothing else is said:

- `cp` reads first: a file that can't be opened costs the one at its destination nothing. That one's name then goes, and the copy is a new file: other names of the old one keep what it held. Too little room, or a limit: what was written so far stays, the failure is told, and the status is 1. A new directory is open to us alone beyond its own mode's bits until all is in it, and gets its mode last; `-p` and `-a` give owner, mode
  and times last, and a copy whose owner can't be set loses setuid and setgid.
  One case is as on Alpine and not kind: `cp -l none b` and `cp -s none b` have taken `b` away when it turns out that `none` isn't there.
- `mv` is one rename, all or nothing. To another file system it is a copy with everything kept, and the original goes only when nothing of the copy failed; until then both are there, a partial copy stays and is told, and what was at the destination is lost. What can't be read costs the destination nothing, and a directory is never put in the place of another there, not even of an empty one: Alpine's refuses too.
- `rm -r` goes on behind what it can't remove. It holds each directory open and removes by that handle, never following a link, so a directory that somebody exchanges for a link meanwhile doesn't lead it out of the tree.
- `mkdir -p` keeps the directories made before the one that failed. `mkdir -m` makes a directory with no more than the asked rights and sets them exactly afterwards.
- `ln -f` takes the old name away and then links: a failure between leaves neither. `ln -b` renames the old one, and it stays under that name; when it can't be renamed it stays where it is, and no link is made.
- `chmod -R`, `chown -R` and `touch` change what they can, one after the other, and tell of the rest.

**Differences on purpose**, each in `test/commands-files-known.ae` with its reason and recognised by its input: `rm -r` and `cp -r` tell of a directory they can't read; `-v` of `rm` and `mv` tells only what was done; `chown -R` tells of a directory once; `cp -p` and `-a` keep nanoseconds and the time of reading; `cp -u` sees a change within a second;
`cp --parents` doesn't remove first; a file named twice to `cp -r` is copied once and stays; `ln -f` won't destroy the file it links; `readlink -f` and `realpath` read a dangling link from its own directory; `chown 4294967296` is refused; `touch` takes the second before 1970. `mv` of a file onto itself through a second mount of its directory is refused. And one no case in the jail may try: `rm -r` of the whole disk, by any of its names, is
refused. Holes of a file are filled with zeros, as Alpine's does.

**The judge** is `test/commands-files-test`, a row of `bin/check all`, where root runs it; the plain `bin/check` leaves it out, for it takes minutes. Each case is a small tree, a command and its answers; afterwards what was said, the status and the whole tree, with kinds, modes, owners, links, sizes and times, must be as busybox leaves them. Every case runs as an ordinary user in a jail of its own folder, and one that names a place outside is refused
before a file is made: besides the 2,389 cases of its row, between 1,000 and 3,000 random ones per command agreed while these were written. One kind was left aside: links that lead in a circle, followed by `cp -L` to forty levels, where the two end at different levels. One fault planted in each command must be told (`--controls`). What takes root, other users, a second file system or a full disk is written down for a machine of its own, `test/commands-files-guest`: `test/commands-files-machine` starts one machine with busybox and one with ours, by hand. On 1 January 2027 the two gave the same in all but the cases that are meant to differ; the first run had shown seven faults that no ordinary user's case can, among them setuid on a copy made by root and the hard links of files moved together.

**The times**, busybox's and ours side by side, in two runs on a busy host (`test/commands-files-test --time`); the goal is at most twice:

| | ours divided by busybox's |
|---|---|
| one start, `mkdir -p d` | 2.3 and 2.9 (1.8 ms) |
| `cp -r`, `cp -a` of 1,000 small files | 1.0 and 1.6, 0.8 and 1.8 |
| `cp` of 64 MiB | 0.8 and 1.1 |
| `mv`, `rm -r`, `touch`, `ln -s`, `mkdir`, `rmdir` of 1,000 | 0.9 to 1.8 |
| `chmod -R`, `chown -R` of 1,000 | 1.3 and 2.4, 1.4 and 2.1 |
| `realpath` of 1,000 names | 1.8 and 1.1 |
