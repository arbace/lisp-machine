# Contemporary Lisp Machine

**An Alpine Linux kernel, a userland that grows step by step, and Arbace's prompt and compiler: one stack from the ground up. The aim is to hold all of it in one homogeneous Lisp, in a machine that builds and maintains itself.**

[Arbace](https://github.com/arbace/arbace) is a Lisp that reads programs of other languages into its own nested lists, called forms, and runs, compiles or prints them. This machine is its environment. In the end the kernel's C, the userland and the compiler are all to be
forms of it, to be read, changed and compiled at the prompt.

The Lisp is the form, not the content. The form helps to develop, understand and maintain; the content is what Alpine Linux does, its kernel, its services and what a person finds at the prompt, to be reproduced faithfully. The principles are decades old and once lost
their ground to speed, so three things are to be measured side by side here: how much is held in forms, how faithful it is to Alpine, how fast it is against the original.

**Today** a Linux kernel starts, compiled, assembled and linked by Arbace alone, and then there is a Lisp prompt and nothing else: no shell, no C library, no other program. The kernel is Alpine's version in a smaller configuration of ours. Of
Alpine's own userland (musl, busybox, OpenRC, apk) nothing is there yet: the words at the prompt are our own. A second machine, the one for Claude Code, has Alpine's own files on its disk, with 182 of the
commands in Arbace's forms before Alpine's.

Of building itself it does a first step: at the prompt one C file of the kernel is changed and compiled, the kernel linked, and the machine goes on in it. In that step the kernel's other files are still gcc's, and Arbace's own
executable is built outside, by Go's toolchain.

## Try it

You need Linux on an amd64 processor with `/dev/kvm` (all this was made on Alpine Linux edge; another Linux has not been tried), and a checkout of Arbace beside this one (`../arbace`, or `ARBACE=DIR`). Two commands in Arbace's directory first:

    bin/seed --build                     # its stage 0, built from a pinned seed (network)
    bin/repr-c gcc fetch                 # gcc 15.2.0 by its pin, unpacked beside the system's and not installed (network)

The first build of Arbace is large: about 33 GB of free memory, 20 GB of free disk (10 GB of it stay, most of them Go's cache) and about 15 minutes on 64 threads. It needs Go 1.27.1 in the version of the TamaGo project, built from its sources (https://github.com/usbarmory/tamago-go); `ARBACE_GOROOT=DIR` says where it is. Arbace's README says more.

Then, in this directory:

    bin/fetch                            # the kernel's source and Alpine's patches, by their pins (network)
    bin/gcc-kernel b4 config build       # the machine's kernel by gcc, some minutes; bin/own-kernel all then makes it by Arbace alone, many hours
    bin/boot-user tty                    # the prompt, mostly within 10 seconds; it says which kernel it runs on

**It takes an Arbace of the commit that `bin/lib/user-disks.ae` names, or a later one**: the back end that compiles C, for the machine's first program and its own kernel, came with it (`AT=DIR` names another checkout that has it).

Type `(help)`; `(halt)` ends it. What to type next: [plan/TRY.md](plan/TRY.md). `make check` holds the records to each other, light and without a guest; `make help` lists the rest.

## The three measures

| | today | how |
|---|---|---|
| **held in forms** | <!-- numbers:forms -->90.2 % of the 5,139,901 bytes of this repository's code are forms; 40.3 % are Arbace's own Lisp, the other forms hold programs in Go, and one in C, as they are, not rewritten in Lisp<!-- /numbers -->: the monitor, Alpine's commands and what finds out of files and processes for them. The rest is shell and a little C. A file counts as what its first form is. Not counted: the kernel; Arbace itself | `bin/numbers` |
| **faithful to Alpine** | the kernel: Alpine's version and patches, not its configuration. Alpine's own busybox, musl and OpenRC, compiled by Arbace, gave in a machine what Alpine's gave: 176 commands typed, no line of 7,469 different (31 December 2026; those disks are not in this repository). Of busybox's 309 commands 208 are written anew in forms (and util-linux's `chrt` and `taskset`) and compared with Alpine's, case by case; what differs is meant and listed ([plan/COMMANDS.md](plan/COMMANDS.md)). On the disk of Claude's machine they come before Alpine's, but for those that start another program in a way of their own, such as `timeout` (not decided yet), those that need a mark as root's, such as `su`, and those that on Alpine also set something, such as `ip`. Eight commands have a word of the same name at the prompt, which answers with data, by design; `(commands)` there has all of them as functions | `test/commands-test`, `test/commands-search`, `test/commands-files-test`, `test/commands-small`, `test/commands-awk`, `test/commands-archive`, `test/commands-machine`, `test/commands-screen`, `test/commands-root`, `test/shell-test`; the other commands are to come |
| **speed against the original** | <!-- numbers:speed -->24 short lines at the prompt take 1.20 times as long on the machine's own kernel as on gcc's of the same source and configuration<!-- /numbers -->. Our commands take 0.01 to 2.4 times busybox's time over text or a tree of files; the start of one, `echo`, 2.1 times | `bin/prompt-speed`, `test/commands-test --time`, the same of the others; the first goal is below |

### Decent speed, a first definition

The same work takes at most twice as long as on Alpine, and the prompt always feels immediate.

| | decent, as a first goal | today |
|---|---|---|
| **short lines at the prompt** | an answer within 0.1 s | <!-- numbers:prompt -->0.03 s on average, the slowest, `(ls "/")`, 0.11 s<!-- /numbers --> |
| **the machine's own kernel** against gcc's of the same source and configuration | at most 1.5 times the time | met for the short lines (the table above). The weak spot is a program's start: 4.9 times the kernel's instructions, for our compiler doesn't put small functions in the place of their calls yet |
| **everyday commands** (listing, searching, sorting) against Alpine's | half of them within 2 times, none above 5 | met for those that are there ([plan/COMMANDS.md](plan/COMMANDS.md)) |
| **a recorded session of Claude Code**, without the waiting for the model | at most 1.5 times | not possible yet |
| **the machine's kernel compiled by Arbace** | within an hour | 2 h 50 min on the host it was made on, with 8 to 14 jobs; gcc two and a half minutes there, with eight jobs |

Until the rounds of optimization, which come once the essentials are in place, forms go before speed: up to ten times slower is written down and kept, more than that blocks the work and is cured first. The figures are a judgment and move with what is measured.

## What is proven

Written by `bin/numbers` from the records. A *session* is what was typed at the prompt and answered, compared byte for byte with the recorded one; only the version of Arbace in its first line is held to the Arbace that runs.

<!-- numbers:today -->
| | | record |
|---|---|---|
| C units of the machine's kernel compiled by Arbace | **774** in the kernel, 20 in the setup part, 13 in the wrapper and the vDSO; **none by anybody else** | `results/k3/b4-own.own.edn` |
| files of that build, by who made them | 1,400 of 1,401 by Arbace's tools, the last a text that one of the kernel's own programs wrote, run by Arbace's interpreter of C; programs started: `arbace`, `cirun`, both Arbace's | `results/k3/b4-own.own.tsv` |
| that kernel's boot against that of gcc's build | 124 of 130 lines byte for byte, the others checked number by number; begun at the setup part: 124 of 130 lines | `results/k3/b4-own.txt`, `-setup.txt` |
| sessions passed on that kernel | 9: control, kept, kernel, kexec, klink, look-own, made, run, words | `results/user/own-b4-own.txt` |
| sessions recorded, on kernels built by gcc | 23, 1,354 lines typed and answered | `results/user/` |
<!-- /numbers -->

Each judge has controls: things with one fault put in that it must refuse. `make check` runs most of them too, `make host` and `make net-tests` others.

## What there is, and what is to come

| | today | to come |
|---|---|---|
| **the kernel** | Linux 7.3.11 with the patches of Alpine edge's `linux-virt`, in a smaller configuration of ours. gcc's build of it is what the sessions were recorded on; the one by Arbace's compiler, assembler and linker passes nine of them and is what the prompt starts on, where it has been built | Alpine's whole configuration by our compiler: the machine settles on it. By gcc that kernel is there |
| **its configuration file** | written from our list of options by the kernel's own program `conf`, which Arbace compiles (`bin/own-config`): byte for byte the file that gcc's `conf` writes, for each of our four configurations, Alpine's among them. `conf`'s lexer and parser are C that flex and bison made, on the host. It needs an Arbace newer than the released one; with that one the file is gcc's, and `bin/own-kernel` says so | the machine on Alpine's own file; the lexer and the parser made by Arbace too |
| **the userland** | a prompt, some thirty words, an editor, a second prompt, services, a network inside the machine, a disk that is kept. All of it Arbace. A network card is there in trials, with an invented outside inside the monitor and once with the real one ([plan/SERVE.md](plan/SERVE.md)) | first Alpine's own programs (musl, busybox, OpenRC, apk) held in Arbace's forms and compiled by Arbace, as the measure; then words of our own, command by command, compared with them. Not there today: users, logins, a network to outside for every day (Claude's machine has a user and five hosts) |
| **a program from outside** | the Claude Code program, put in by its own installer, on Alpine's own files: from bash, from Arbace's prompt, or, by a word at the start, with Arbace as the first program. No session of a signed-in one is recorded ([plan/CLAUDE.md](plan/CLAUDE.md)) | a whole working session with it, started from the prompt. That program is closed source: it is never shipped here and never counted as held in forms |
| **a changed kernel** | one C file is changed and compiled in the machine, the kernel linked there, and the machine goes on in it. 807 of its compiled C units are gcc's, one is ours. It starts from Alpine's configuration by gcc, for ours can't start another kernel; so it goes one step, not two | every object ours; from our kernel into our next |
| **the same bytes** | made in the machine as on the host: the smallest kernel's `bzImage`, and the machine's `vmlinux`. Its `bzImage` differs, for our gzip packs smaller | |
| **the whole kernel compiled inside** | 14 of the smallest kernel's units, in 15 minutes of a boot of 22 | all of them |
| **Arbace compiled inside** | functions at the prompt, as in any Lisp | its own executable. Today Go's toolchain builds that, on a host |
| **a machine in the machine** | the smallest kernel, on Arbace's own x86-64 processor, a program at the prompt | by `/dev/kvm`, with a prompt of its own |
| **processors** | amd64 with `/dev/kvm`; everything above ran in a machine that was itself a guest. arm64: a beginning, `bin/vmm64` | real hardware; the whole machine for arm64 on macOS, by Apple's Hypervisor.framework. A machine inside the machine can't be tried there yet: that needs an M3 or newer |

## What comes from others

- **Linux and Alpine's patches**: fetched by their pins, never edited, never committed ([LICENSE.md](LICENSE.md)).
- **Go**: its compiler and runtime are in Arbace's executable. The monitor, the program that is the machine's hardware (`vmm/`), is written as Go forms; Arbace runs them itself for `tty`, `run`, `words` and `klink`, for the other steps it prints them as Go and Go's compiler builds that.
- **gcc and the host's binutils**: the kernel that ours is compared with, and the answers that `conf` gets to its questions about a compiler ([pin/conf-answers.tsv](pin/conf-answers.tsv)). No byte of the kernel by Arbace's tools comes from them; it names gcc in its version line because its configuration file does.
- **Shell**: the commands of this repository, and a few of its checks. They are to become Arbace, as the judges in `bin/lib` and all that was Python have.

## Terms

- **Arbace**: a language in the family of Lisp, derived from Clojure. It reads programs of other languages into its own data, nested lists called **forms**, and runs, compiles or prints them.
- **Process 1**: the first program a kernel starts. Here it is Arbace, after 9 KB of our own C that finds it.
- **The monitor**: the program on the host that gives the kernel its processor, memory, serial line and disks. **Guest**: what runs in it. **Host**: the computer you sit at.
- **Record**: a file in `ref/` or `results/`, written by a script, never by hand. **Reference**: the record that others are judged against. A record of December 2026 may name the commit of Arbace or of kernel-demo that made it by an id that nobody can open: those were states of work before it was published, each branch as one commit.
- **Unit**: one C file as the compiler sees it, all its headers included.
- **The machine's kernel** is `b4` in the scripts, `b4-own` when Arbace's tools made it; **the kernel with sockets** `b4c`; **the smallest kernel** `k0`; **Alpine's configuration** `alp`.

## Rules

- The kernel is fetched, never edited and never committed: no source, no `.config`, no image, no form of it.
- What mounts, loads into a kernel or replaces one refuses outside the guest, before it does anything (`test/guest-only-test`).
- Nothing listens on the host. Nothing leaves the guest but in two places, both started by hand: `bin/boot-user internet`, a trial, and `bin/boot-claude`, the machine for the Claude Code program ([plan/CLAUDE.md](plan/CLAUDE.md)). They may connect to the addresses of five named hosts, port 443, and there the first message must ask for one of the five by name. What is encrypted after that can't be seen: a request for another site that the same provider serves at that address would get through ([what the list can't do](plan/SERVE.md#what-the-list-cant-do)).
- Whatever is claimed has a record, and a record has a check with a control. What hasn't run is said to be to come.
- Homogeneity goes before speed, unless that blocks the work: more than ten times slower than the original does.

## Where things are

| | |
|---|---|
| `init/` | the userland, Arbace's forms: `user.ae` (the start), `prompt.ae`, `program.ae`, `pty.ae`, `who.ae`, `look.ae` (how the kernel is asked, and what it tells of files and processes), `words.ae`, `editor.ae`, `serve.ae`, `net.ae`, `web.ae`, `kernel.ae`, `module.ae`, `klink.ae`, `kexec.ae`, `inside.ae`, `disk.ae`, `diskfs.ae`; `*.session` is what is typed; the first program is `first.c.ae`, C as forms |
| `bin/` | `boot-user` (the machine), `boot-claude` (the one for Claude Code), `own-kernel`, `gcc-kernel`, `kdvmm` (the monitor), `vmm64` (the beginning of one for arm64, vmm/arm64, once on an M2 Max a Linux with Arbace as its first program; the disk and the card so far on our own processor in Go alone), `boot-user64` (its machine on a disk that lasts), `fetch`, `judge-boot`, `prompt-speed`, `check`, `numbers`; each says at its head what it does |
| `cmd/` | Alpine's commands written anew in Arbace's Go forms, 210 so far (`cat`, `sort`, `ls`, `grep`, `sed`, `cp`, `rm`, `awk`, `tar`, `less`, `top` ...): `bin/commands` builds them, `test/commands-test`, `test/commands-search`, `test/commands-files-test`, `test/commands-small`, `test/commands-awk`, `test/commands-archive`, `test/commands-machine`, `test/commands-screen` and `test/commands-root` judge them beside busybox ([how](plan/COMMANDS.md)); `sh` is there too, called `lispsh` beside Alpine's ([how](plan/SHELL.md)); Claude's machine has them on its disk, but for `timeout`, `su`, `ip` and their like, and the prompt has them as functions, by `(commands)` (`init/commands.ae`) |
| `vmm/` | the monitor, `go/`, in Arbace's Go forms and its tests ([how to change it](plan/MONITOR.md)) |
| `pin/`, `ref/`, `results/`, `test/` | what is fetched, by digest; the references; the records; the checks |
| `plan/` | [CLAUDE](plan/CLAUDE.md) (the Claude Code program in a machine), [TRY](plan/TRY.md), [USER](plan/USER.md) (the machine in full), [SERVE](plan/SERVE.md) (prompts, services, network), [OWN](plan/OWN.md) (its own kernel), [SELF](plan/SELF.md) (C compiled at the prompt, and what the machine lacks to build itself), [LASTING](plan/LASTING.md) (a disk that lasts, snapshots, more memory), [MONITOR](plan/MONITOR.md) (the monitor's source), [EDGE](plan/EDGE.md) (the pins, and how they move), [COMMANDS](plan/COMMANDS.md) (Alpine's commands in forms) |

What is built stays out of this directory: in the store, `LISPM_STORE`, by default Arbace's `.tmp/lisp-machine`.

## Where it comes from

The machine began in [kernel-demo](https://github.com/arbace/kernel-demo), where Linux is translated to Rust. Records, configurations and `pin/toolchain.edn` still name a few scripts and pages of kernel-demo: their digests are recorded, so they stay as they were. This repository depends on Arbace alone. The references in `ref/k0/` and `ref/b4/` that serve
as the judge's controls (a build at another path, one with a planted fault) were made there and can't be made again by a script of this repository; `bin/gcc-kernel` makes the kernels and their boots.

Licensed under the Eclipse Public License 1.0 ([LICENSE.md](LICENSE.md)).
