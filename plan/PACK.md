# The download

One file for Linux on x86-64, `lisp-machine-x86_64`, and a script of 2.5 KB, `lisp-machine.sh`, which fetches and starts it. Nothing else has to be there: no Go, no Arbace, no root.

    bin/pack parts one DIR               # the parts of the one machine (plan/ONE.md), b4c: of Arbace alone; ARBACE_EXE names Arbace's executable, GUEST_KERNEL a bzImage with its record beside it
    bin/pack DIR OUT                     # the two files of them, page.md for the release, contents.txt and SHA256SUMS: three minutes, the same bytes from the same parts
    bin/stranger faults                  # the judge: what can go wrong on the way, on a small stand-in of the machine; `control` plants faults in the program
    HEAVY_MEM_GIB=3 ... bin/stranger OUT # and the download as a stranger has it, from the page's line to an answer at the prompt, in seconds
    HEAVY_MEM_GIB=5 ... bin/stranger claude DIR # the word claude, with an invented network behind the card and a stand-in of the installer

## What is in the file

A static program (pack/go/start, Arbace's Go forms), a list, and the parts in blocks of 16 MiB, each an .xz file of its own that the program unpacks itself. The list names each block's place and SHA-256, what the
computer must have, the monitor's arguments and the lines of the first screen; `DIR/machine.edn` says all that (pack/b4c.edn is one). So another machine is another folder of parts, and no other program.

The script knows the SHA-256 of the file's first 3.2 MB, which are the program and the list. It fetches these, compares and starts them. The program looks at the computer, fetches the rest by the computer's own curl or wget,
which it has go on where a download stopped, and unpacks while the rest still comes. A block that isn't what the list says is fetched once more. Everything hangs on the script's one number, and the script comes by https.

Who built the kernel is not written by anybody: `bin/pack` holds the kernel to the record beside it (bin/lib/image-record.ae) and puts what that says into the first screen and the page. A kernel that is another than its
record's is refused. Both lie in the package, `one.record.edn` and `one.files.tsv`. A record that somebody forged whole is told only by making the kernel again.

## The word claude

`sh lisp-machine.sh claude` starts the same machine, on the same disk, with a network card. Only from outside can it get one: nothing that is typed in the machine opens it. Before the first such start the program says what
the word opens, in the words of `pack/one.edn` with the names of `vmm/outside.names`, and waits for a yes; it asks again when these words have changed. Then it starts the package's second monitor, `bin/kdvmm --outside`, which
has the digest of that list compiled in and refuses any other. The start without the word has the closed monitor, which can't make such a card.

At the first prompt one line is typed for the person, `pack/claude.session`: it fetches https://claude.ai/install.sh and runs it, as the user lisp, where there is no `claude` yet, and starts `claude`. Nothing of Claude Code is in the
package. When the machine has ended, the program says by name where it went, and what was refused. test/net-outgoing-test holds the download to this one way: one word with a card, the one list, the question, the one address typed.

## When what one makes is kept

The one machine's disk is a file that is written in place, with a journal: there is no moment of keeping. Linux writes what a program wrote after half a minute; two words of the command line (`sysctl.vm.dirty_*`) make that
three seconds, and ext4's journal has a new file's name five seconds later at the latest. So at a pulled plug the last ten seconds are at stake. b4c's disk lies in memory and is kept at `(halt)`, at `(keep)` and when the editor saves; its first screen says so.

## What it writes

All in `~/.local/share/lisp-machine`, or `lisp-machine` below `XDG_DATA_HOME`, for its owner's eyes alone:

| | |
|---|---|
| `lisp-machine` | the program, which starts the machine again; `check` says what the computer lacks, `remove` deletes all |
| `machine-ID` | the unpacked parts; there whole or not at all. A newer download puts its own in their place |
| `disk` | what the person makes. No newer download touches it |
| `disk.left-TIME` | a disk that the machine left unfinished, put aside |
| `yes-claude`, `reached.log` | the words that the person said yes to; where the machine goes, while it runs |
| `last.log`, `lock`, `download-ID` | what the monitor said last; one start at a time; the download, until it is unpacked |

It makes no service, listens nowhere, and the machine has no network card but by the word claude. The terminal is set back however the machine ends, but for `kill -9` of the program itself, which nothing can answer; the monitor ends with it then too.

## What may not go out

`bin/pack` packs nothing before `seek` (pack/go/seek) has looked through every part, and through what is packed in them (gzip, zlib, zip, a kernel's payload): for private keys, for a word of the host that packs (its name, addresses,
machine number, directories, mail), for a path in somebody's home, and for certificates, whose number must be the one written down. `pack/allowed` is what is let through, each line with its reason. It finds the forms of keys that it
knows, and no others.

## The licences

`LICENSES.txt`, in the file and on the stranger's disk, says whose work each part is, with the texts. The kernel is under the GPL, version 2, so its sources lie at the same place as the file (section 3): `lisp-machine-sources.tar`.

## What is not known

- It was tried on one computer, with Alpine Linux: as a user without rights, with busybox's tools and with GNU's. No other distribution was tried. That the program stops on a Linux before 5.4 is a line that was drawn, not measured; the word `anyway` goes over it.
- The road was a stand-in that reads a file at a set speed. A server that gives files from their beginning alone was played by it too. No real server has been asked.
- The word claude was tried in a guest with an invented network and a stand-in of the installer. With the real one it was never tried here: how long its 320 MB take, whether its installer asks for a name that isn't on the list, and signing in are not known from this package.
