# One machine

Two machines grew side by side: the one of `bin/boot-user tty`, on a kernel that Arbace compiled, with nothing but our own words; and Claude's ([CLAUDE.md](CLAUDE.md)), on Alpine's files and a kernel by gcc. This is the one that takes
the place of both: a kernel for Arbace to compile, Arbace as its first program, Alpine's files with our commands before Alpine's, and the Claude Code program in it.

**As of 1 January 2027** its kernel is there by gcc, and what follows was tried on that one. By Arbace alone it is to be made next.

    bin/gcc-kernel one config build                                       the kernel by gcc, for comparison: some ten minutes
    bin/own-kernel ready build made one-own                               the same by Arbace alone: hours; it is taken first where it is there
    GUEST_KERNEL=one GUEST_INIT=arbace bin/boot-claude tty FILE           the machine on a disk of yours, no network ([CLAUDE.md](CLAUDE.md) says how a disk is made)
    bin/boot-user one                                                     on the kept disk, with the five hosts: GUEST_KERNEL=one GUEST_INIT=arbace bin/boot-claude person

`bin/one-offline` starts it without a network on a copy of a made disk and prints one form for a program to read: the kernel's digest and who built it, what process 1 is, what `claude --version` answers, an answer of the prompt. Who built a kernel stands beside
its image, in `bzImage.record.edn` and `bzImage.files.tsv` (`bin/lib/image-record.ae`), which `bin/own-kernel made one-own` and `bin/gcc-kernel one record` write, and is held to the image. A record that somebody forged whole would be believed: making the kernel again tells that one.

Its first line, `/proc/version` too, says who built it: `Linux version 7.3.11 (kd@kd) (Arbace's C compiler at COMMIT, its own linker) …`. `bin/own-kernel` writes that into `include/generated/compile.h`, the one place the line is taken from, and has what is made of it made again; `b4-own` keeps gcc's words, because what it prints at its start is held to the record of gcc's kernel. Two things still name gcc. The configuration (`CONFIG_CC_VERSION_TEXT`, `CONFIG_GCC_VERSION`) does, for it is the same file as gcc's. And the sources are told "gcc 15" by number (`__GNUC__`), because Arbace's compiler follows gcc's language: what they decide by it is another question, and stays as it was.

`one-own-nofortify` in `one-own`'s place leaves one guard out (fortify, below), for a compiler that refuses what it asks. `init/one.edn` says what the machine is started with, `plan/one.config` has each option's reason, `pin/one-own.tsv` what is asked of our compiler.

## The kernel

Alpine's version and patches; of its options 753, where Alpine has 1,723 and its modules. It is `b4c` (sockets, a disk) and what this machine needs beside: ext4, which also reads Arbace's own ext2 disk; the network card; cgroups, without a controller; seccomp;
and the guards below. All of it is built in. **There are no modules, so there is no key that signs them**, and nothing of the kind is in the image. Arbace's `conf` and gcc's write the same configuration file.

What the machine hasn't, so that nobody has to find out:

- **One processor**, however many the computer has. Linux for several wants ACPI or an older table from the monitor to find them by, and every unit compiled otherwise; the machine for Claude Code on Alpine's kernel can have up to four ([MONITOR.md](MONITOR.md) says what they are worth).
- **No protections against the processor's own faults, those of the Spectre kind.** A program that runs in the machine might read the memory of the machine's own kernel, and with it what other programs hold there, a sign-in among them. Your computer is guarded by its own kernel, as against any program you run.
- No ACPI, so `(halt)` stops the machine and the monitor ends with it. No io_uring; the Claude Code program goes on without it. No big pages.

## The guards within the kernel

Alpine's, taken or not. Taken means: in the configuration, and the machine by gcc starts with it. That our compiler writes them rightly the boots of its own kernel have to show.

| | here | |
|---|---|---|
| pages either written or run, the stack in pages of its own with a gap, locals cleared, the free lists in random order, user addresses closed to the kernel (SMAP, SMEP where the processor has them) | yes, as in b4c | |
| `/dev/mem`, `/dev/port` | root alone, and of memory nothing that the kernel uses, as in Alpine | a program of the user `lisp` can't open them |
| copies to and from programs held to their object (hardened usercopy) | yes | |
| lists looked at before they change | yes | Alpine's further checks of them find faults in the kernel's own work, and are left out |
| memory cleared when it is given out | yes | no cost was seen at the start |
| a guard word at the end of a frame (stack protector, strong) | yes | our compiler doesn't put arrays next to it, so an overrun may change another local first |
| another place on the stack at each system call | yes | |
| `memcpy` and the like held to the size of their target (fortify) | yes | |
| the kernel's messages for root alone | yes | |
| protections against the processor's faults (retpolines, return thunks, page table isolation and the others) | **no** | our compiler can't write all of them yet |
| marks for indirect jumps (IBT) and the processor's second stack | no | the same |
| registers cleared at a function's end | no | our compiler can, but for a return within an assembler statement; it costs time at every return |
| the kernel at another address at each start (KASLR) | no | our linker hasn't made such an image yet |
| signed modules | not needed | there are none |
| AppArmor, the BPF system call and its guard | no | AppArmor does nothing without rules, and there are none here; the call isn't there |
| KFENCE, the tests of read-only memory | no | they look for faults in the kernel, and guard nothing |

## What was tried

On 1 January 2027, on a disk made for it, without a network, the kernel by gcc. The same sessions on Alpine's kernel beside them:

| session | on this kernel | beside Alpine's |
|---|---|---|
| `small` (bash, git, busybox, curl's help) | passes | the same but for the kernel's name, memory, times and the last line |
| `commands` (eighty-nine commands beside busybox's) | passes | the same but for the kernel's name, process numbers, times and the last line |
| `inside` (curl and git with the invented outside) | passes | the same but for times and the last line; Alpine's side was held to this kernel before the guards went in, and the words are the same since |
| `first-program` (what a program may not reach) | its 14 statements hold | not run beside it that day |
| `program`: Claude Code 2.1.358, `--version`, `--help`, `doctor` | the same words as on Alpine's kernel | |

Arbace's prompt stood there 4.6 to 5.1 seconds after the monitor's start (three starts, on a busy computer with others' work), and the shell of Alpine's own start after 0.6 to 1.4: most of it is Arbace's own start. The very first start of a disk made by an
earlier version takes longer, once, for it gets the newer files then: 9 to 19 seconds. Of its 4 GiB the machine had used at most 1.9 on the computer when the prompt
stood on such a first start, and 2.3 after the Claude Code program had run; within it some 3.1 GiB were free again.

Its first screen is drawn and says, as it must here, that it can't reach its service. Nothing was tried with the real network, and nobody was signed in.

