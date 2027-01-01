# The machine's own kernel, from its configuration file

`b4-own` is the machine's kernel, made by `bin/own-kernel` from its `.config` to a `bzImage` with nothing foreign on the way: no gcc, make, as, ld, objcopy, perl, awk or
sed, and no script of the kernel's. All 1,401 files come from one commit of Arbace and one run, and our compiler refused none. Of the files, 812 are made by our compiler, among them the 785 units of
64 bits and the setup part's 20 of 16; 574 by our assembler, linker and the like; 14 are or come from the kernel's own C programs, which our interpreter of C ran; the last is the text that one of them wrote beside
its own. `results/k3/b4-own.own.tsv` says of each file who made it, its digest and what the compiler was asked; `results/k3/b4-own.own.edn` whose bytes the image has. For b4-own that took 37 job-hours: 2.8 hours in 3 slices, 8 to 14 jobs at a time.
The host had other work at the time.

**A fault of that compiler, found on 2026-12-31:** the Arbace that compiled this kernel could take a variable for unchanged though something else had written it in between, and leave out a test that rests on it (`g = 0; f (); if (g) ...`, with a `g` that `f` sets). A search of
the kernel's 773 units for the shapes known by then named 52 places to look at; 50 were tried with the compiler telling where its old answer and the right one part, two were read, and none of them was wrong. That is no proof for the rest: the kernel is to be made
again with a compiler that has the cure, and its objects compared with these. The numbers below are of the kernel as it was made.

A build may start Arbace itself, `cirun`, which is its interpreter of C, `xz`, its packer, and, with `KERNEL_EXE=compiled`, `kernel-tools`: the same tools of Arbace, compiled by Arbace ahead of time. The last is allowed as nothing else: the program says from which commit
it was compiled, and `test/own-kernel-test` wants the commit and the digest that the record names (`:compiled` in `NAME.own.edn`).

**The switches**, decided for kernel objects on 2026-12-28 (`pin/b4-own.tsv`): the register allocator, each `always_inline` function written into its callers, and `--known-calls`,
which follows a constant into a call where gcc would have put the function in place. With these, four units still call something that no object defines, because gcc never keeps the call. Each such call is a
trap, by name, in `arch/x86/kernel/fpu/signal`, `fs/proc/array`, `kernel/sched/build_policy` and `mm/swap_state`. No boot below met one.

| asked | the answer |
|---|---|
| the boot under `kdvmm`, against gcc's kernel (`ref/boot-b4.txt`) | 124 of 130 lines byte for byte, 6 in classes (the clock, the sizes of memory), 0 problems |
| the same, entered at the setup part in real mode, with a BIOS that answers (`vmm/go/kdvmm/setup.ae`) | the same numbers: the setup part's 20 units ran |
| the control: `lib/sort.c` compiled the same way with one branch turned, the rest of the build taken as it is | the judge refuses it: the kernel stops in its first moments, 0 of 130 lines (`results/k3/b4-own-fault.*`) |
| the control: the same build without our compiler | refused before a file was made: 812 files are gcc's to make |
| the vDSO, called in that kernel (`bin/vdso-check`) | clock_gettime of eight clocks, gettimeofday, time, clock_getres, getcpu and getrandom agree with the system calls, with kvm-clock and with the processor's clock; at every instruction stepped its table (`.eh_frame`) says rightly how to get out, in 18 of its 22 functions. The other four weren't called. gcc's kernel passes too; `b4-native-1`, whose vDSO has no such table, fails |
| QEMU and KVM, through its BIOS | 152 lines, as gcc's kernel gives there; the clock and the sizes differ |
| Alpine's own init and OpenRC, to the halt | twice on each kernel: 189 lines each, 183 the same with the times left out, the six the clock's and the sizes'; `e2fsck` finds the disk clean, with as many files and blocks |
| the Lisp machine's session, `init/user.session`, with 1,536 MiB | to its end: 165 lines on each kernel, only the clock's and the sizes' differ. With 768 MiB neither kernel comes to the end in 300 s, gcc's as little as ours: too little memory for two Arbaces |
| the size | 8,743,737 bytes of code and constants, gcc's 4,609,868; the image 3,572,736 bytes, gcc's 2,659,328 |

**The window to a program's memory.** The kernel may touch a program's memory only between two instructions, and objtool warns of what must not happen between them. gcc's kernel has no such warning,
ours 286, in 33 functions. `bin/window-check` walks the same paths twice: with every branch taken both ways, which gives objtool's 286 one for one, and then so that a branch goes only where the values
let it that the path itself has written down. 279 of the 286 can't happen; an earlier text here took all 73 calls for real, and only 7 are. `results/k3/b4-own-window.tsv` has the cause of each, in words of our own;
objtool's own stay in the store, and `results/k3/b4-own-window.edn` has their size and SHA-256.

| cause | calls | opened twice | closed twice | returns with it open | all | what would remove them, and its cost |
|---|---|---|---|---|---|---|
| a constant is written to the stack and asked by the next thing done: the turn of a loop of one turn, the yes or no of a condition | 51 | 25 | 157 | 30 | 263 | a jump past a question whose answer was just written. No inlining. The shape is there 5,384 times in 2,060 functions of the kernel, so code gets smaller, by some 49 kB of writes and jumps or less. All units have to be compiled again |
| the same from further back (`get_futex_key` only) | 15 | 0 | 0 | 1 | 16 | keeping, along a path, which answers are known: a larger piece of work for one function |
| so it is: a call while the window is open | 7 | 0 | 0 | 0 | 7 | putting small functions marked only `inline` in their callers. Not done yet; its cost in size isn't measured |

The 7 are calls of `has_zero` (2), `prep_zero_mask` (2), `zero_bytemask` (1) and `compat_ptr` (2), in `strncpy_from_user`, `strnlen_user` and `copy_compat_iovec_from_user`. Each is 6 to 13 instructions of
arithmetic that call nothing, so the window is open for that much longer. C marks them `inline`, not `always_inline`; gcc writes them in place, we call them. Of the other 66 calls, 53 are of such small
functions too, 10 of functions gcc's kernel also has, 3 of our compiler's own `memmove`: all of them run with the window closed. None is of a function that C marks `always_inline`, and none is a checker's.
What the second walk takes for granted: that nothing but its own code writes the places off `%rbp` in which our compiler keeps values. `bin/window-check --controls` has ten small texts it must tell apart.

**What stays outside**: `bin/lib/kernel-build` of Arbace, which starts the build, is a shell script that uses the host's `find`, `sha256sum` and `cp`; the list of started programs is the build driver's own and doesn't have
those. One thing is left as it is: the file `orc_hash.h` holds the SHA-1 of an empty text, as in the builds by make, where the script that
should make a digest fails without a word.

**The configuration file.** For `b4-own` it was written by the kernel's `conf` as gcc compiled it. Since 2026-12-31 `bin/own-config` has `conf` compiled and linked by Arbace with its own C library, 294,104 bytes; the first time that takes
8 minutes, then a configuration takes two seconds. `conf` reads the kernel's Kconfig files and asks a shell 106 questions on the way: does gcc take this option, what is the assembler called. Here it asks no
shell: the answers stand in `pin/conf-answers.tsv`, and a question that isn't there ends it, by name. All four files of `plan/` come out byte for byte as from gcc's `conf`: 1,097 options for the smallest kernel, 1,299 for the machine's,
1,537 with sockets, 4,832 for Alpine's. Given an incomplete list, one with faulty lines, a Kconfig file with an error in its grammar or two options that need each other, both programs say the same words and end with the same status (`bin/own-config judge`). `bin/own-kernel` takes this file
where the Arbace at hand can compile such a program, which the released one can't yet, and gcc's otherwise; it must have the digest of gcc's in both cases. `conf`'s lexer and parser are C that flex and bison made in the kernel's build by gcc (`pin/kconfig-made.edn`).

**What else is started that isn't Arbace's**, counted on 2026-12-31 with `strace`, or read in the scripts where it says so. The small programs of a shell (cp, sed, mkdir and the like) are left out of the table: a step that is a script starts 30 to 60 of them.
`bin/own-config`, `bin/own-kernel`, `bin/gcc-kernel`, `bin/diskimage`, `bin/fetch`, `bin/check` and `bin/vdso-check` are Arbace programs since that day, behind a script of one line: `bin/own-config b4` starts 6 programs, it was 27. Whole build trees are still copied by the host's `cp`.

| step | programs of others | what it would need |
|---|---|---|
| the configuration, `bin/own-config b4` | none | flex's and bison's work, once |
| the kernel, `bin/own-kernel build` (its record) | git, for Arbace's commit; and what `bin/lib/kernel-build` starts, above | |
| the prompt's disk, `bin/boot-user image` | none | |
| the disk with the kernel's sources, `image-kernel` | git and tar, once each, for Arbace's sources of one commit. Until 2026-12-31 also nm 772 times and ar once: the same disk's files come out without them | those sources as a pinned archive that Arbace unpacks |
| the first archive of Alpine's kernel, `first-cpio` | strip, once for each of 3 to 7 modules | `bin/repr-asm objcopy -g IN OUT` of an Arbace newer than the released one: the same bytes as strip's for 25 of 25 modules, 3 seconds each. `bin/boot-user` doesn't call it yet |
| the first program of the reference boots and its disk, `bin/diskimage` | gcc with its cc1 and as, ld, mke2fs, once each | `MAKER=arbace bin/diskimage` makes them with none of these: e2fsck finds nothing wrong with the disk, and its files, inodes, owners and times are those of mke2fs's. gcc's kernel booted with them on 2026-12-31 (`MAKER=arbace bin/gcc-kernel b4 boot`): every line of the first program is the reference's, and three lines of the kernel's tell of an archive 12 KiB larger. With `RECORD=1` they become the reference |
| the key that signs Alpine's modules, `bin/gcc-kernel alp` | none: `bin/lib/certificate.ae` makes the key and its certificate, once (`test/certificate-test` holds them to openssl; a small kernel with such a certificate, told to take signed modules alone, took one signed with the key and refused the same with a byte turned, without a signature and with another key's) | |
| the kernel that ours is compared with, `bin/gcc-kernel` (read) | make, gcc, binutils, perl, flex, bison and more | nothing: it is the judge |
