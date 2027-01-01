# A machine that builds itself: what it can do, what it lacks

The aim is a machine that makes its own programs and its own kernel, from their sources, with what is on its disk. This page says how far it is, by numbers, and which step comes next. The first step is done: a C program
written at the prompt, compiled, linked and run there.

## C at the prompt

    bin/boot-user tty-cc                                       # you type (MUSL=DIR: the C library's sources)
    (spit "hello.c" "#include <stdio.h>\nint main(void) { printf(\"Hello, %d\\n\", 6 * 7); return 0; }\n")
    (cc "hello.c") (run "./hello")
    (cc "main.c" "words.c" :to "words" :with ["-DNONE=3"])     # more files than one, with an option

`init/cc.ae`. Compiler, assembler and linker are Arbace's, loaded from their sources into the prompt's own process; no other program is started. The disk has the compiler's sources, the headers and musl's sources, and
no object file: the first program waits until the units of the C library that it needs are made, a line for each. They are kept on the disk under a key of all they are made of, and the next program takes them from there.
A mistake is told with the file, the line and the line's text, and the prompt goes on.

**Judged** (`bin/boot-user cc`, 2026-12-31, 429 s from the start to the halt): the session `init/cc.session` types a program, compiles and runs it, changes it and does so again, makes a mistake, reads it, cures it, and then writes a program of two files and
a header, changes that too, and halts. The transcript is `results/user/cc.txt`, the times left out. The two programs, taken off the machine's disk, are byte for byte those that the same lines make on a host (`cc-host`, `results/user/cc-host.tsv`).
The control (`cc-control`) types the same session on the disk that the first one left, with one branch of the compiled program turned round by the compiler; the judge refuses it, for three lines that `./words` prints. Nothing else differs but the answer whether the library's objects are there: they are, and the whole session takes 110 s.

| in the machine: one processor, 3.25 GiB, 2.5 GB of it for the heap | |
|---|---|
| the compiler loaded from its sources, once | 70 and 91 s (two boots, the host busy with other work) |
| 38 units of the C library for the first program, once | 268 and 326 s; the longest, `vfprintf`, 55 s |
| 6 more for the second | 26 s |
| a program of 7 lines, the library there | 2 to 6 s, the link 0.1 to 0.5 s of it |
| the program of two files, the library there | 5 and 10 s |
| held by the process at most | 2.7 GB |

## The first question: which program the machine is

Today the machine's one program, `/arbace`, has no C compiler in it: it reads the compiler's sources and evaluates them. Arbace's build can also make a program that has the compiler inside as machine code. It has the same
command line, so it could stand on the disk in `/arbace`'s place. One such program was tried on a host; it is of an earlier commit that can't make ordinary programs yet, so it was measured on single units.

| | the program of today | with the compiler inside | does the choice change it |
|---|---|---|---|
| its size | 979 MB | 1,167 MB | yes, 188 MB more on the disk |
| until the compiler is there, on a host with one processor | 82 to 91 s with 1.4 to 1.7 GB for the heap, 54 s with 3.2 GB | 3 s, the program's own start in it | yes |
| a unit of the C library, one processor (`strerror`, `__init_tls`) | about 16 and 15 s | 4.5 and 4.8 s | yes, about three times |
| 24 units of the kernel, 8 at once, the processor's time | 1,781 s | 703 s | yes, 2.5 times; the objects are the same, byte for byte |
| memory for those 24 | 9.0 GiB | 5.9 GiB | yes, a third less |
| a link: `hello` | 0.1 to 0.8 s | not measured | linking isn't what takes the time |
| the library's units already made | read from the disk, 0.1 to 0.3 s | the same | no |
| tools that are missing (below) | | | no |

So the answer is the second, as soon as there is one that makes ordinary programs. Nothing below depends on it but the times; those are given for today's program, and the second would divide them by about 2.5.

## How much slower the machine is than a host

Hardly, once the host is held to the machine's terms: one processor and the same limit for the heap. What costs the time is the collector.

| | in the machine | on a host, on those terms |
|---|---|---|
| 38 units of the C library | 268 and 326 s (2.5 GB for the heap) | 291 s (1.4 GB), 181 s (3.2 GB) |
| fourteen small units of the smallest kernel, on 2026-12-31 | 913 s (2.1 GB) | 930 s, in three processes |

An earlier count gives those fourteen names 144 s on a host, in the configuration of the machine's own kernel. It adds up each unit's own time; with how much memory and how many processors isn't written beside it. The 930 s, taken apart:

| | seconds of a processor |
|---|---|
| the fourteen, in all | 916 |
| of these the collector's | 565. The loaded compiler and what it keeps hold 1.1 to 1.6 GB, as much as the limit leaves the heap, so one collection follows another |
| one more part of the compiler, loaded at the first unit that asks for it | most of the 189 of `lib/kstrtox` |
| the disk | 0: no page was read again |

- **The compiler of 0d878a84ba in the place of that boot's**: thirteen of the fourteen in 590 s where the older one took 893.
- **Four processors in the place of one**: the first five in 69 s for 183, for the collector then works beside the compiler.
- **The compiler inside the machine's program** would hold less, since its own code is then no data of the heap; how much less is what the first trial has to say.

One run each, on a host with other work. That the machine's own 913 s divide in the same way isn't measured; the sums say so.

## (a) Its busybox

483 C files and one of assembler, 577 files with what else of musl it asks for beyond the units made before. All were compiled by Arbace on a host, none refused, and linked into one static program of 2.0 MB.

| | measured on a host | in the machine |
|---|---|---|
| compile | 3,447 s for the 483, added up; 354 of them under 5 s, 8 over a minute, the longest 221 s. The kernel's part of the compiler was evaluated there, C's reader was not | reckoned: 1.4 hours by those seconds, what today's program evaluates and that one didn't counted in; they were taken with 1.7 GB for the heap, so the collector is in them |
| link | 3 s, with 1.5 GB held | fits |
| disk | 13 MB of sources, the objects a few MB | fits |
| memory | 1.7 GB for the heap was enough | fits in 3 GB |

Missing:
- **An object kept for each file of one's own.** `cc` compiles all the files it is given each time. For 483 files the ones that didn't change must be taken from before, as the library's are.
- **A list of files with their options**, and `.S` files: `cc` takes `.c` alone. The assembler and the preprocessor for it are on the disk.
- **What the package's build makes before the first file is compiled**: headers gathered from all sources by a shell script, the configuration as a header, and tables written by two small C programs. Arbace's C interpreter runs
  such programs for the kernel; for these it hasn't been tried. On the host the headers were there already, made by the package's own scripts.
- **Alpine's 46 patches**: put in on the host. The machine has no word for a patch.
- **The kernel's headers for programs**: made on the host.

## (b) One unit of its kernel

Done, on the smallest kernel: `(units "lib/sort")` compiles a unit as it stands, `(unit ...)` with a change, and `(kernel)` links it in ([USER](USER.md)). Fourteen were made in one boot, none refused, 7 to 211 s each, and that kernel started.

What is left there: the record that says how each file is made is of a build by gcc, so every unit not named is gcc's code. A record of the build by our compiler would say the same commands with our objects. Memory is
enough: units of Alpine's configuration held 1.9 to 2.4 GB with a limit of 1.6 or 2 for the heap, the largest among them, only slower for it.

## (c) Its whole kernel

| | measured on a host | in the machine |
|---|---|---|
| the machine's kernel: 785 units of 64 bits, 20 of the setup part | 10.2 hours, each unit's own time added up; half of them under 30 s, 55 over two minutes, the longest 19 minutes. The build itself took 37 job-hours | reckoned from the thirteen, small as they are: 45 hours with today's program, 18 of them the compiler's own and the rest the collector's; with the compiler inside, by its 2.5, 18 in all |
| the smallest kernel: 541 C files in its image | 7.0 hours for the 537 that the larger one has too, by its times; many are shorter in the smaller configuration | not reckoned further; the best first try |
| the rest: assembler's units, headers, the build's own programs, links | | measured there: the first link 478 s, 548 files made by Arbace |
| disk | 1.6 GB for the whole tree, 96,007 files | fits: the C units read 2,939 files of it, 38 MB; the disk of `next`, 640 MB, holds what the build needs and gcc's 807 objects. Our code is about twice as large |
| memory | the largest units of Alpine's kernel held 5.0 and 5.3 GB with a limit of 7, and 1.9 to 2.4 with a limit of 2 | 3.25 GiB is the most our monitor gives a machine with a disk; one unit at a time |

Missing:
- **Going on where it stopped.** A build of a night or more must outlive a halt: a disk that is kept, and each object written when it is made, with what it was made of. The library's units have this already.
- **The build itself.** On the host the order of the work is a shell script's, `bin/lib/kernel-build` of Arbace, which calls the host's `find`, `sha256sum` and `cp`. In the machine `(kernel)` follows a recorded build. Either the record of our
  own build goes on the disk, which is little work and enough for a kernel with small changes; or the script becomes a word, which a changed configuration needs.
- **The configuration file**: written by the kernel's own program for it, which gcc compiled. Arbace's C interpreter runs other programs of the build; this one hasn't been tried.
- **More than one processor.** The monitor gives up to four, to a kernel with ACPI; the machine's own kernel has none.
- **Its own program.** `/arbace` itself is Go's compiler's work, from forms that Arbace prints: 36 to 44 GiB of memory and Go's toolchain. A machine that maintains itself needs that too one day; nothing on this page brings it nearer.
  Its first two steps are Arbace's own forms, from Arbace to Java's and from there to Go's. The first took 7.8 GB and 460 s for the 119 sources of the larger program on a host, and goes source by source; it is in `/arbace` already as machine code, so one source could be tried here. The second holds
  the whole program at once, and that is what takes the memory. The third is Go's compiler and linker, which are not on this disk.

## The order

1. **The compiler inside the machine's program**, tried by the session of this page: loading, a unit's time, memory, in the machine. An evening, once the program is there.
2. **The collector's part**: `(units ...)` with the newer compiler, a few units to a process, and what the process holds counted. Hours, not days; it decides whether (c) takes a day or two.
3. **`cc` for a program of many files**: a list with options, `.S`, and an object kept for each file. Tried on a small package of a few dozen files first.
4. **busybox from the headers made on the host**, compared byte for byte with the one made there; then its own headers made in the machine.
5. **The smallest kernel with every C unit ours**, over several boots on a kept disk, from the record of a build of our own; then the machine's kernel in the same way, and the machine started on it.
