# The machine: Arbace as the first program, and the only one

**In short.** A Linux kernel boots, and the only program on its disk is Arbace: no shell, no C library, a prompt instead. You type an expression and get its value; functions can be changed while they run.
On a kernel prepared for it the prompt also knows the kernel under it: it finds a function's C as forms and prints it, and a function typed at the prompt is compiled in the machine, loaded into the running kernel and called.
A kernel linked at the prompt is booted inside the machine and compared, and another kernel takes the running one's place from the prompt. Typed sessions are recorded and compared byte for byte, with controls.

The kernels, by the names the scripts use: **the machine's kernel**, `b4` by gcc and `b4-own` by Arbace's own tools (`plan/OWN.md`); **the kernel with sockets**, `b4c`; **the smallest kernel**, `k0`; **Alpine's configuration**, `alp`.
The machine's kernel is meant where no other is named, and what was measured before 2026-12-29 was measured on gcc's build of it. The machine has one executable, Arbace's stage 0, as
`/arbace`, from a disk of its own; on the other are our own first program (`init/first.c.ae`) and files of Arbace: `/init.ae` (`init/user.ae`), `/prompt.ae`, the terminal, `/look.ae`, `/words.ae`, `/editor.ae` and others (below).

## See it

What to type first, on one page: `plan/TRY.md`.

    HEAVY_MEM_GIB=3 bin/heavy-lock .../bin/boot-user run      # the session typed for you and judged; Arbace's lock (its bin/)
    bin/boot-user tty                                         # you type; (halt) ends it, Ctrl-] pulls the plug

The session as typed and answered: `results/user/session.txt`. What is typed: `init/user.session`.

## What it shows

| | typed | judged |
|---|---|---|
| a prompt, an expression | `(+ 1 2)` | `3` |
| the kernel's version, through `/proc` | `(kernel)` | the kernel's own line |
| what the init mounted | `(mounts)` | `/`, `/dev`, `/proc`, `/sys`, `/tmp` |
| a function changed while it runs | `(defn hello ...)` twice | the second text |
| a file written | `(spit "/note" ...)`, `(slurp "/note")` | read back, and found on the disk the guest left |
| a fault at the prompt | `(/ 1 0)` | reported, and the prompt again |
| a child started, its status read | `(run "/arbace" "-e" "(System/exit 3)")` | `3` |
| an orphan reaped | `(leave-orphan)`, `(settle)`, `(zombies)`, `@reaped` | none left; the one taken, status 7 |
| the end | `(halt)` | the kernel halts, and the host's e2fsck finds the disk clean |

`bin/boot-user run` compares the whole session with the recorded one, byte for byte, but for the version of Arbace in its first line: that must be the one the executable says of itself, whatever the record names (`bin/lib/userjudge.bash`; `test/userversion-test`); it passes on the machine's kernel and on the kernel with sockets' (`KERNEL=b4c`).
**The control** (`bin/boot-user control`) leaves the reaping out by a word on the kernel's command line: two answers differ and no other, the
orphan standing there as a zombie, status 7, and nothing taken.

`(halt)` asks for the power off; this machine is started without ACPI, so the kernel says "Power off not available: System halted instead", and the
monitor ends there.
Before that it ends all programs, closes and names what Arbace itself still has open for writing on the disk, and makes the disk read-only; if the kernel refuses, it holds the file system still, and if that fails too it says in capitals that the disk isn't left clean. A restart asked for in the machine, `reboot -nf`, ends the monitor too.

Two options of the monitor are for this (`vmm/go/kdvmm/session.ae`, its test beside it): `-session FILE` types a line at each prompt, or keys at a screen, `-tty` is a person's. With a disk it refused more than 3,328 MiB, for the
disk's registers stand there; since 2026-12-31 what is more begins at 4 GiB ([LASTING.md](LASTING.md)).

**Who runs the monitor.** For `run`, `words` and `klink` Arbace does, from the monitor's forms, `vmm/go/`: no program of Go's making takes part but Arbace itself. For `tty`, where a person waits, it is since 2027-01-01 Go's executable of those forms, made at the first start if
need be, and Arbace from the forms where there is no toolchain for that. The other steps take Go's executable of the
same forms until each has passed by the forms; `MONITOR=forms` or `MONITOR=go` says it for any step. The forms cost 3 s more at the start, or 9 on a busy host, 1.28 times the time of a small kernel's boot, and 1.1 GB more of memory.
The session of `run`, five times each on a busy host: 6.7 to 32 s in the machine, the middle one 18 s; with Go's monitor 5.9 to 23 s, the middle one 10. A change of the forms is there at the next start: [MONITOR.md](MONITOR.md).

## Measured (this host, shared with other work)

| | |
|---|---|
| the executable | 849,113,248 bytes when this was measured; 979 MB on 2026-12-31 |
| the disks | the machine's own: 16 MiB, 3 MB of them used; the executable's, 825 MiB, one file for every machine and every kernel, mapped and only read (`-disk2`) |
| from the machine's start to the prompt | 5 to 9 s in the boots with 1 GiB and more, as the host was busy or not |
| the prompt and no child: least memory | 768 MiB takes 5 s; 640 and 576 still come up, in 16 and 10 s and with a million reads of the disk; 512 gave none in 40 s |
| the same, the heap held to 200 MiB (`GOMEMLIMIT=200MiB` on the kernel's command line) | 640 MiB takes 8 s, 512 takes 10 s |
| the whole session | 1 GiB works; 768 MiB did not end in 60 s |

Measured again at 11:0x UTC, on the present init and the executable's own disk; the first init, of 06:13 UTC, still came up with 512 MiB in 7 s. What fails is not
the memory taken but the executable's pages: the heap grows, the kernel throws the pages out and reads them again, over and over. The machine's default is 1.5 GiB, far from it.

A child is another Arbace here, there being nothing else to start: the whole session's need is that of three at once.

## How small would a program of the prompt alone be

An estimate by reading, no build. Read from the executable's own function table (`.gopclntab`), code by package:

| | code, MB | functions |
|---|---:|---:|
| all | 312 | 1,645,194 |
| the crops, the compilers and their tools | 168 | 177,216 |
| what a prompt needs: `arbace/lang` | 48 | 1,089,226 |
| the Java runtime, `arbace/jrt` | 58 | 307,794 |
| Clojure's own namespaces | 10 | 22,486 |
| Go's packages | 7 | 19,146 |
| the Go forms' reader and interpreter, which `/init.ae` used for the system calls until 2027-01-01 | 21 | 29,326 |

The function table is 402 MB, more than the code, and goes by the number of functions. So a program without the crops saves over half of the code
and only a tenth of the functions: **about 500 to 600 MB, not a small program**, as long as the runtime is what it is.

The reading found why. 1,019,915 of the functions, 62 % of all, are copies: 185 Go types of `arbace/lang` (`DynSub_C`, the superclasses of
classes made while the program runs) each get some 5,500 forwarding methods of the one struct they embed (`dynCore`; Arbace's `doc/go/JRT-NOTES.md`,
SZ4, when it was 18 types with 1,300). They are 35 MB of code and, at the table's average of 244 bytes a function, up to 250 MB of table. Whether
they can be fewer is a question for Arbace, of use to every program it builds; nothing was tried.

## The terminal

The first version left the line to the kernel's terminal: backspace worked, the arrows wrote `^[[D`, and Ctrl-C did nothing. Now the init edits the line itself, in
Arbace (`init/prompt.ae`): it takes each key as it comes (the terminal's setting, ten lines, is in the same file) and has

- the arrows, Home, End, Delete, Ctrl-A E B F K U W D L, words by Alt-B and Alt-F; the lines typed before by up and down; a line longer than the window scrolls sideways;
- Tab: the names of the prompt's namespace, or of `alias/`; within a string the files' names;
- Ctrl-C at the prompt leaves the line; while something runs, interrupts it. What doesn't heed that in a second (a loop that never waits) goes on behind a new prompt, and the
  init says so: no thread can be stopped from outside.

What a prompt says is gathered and leaves in few writes: when a key is waited for, when 4 KiB are together, or 2 ms after the first of it, whichever comes first. A program that runs in the terminal
writes by itself, as before. The prompt makes CR LF of each line's end itself, with the kernel's own way of it off for that one write: the kernel would send each line alone and wait for it. On this line a byte costs
some 13 us and each look of the driver at a register 20 to 50 us, for this host is itself a guest; `(ls "/")`, 897 bytes, took 417 such looks and takes 179.

`bin/boot-user tty` tells the init the window's width at the start; of a window made wider later the editor is told by Ctrl-L, the prompt's line not at all. It sets the terminal back at the end, also when the machine or the
script is killed, and refuses in one line where it can't set it (no terminal, or not in the foreground, as under `timeout` without `--foreground`).

## The everyday words, and an editor

`(help)` lists them, `(help "ls")` tells all of one. They are Arbace's functions (`init/words.ae`; what the kernel tells of files, disks and processes is found by `init/look.ae`, in the same rows that `cmd/`'s `ls`, `df` and `ps` are made of); a list is a vector of maps, which the prompt draws as a table: `(ls)` to look at,
`(map :name (ls))` to go on with. They read what the kernel documents, `/proc`, `/sys` and the system calls; no other system's tool or its text was looked at for them.

| | |
|---|---|
| files | `ls` `cd` `show` `cp` `mv` `rm` `mkdir` `find-name` `find-text` `df` |
| editing | `edit` |
| what runs | `ps` `stop` `mem` `run` `reaped` `services` `serve` `start` `log` |
| the machine | `machine` `now` `uptime` `messages` `mounts` `kernel` `keep` `halt` |
| the network | `net` `ports` `fetch`; with a card `lookup` `digest` `trust` |
| Alpine's commands | `commands`: loads the 210 that are written anew in forms, and prints their names by kind. Then `(commands/sort "-n" "/file")` gives the text; the first of a kind takes some seconds ([COMMANDS.md](COMMANDS.md)). They refuse no more than Alpine's do, `rm` among them |

**The editor**, `(edit "/twice.ae")` (`init/editor.ae`), takes the whole screen. In a text of Arbace's, brackets and quotes come and go in pairs, the partner of the one at the cursor is
marked, a new line is indented; **Ctrl-R evaluates the form at the cursor, Ctrl-T the whole one about it**, and the answer stands below. Ctrl-S saves, Ctrl-Q leaves, Ctrl-O shows all keys.

**What they refuse, by name**: to remove, move or make anything in the kernel's own file systems, the root, or a place where something is mounted; to stop process 1, this program or a thread of the
kernel's. `rm` asks for `:all` before it takes a directory with something in it. Where Arbace isn't process 1 of a machine of its own they change nothing at all, and `halt`
ends that program alone; a test names a directory of its own (`WORDS_TRIAL`), and then they work below it.

    bin/boot-user words              # typed in the machine and judged: results/user/words.txt, the file from the editor found on the disk
    bin/user-words [--controls]      # on this host, below a directory of the test's own: results/user/words-host.txt

The machine's session holds a control too: with the refusal taken away for one call, the same `rm` does remove what it is given. The host's test plays keys into the editor and holds each screen
drawn, as a terminal would show it, to what the editor says it shows. **Found by the first boot**: `(mkdir "a/b")` after `(cd "/tmp")` made its directory in `/`, for the runtime makes a name whole by the directory it was started
in; the words now make names whole themselves, and what is judged is what is changed. That is Java's own way and no fault of the runtime: `java.io.File` takes `user.dir` once, at the start
(jdk26u, `java/io/UnixFileSystem.java`), for `getAbsolutePath`, `getCanonicalPath` and through them `mkdirs`. So `(cd ...)` moves the words, `slurp`, `spit`, the editor and the programs started, and its help says what it doesn't.

**Text that isn't saved isn't lost** when a form evaluated in the editor doesn't heed Ctrl-C: the new prompt names the file, and `(edit)` opens it with that text. It is held in memory, so not beyond `(halt)`. The
machine's session has such a form, one that ends while the next editor is open: the first version's thread then came back to the prompt and reported its own end for ever; now it ends unseen.

The names above, the keys, `(edit)` without a name, a list as a table and the monitor's refusal over 3,328 MiB were looked at on 2026-12-27 and stay as they are, but for that refusal: more memory is given since 2026-12-31. A name of yours that is one of these takes its place at the prompt, with a warning; `words/show` is still the first.

## What is on the disk, and what stays

ext2, 16 MiB, `/first`, `/init.ae`, `/look.ae`, `/words.ae`, `/editor.ae`, `/prompt.ae`, `/serve.ae`, `/net.ae`, `/web.ae`, the folder `/commands` and the empty places of proc, sysfs, devtmpfs, tmpfs and of the executable. **The executable has a disk of its own**, which nobody writes: `/first` (`init/first.c.ae`, 9 KB by our own back end and linker) mounts it at `/exe`, puts `/exe/arbace` at `/arbace` and becomes it. Before, each of the three images held it whole, 2.5 GB together; now it is there once. The monitor holds the disk in memory: what is written at the prompt is
gone at the end. So every boot starts from the same
bytes, but for one:

**`tty` keeps a disk of your own** (on by default, decided on 2026-12-27), one file, `kept/user.img` in the store, outside the work of any kernel version. A line at the start says where it lies.
`KEPT=0 bin/boot-user tty` starts with a fresh disk and leaves it alone; `bin/boot-user kept-reset` forgets it. The other `tty-` steps have a fresh disk each time and say so (a choice made while working, not yet decided).

**The start** is short because little is asked each time. What the monitor is told, and the images behind it, Arbace works out once (`bin/lib/user-tty.ae`, about 3 s); `bin/boot-user` keeps the answer in the store with a digest of all that it
follows from: the sources, the settings, the images. While that is the same, your disk alone is looked at, whether it is whole and the machine's files on it are as they were, and the machine starts after 0.1 to 0.2 s. After a change it
takes the 3 s once. The rule for a whole disk therefore stands twice, in a shell's words (`bin/lib/kept.bash`) and in Arbace's (`init/machine.ae`); `test/kept-rule-test` gives both the same disks.

- **When.** At `(halt)`, at `(keep)`, and at each save in the editor, before it says so. After a pulled plug, a crash, a kill or a closed terminal the file is what the last of these left; a file written by `spit` or `cp`
  since then is lost.
- **Whole or not at all.** The guest's disk takes the file's place, by one rename, only when it is whole: the superblock says clean, the length is right and e2fsck passes. ext2 is marked clean by the halt's remount to read-only, and
  while it is held still: `(keep)` freezes the file system (`FIFREEZE`), flushes the disk and thaws it. The monitor answers that flush when the host's file has the disk (`-disk-keep`, `vmm/go/kdvmm/disk.ae`), and with an error when it could not;
  `(keep)` says that. The whole image, 16 MiB, is written each time: 0.2 to 0.6 s on this host, as it was busy, so there is no journal and the file's form is what it was.
- **What can't take the place is put aside**: cut short, not halted, with faults, or from before the host was started anew. It lies beside the disk as `user.img.left-20270101T060233Z-1a2b3c4d`, by the date of its machine's start (UTC) and the
  first eight digits of the host's own start, and a line says so. `user.img.start` has that name while the machine runs. **No program deletes one**; from the third on a line says how many there are and how much room they take. What a
  machine leaves later takes the place of what it left before only where nothing is worse in it: closed if the earlier one is, and with the same faults or none, as `e2fsck` or our check lists them by kind and inode, without the numbers that change as the disk is written on. Else it gets a
  second name, `-2`. So a disk with a lasting fault has one place however often it is saved, and a pulled plug doesn't cost the last save. An empty one isn't kept, nor one that holds what the kept
  disk or one of the three newest put aside already holds: the same names, byte for byte, with the same kinds, owners, rights, sizes, contents and targets, whatever the times and counters say (`init/diskfs.ae`, `holds`). So a plug pulled before
  anything was written leaves nothing. That comparison starts Arbace when the bytes differ and takes a few seconds, so a line says it first; a save doesn't wait for it. What can't be compared for sure is put aside: a disk with any fault but that it
  wasn't closed, with a journal, or with bytes in its free blocks that the other hasn't. A file comes out of it with `debugfs -R 'cat /FILE' DISK`, or without e2fsprogs with `arbace init/machine.ae cat DISK /FILE`. `kept-reset` leaves these and
  names them; it deletes the kept disk, and `user.img.after` where that hadn't taken its place yet, which it says.
- **A save that the host can't keep** says why at the prompt and in the editor: no room, or the disk has faults and is put aside. The monitor leaves that word behind the disk's name (`/sys/block/vda/serial`). Nothing half stays on the host, and the
  text is still in the editor.
- **No room when the machine ends**: nobody else has what it wrote then, so what could be written stays, put aside with `-cut` in its name, and the script says that the disk could not be written whole. The monitor writes beside the file, as
  `user.img.after.part`, and renames it when it is whole; an earlier whole one is not cut by it.
- **For you alone.** `user.img` and what lies beside it have mode 0600, whatever your umask. Older ones that others could read are put right at the next start, and a line names them.
- **One machine at a time.** The monitor itself holds the lock, so it lasts as long as the machine does, also when the script is killed. The second is refused by name. On a file system without locks, or without the command `flock`, nothing starts on your disk, and the refusal says what does: `KEPT=0`, or a store elsewhere.
- **An older disk.** Its label holds the number of its form, `demo-kept-1`; another number, another disk, a cut or a faulty one is refused by name and left as it is. A disk of an older image works: the
  machine's own files on it (`first`, `init.ae`, `look.ae`, `words.ae`, `editor.ae`, `prompt.ae`, `serve.ae`, `net.ae`, `web.ae` and `/commands`) are made the present ones. One that you changed, told by its date, stays and is named; `bin/boot-user kept-renew` puts the machine's in its
  place and yours beside it, `words.ae.yours`, the next time `words.ae.yours-2`: none of them is ever removed, and the same text isn't put there twice. That is also the way out when such a change stops the machine from starting; the script says so.
- **Nothing recorded sees it.** Every other step boots an image made from the repository.

`bin/boot-user kept` tries all this in some seventy boots, about ten minutes on a loaded host, at a disk of its own (`bin/lib/userkept.ae`, `results/user/kept.txt`): the plug, a kill of the machine, of the script, of both in the
middle of the save at `(halt)` and twelve times in the middle of a `(keep)`, of both at the moment `(keep)` reports, the terminal closed, two at once, six files that are no such disk, an older image, another kernel. Its controls: with one rule taken out of a copy of the command, for three of them, the trial fails; and so it does when `(keep)` reports before the host has the bytes.

## Two prompts, services, a network inside

Ctrl-X gives a second prompt in the same world; `(serve ...)` has a program run beside it, again whenever it ends; orphans are waited for when the kernel says a child ended; and on a kernel with sockets the machine has a network with
itself. The design, the words and what judges them: `plan/SERVE.md`. Written on 2026-12-28; judged in the machine on 2026-12-29 (`bin/boot-user serve`: three boots of the kernel with sockets, `results/user/serve*.txt`), the prompts and the services on the host too (`bin/user-prompt`, `bin/user-serve`).

## Made by Arbace alone

Since 2026-12-28 `bin/boot-user` makes every disk with `init/disk.ae` too, checks the one a machine leaves with `init/diskfs.ae` and reads files off it so; where the host has `e2fsck` the disk
must pass that as well, the second opinion. `MAKER=mke2fs` makes them as before. Your own disk is made, renewed and refused by `init/machine.ae`'s rules too since 2026-12-31. What a person waits for at each `(keep)`
and each save in the editor is still e2fsprogs' where the host has them, 0.1 s against 1.5 s: is this disk whole, and did its machine halt. An image that is there already isn't made again, and your disk stays the file it is; one made anew is a copy of the new image. Made so and checked by both on the host: the prompt's disk (byte for byte
`machine.ae image`'s, listed as `mke2fs`'s) in 1 s, one of 320 MiB in 1 s, the executable's, 849 MB, in 2 s. Since 2026-12-29 the sessions `run`, `words`, `serve` and `kept` have passed on such disks. `init/machine.ae` does the same steps from the finished executable and the
finished kernel image as an Arbace program that starts no shell and nobody else's tool: `arbace init/machine.ae STEP`, with `bin/boot-user`'s environment (the file's head lists the steps).

- `init/disk.ae` makes the ext2 from a tree: superblock and descriptors with their copies, bitmaps, 256-byte inodes, directories, direct to triple indirect blocks, links, devices; blocks of 1024, 2048 or 4096 bytes. UUID,
  label, hash seed and every time are given, so a tree gives the same bytes. Written from the description of the format, not from e2fsprogs.
- `init/diskfs.ae` reads such a disk, checks what `e2fsck -fn` checks of one, and puts a file into its root (`kept-renew`).
- `init/cpio.ae` is the archive a kernel unpacks into its first root (`bin/lib/archive.ae` makes one of the host's files). `init/terminal.ae` is the lock, the terminal's settings and the monitor's process, as Go forms.
- **The machine makes the next one.** `machine.ae self` boots a disk that has these programs in `/src`; at its prompt, `(load-file "/src/machine.ae") (machine/next-disk "/next.img")` makes the disk of another machine
  from its own files. The host takes it off, holds it to its own `image` byte for byte and boots it.

**Not `mke2fs`'s bytes**, on the same tree (inode numbers, names, modes and sizes are equal): no `resize_inode`, `ext_attr` or `dir_index` (the machine grows no disk, has no attributes and no large directory), so more
blocks are free; no default mount options (`user_xattr acl`); inode tables nobody uses are holes, where `mke2fs` writes zeros.

**Where its check differs from `e2fsck -n`.** A wrong count of free blocks leaves `e2fsck -fn` at status 0, so the script takes such a disk; this check names it. The words for a faulty kept disk are `the check finds
faults in it`, the script's `e2fsck finds faults in it`.

**Still not Arbace's** between the executable, the kernel image and the running machine: the monitor where Go's compiler builds it (`bin/kdvmm --build`; its source is Arbace's forms, `vmm/go/`); the monitor runs `-disk-keep`'s command through `bash -c`, so a
kept disk still passes through a shell; the disks of `kernel`, `module`, `klink` and `alp`, staged by the script with `git archive` and binutils. The kernel's build is not this.

**Judged**, by hand on 2026-12-27, not by `make check`:

- A disk `disk.ae` made, booted by `bin/boot-user run words`: both sessions are the recorded ones and `e2fsck` finds the disks left clean. The same with `machine.ae run`.
- `e2fsck -fn` finds nothing on disks of 1024, 2048 and 4096 bytes a block, files at the edges of each level of indirect blocks, and the executable's disk (865 MB); `debugfs` reads them back equal. A tree of 10 629 files too.
- The planted faults (`machine.ae control`) are found by the check, and by `e2fsck`. Against single bits flipped in a small disk's tables, 1500 variants a run, the check was made to name what `e2fsck` names; it names a
  few `e2fsck` lets pass (block numbers in a reserved inode nobody uses).
- `machine.ae self`: the disk made in the machine is the host's, byte for byte, and the next machine's session is the recorded one.
- The trials of the kept disk (`bin/lib/userkept.ae`) are of `bin/boot-user`: a shell of a hundred lines that has the terminal, the lock and the taking of the disk, and forms for all the rest. Its controls take a rule out of the one or the other.

**What it costs.** Arbace's start is 2 s here, and `machine.ae` stays beside the running machine with about 1.1 GB, where the script holds next to nothing. `first` takes 40 s (the compiler loads), `image` 2 s, the
executable's disk 3 to 13 s on this host as it was busy, a `(keep)` about 1 s more than before.

## Its own kernel

`bin/boot-user kernel` boots a second disk, which also holds the sources the running kernel was built of: the 2,939 files that Kbuild's own lists name for its 771 C units, 38 MB, and an
index of the units, their options and their functions (`bin/lib/userkernel.ae`). At the prompt, after `(load-file "/src/kernel.ae")`:

| | |
|---|---|
| `(units "lib/h")`, `(unit "lib/hexdump")` | the units, by name; one's source, compiler, functions |
| `(where "hex_to_bin")` | its unit, address and size |
| `(running)` | the index held to `/proc/kallsyms`: **all 16,488 functions of 746 units stand there under their name and address** (the other 25 units have none) |
| `(look "hex_to_bin")` | the function as Arbace's forms, as the C printed from them, as the Rust of Arbace's translator (c2r), all made in the guest from the source |

- The session is `results/user/kernel.txt`, 21 lines, compared byte for byte; its control stands in it: one address moved by a byte, and `(running)` names that function.
- 256 functions more have no address in the index: static ones whose name and size several units share, so nothing says which is whose.
- `bin/boot-user look`: two functions of our own `init/own.c` and three of the kernel, in the three languages, **judged in the guest**: our own two against `results/user/look-own.txt`,
  94 lines; the kernel's text stays in the store, and of the whole session only the SHA-256 is here (`results/user/look.sha256`). Recorded anew on 2026-12-30, one boot, with a later Arbace, whose Rust is
  a little plainer (`!n.is_null()` for `n as usize != 0`). The boot takes two to four minutes, 1.2 to 1.8 of them the loading; then hex_to_bin 35 s, get_option 30 s, sort_r 65 to 70 s.
- It only looks and makes: nothing at this prompt changes the kernel that runs.
- Stage 0 doesn't hold c2r compiled, so the first look loads it from its sources: one to two minutes in the guest, once.
- `bin/boot-user tty-kernel` is this disk with a person at the prompt; tried once from a pseudo-terminal: `(running)`, `(made "lib/math/int_sqrt")` in 112 s, a look, `(halt)`, the terminal's settings as before.

### An object of its own kernel, made in the machine

`(made "lib/bcd")` takes the unit's source from the disk through our preprocessor, our reader and Arbace's native back end (`arbace.kernel.native.obj`, the commit in `bin/boot-user`) to
`/tmp/lib__bcd.o`; no compiler, assembler or linker of anyone else is on the disk. It answers with the object's SHA-256 and each function's size beside that of the one that runs.
`bin/boot-user made` judges it (`results/user/made.txt`):

| unit | time in the guest | object | functions, bytes of ours and of gcc's that runs |
|---|---:|---:|---|
| `lib/bcd` | 31 s | 1,408 | `_bcd2bin` 39, 18; `_bin2bcd` 63, 21 |
| `lib/clz_ctz` | 50 s | 2,120 | `__clzdi2` 25, 17; `__clzsi2` 33, 16; `__ctzdi2` 17, 6; `__ctzsi2` 23, 9; four inline ones gcc has no copy of |

- **Byte for byte the host's**: `made-host` makes the same units on the host with `bin/core-kernel native-obj` of the same commit, from the text gcc's preprocessor gives; the SHA-256s are the same
  (`results/user/made-host.tsv`). So our preprocessor in the guest and gcc's on the host lead to one object.
- The control stands in the session: `lib/bcd` with a planted fault (parameters not converted) gives another object, and the step fails if it is among the host's.
- The cost: a boot of 178 s; the back end's sources are loaded in about 70 s of it (once a boot, estimated from the first answer); 1.7 GiB held at most, in a guest of 2 GiB. With 1 GiB it did not get through in ten minutes.
- Our code is one and a half to three times the size of gcc's: it is written by templates and then looked over once.
- The object is as the back end leaves it. Kbuild runs objtool over it before the link, which the guest has not; nothing here links it, loads it or runs it.

### Code written at the prompt runs in the running kernel

    HEAVY_MEM_GIB=4 bin/heavy-lock .../bin/boot-user module   # typed for you and judged
    bin/boot-user tty-module                                  # you type; the machine has 3 GiB
    (load-file "/src/module.ae") (refer 'module)
    (define "sq" "int sq(int n) { return n * n; }")           ; the first at all waits for the headers: minutes
    (ask "sq" 7)                                              ; 49, computed by the kernel
    (define "sq" "int sq(int n) { return n * n + 1; }")       ; again: seconds
    (ask "sq" 7)                                              ; 50
    (define "cube" "int cube(int n) { return n * n * n; }")   ; another name: seconds too

The kernel's headers are read **once a session**: the frame that holds them is compiled as soon as `module.ae` is loaded, beside you, and no longer names the module; each name gets a small unit
of its own.

`define` (`init/module.ae`) compiles the function in the machine with Arbace's native back end, its frame `init/frame.c` with it (a parameter `n`, and `answer`, whose reading has the kernel
call the function), writes the versions of what they use, taken from the kernel's `Module.symvers`, puts the name into the frame's object, joins the four objects with our `ld -r` and loads the module with `finit_module`. No other
compiler, assembler or linker is on the disk. A name defined again: the old module goes, the new one comes; refused, the old one is put back. `forget` takes it out, `said` gives the kernel's lines.

`bin/boot-user module` judges the session (`results/user/module.txt`):

| | |
|---|---|
| `sq` as n * n, asked 7 and -12 | 49, 144 |
| defined again, 1000 above 10, else n * n + 1; asked 7 and 12 | 50, 1000 |
| the same with a planted fault of the back end (the branch turned round) | 1000, 145: another answer |
| with a wrong CRC of `_printk` | EINVAL, "disagrees about version of symbol _printk"; the old one answers on |
| for a kernel without SMP | ENOEXEC, "version magic ... should be ..."; the old one answers on |
| `forget`, then the kernel's list | `sq` is gone, the disk's three modules stay; the machine powers off, the disk is clean |
| a second name, `cube`, asked 3; `sq` beside it | 27, 10; `forget` takes it out alone |
| the back end and the kernel's headers, once a session, from the moment `module.ae` is loaded | 418 s beside a large build (276 s on a less loaded host, with an earlier Arbace) |
| each definition after that, of a new name too | 10 to 13 s there (7 to 9 s before); the module is 5 KB |

What was learned of the kernel, which is **Alpine's configuration**, unchanged (the machine's kernel has no modules):

- **The first program is ours** (`init/first.c.ae`): that kernel has its disk and ext2 as modules, so it loads three of the build's before there is a disk.
- **The taint is said**: 8192 (E, unsigned) stands before anything of ours, by the disk's own three modules, which our build did not sign; ours add 4096 (O, from outside the kernel's tree):
  12288. Alpine checks signatures and doesn't enforce them.
- **The versions hold, the release's name does not**: a wrong CRC is EINVAL, other options in the vermagic ENOEXEC; but of a module with CRCs the kernel leaves the release out of the
  comparison (`same_magic`), so one for "7.3.11-9-virt" loads. The session holds both.
- **Without the mitigations**: the kernel says at each load that the module was not compiled with retpolines; our `ret` and calls are plain. There is no `.orc_unwind`: the loader doesn't ask,
  and a stack trace through our function would be a guess. Whether IBT would refuse the calls was not tried: this machine shows none.
- A function that faults or never ends takes the kernel with it, as any module's would. Nothing here holds it back.
- The console's kernel lines come from a thread of their own and fall between ours, so the session turns them off (`quiet`) and reads the log.
- **Not on a host**: making and loading are separate; the calls that load stand in `init/load.ae`, on this disk alone, and refuse in any process but the first.

### The whole kernel linked in the machine

    PROGRAMS=DIR bin/boot-user image-klink                    # the disk, once (DIR: xz, cirun and the build's programs as cirun reads them)
    HEAVY_MEM_GIB=5 bin/heavy-lock .../bin/boot-user klink    # typed for you and judged
    (load-file "/src/klink.ae") (refer 'klink)
    (kernel)                                                  ; K0's bzImage, from the recorded build's commands
    (unit "init/calibrate" (number "calibrate_delay" 500000) 1000000) ; one unit compiled here, a number in one of its functions another; (argument F G I): an argument of a call; or OLD and NEW, two texts
    (kernel)                                                  ; what depends on it, and the new bzImage
    (keep-as "changed")                                       ; written to this disk, for the machine that will start it: this kernel has no kexec
    (undo "init/calibrate") (kernel)                          ; the first one again
    (units "lib/ctype" "lib/sort")                            ; units as they stand, by our compiler in the place of gcc's

**Judged** (`results/user/klink.txt`, one boot, 937 s beside a large build): the bzImage taken off the machine's disk is the host's byte for byte; after the change, the relink of 24 files and its undoing the sum is
the first one's again. The changed kernel, started, says one line otherwise, the loop's calibration, by the factor two. The control: with one header changed, `(kernel)` stops and names the first file that can't be copied.
**Fourteen units compiled in the machine** (`bin/boot-user klink-units`, `results/user/klink-units.txt`, one boot, 1,328 s on 2026-12-31): `init/calibrate` and thirteen of `lib/` (ctype, sort,
hexdump, cmdline, kstrtox, string, bitmap, find_bit, llist, refcount, rbtree, list_sort, ratelimit), their C read from the disk and compiled by Arbace in 913 s, 7 to 211 s a unit, none refused; the kernel
linked anew with them, 42 files in 106 s. That kernel, started, passes the judge of the smallest kernel's boot: 122 of 129 lines byte for byte, 7 in their classes, 0 problems. The other 560 C units' code in it is gcc's.
Three boots before it gave no record: one cut off by its script's limit, one stopped to make room, one out of memory at the sixth unit. There the C reader had kept every unit's whole text for the life of
the process (on a host 3,462 MiB held after twelve units; 1,635 to 1,960 without that); `init/relink.ae` and `init/kernel.ae` now say that no header changes meanwhile (`*stable*`), under which it doesn't.

**What comes from gcc** in a `(kernel)` without units of your own: the machine code of every C unit. Of the 1,113 files the build makes, 577 are copied from the record: the 574 objects, all
gcc's, one a C unit, and three `.s` that gcc wrote for the offsets. 15 files more, which make itself wrote, are given. **Made in the machine**: 526 by
Arbace (the 42 assembler's units, the archives, the linker scripts, the vDSO, the realmode part, the links, objcopy, the headers, what the build's shell scripts write), 5 the kernel's own small programs for
the build (modpost and mkpiggy among them), whose C Arbace's interpreter runs, and 4 what these made. xz is a static program Arbace made of its C. There is no shell, make, assembler, linker, objcopy or compiler of anyone else
on the disk. A file is copied only while all it was made of is byte for byte the record's; otherwise `(kernel)` stops and names both.

### A kernel booted inside the machine

    (load-file "/src/klink.ae") (refer 'klink) (load-file "/src/inside.ae") (refer 'inside)
    (kernel) (boot-inside)                                    ; the kernel just made, on Arbace's own x86-64 processor, a program here; its lines behind a bar
    (unit "init/calibrate" (number "calibrate_delay" 500000) 1000000) (kernel) (boot-inside)
    (differing)                                               ; the lines in which the last two boots differ, their times apart

`init/inside.ae`. The processor is `x86m`, Arbace's forms compiled by Go's compiler as Arbace itself is; it is on the disk of `klink`, made by `image-klink`. The smallest kernel's boot takes it a second. It needs no
`/dev/kvm`, and the kernel under the prompt learns nothing of it. `bin/boot-user inside` judges it
(`results/user/inside.txt`, one boot, 677 s): the 129 lines of the kernel made at the prompt are byte for byte those the host's x86m gives for the record's own; with the loop's constant changed the next boot differs in
four lines, the loop's, one address and two sizes of code; with the change undone it is the first boot again. What is no kernel is refused by name and counts as no boot. The machine's kernel was not booted so: it wants a disk, and x86m has none.

### Another kernel in the place of the running one

    bin/boot-user tty-kexec                                   # you type; `bin/boot-user kexec` types it for you and judges
    (load-file "/src/kexec.ae") (refer 'kexec)
    (kexec "/boot/b4")                                        ; five seconds later the prompt is there again, in the other kernel, with the same disk

`init/kexec.ae` puts a bzImage into memory by the kernel's own `kexec_load`, ends what runs, leaves the disk clean and has the processor go on in the new kernel, which mounts the same disk and starts the same first
program. What the new kernel is told (the memory's map, its command line, 22 bytes of code) the prompt writes itself. Judged by `results/user/kexec.txt`, 55 lines: a file written under the first kernel is read under the second; of the
index's functions none stands in the first kernel where it says and all do in the second; a file that is no kernel is refused with nothing ended.

- **The first kernel is of Alpine's configuration**: it has KEXEC, the machine's kernel has not, so from the machine's kernel there is no way on; the session shows its refusal. No kernel was built for this.
- **Alpine keeps kexec shut**: `kexec_load_disabled=0` on the command line opens it. The machine's line has it for these steps alone.
- **`nox2apic` stands there too.** That kernel switches the interrupt controller to x2apic mode and leaves it so. The build of the machine's kernel by gcc then stops at its first access to it, before its console is up, for without ACPI's tables it
  doesn't take that mode over.
- **Not on a host**: the system call stands in `init/kexload.ae`, on the guest's disk alone, and the file refuses in its first form, before
  anything is defined, unless it is the first program of a kernel whose command line starts `/init.ae`; the word itself asks once more for process 1. The session has it refuse in the guest twice: in another process,
  and under a command line laid over the real one. `init/load.ae` (modules) has the same; the session of `module` passes with it. `test/guest-only-test` reads, and never runs, that these calls stand there alone; twenty-eight planted faults, each told.

### The machine makes its own next kernel

    PROGRAMS=DIR bin/boot-user image-next                     # the disk, once (DIR as for image-klink, and kallsyms.nodes)
    bin/boot-user tty-next                                    # you type; `bin/boot-user next` types it for you and judges
    (load-file "/src/klink.ae") (refer 'klink) (kernel)       ; B4, the kernel of "See it", from 1,369 files
    (unit "fs/proc/version" (argument "version_proc_show" "seq_printf" 2) "\"Arbace\"") ; one argument of a call, compiled here by Arbace
    (kernel) (load-file "/src/kexec.ae") (kexec/kexec (str "/out/" goal)) ; linked again; and the machine goes on in it
    (init/kernel)                                             ; "Arbace version 7.3.11 ..."

Of the kernel's compiled C units 807 are gcc's objects and one, the changed one, is ours; what is made in the machine is the rest and the links. Judged by `results/user/next.txt` (one boot, 1,017 s on 2026-12-31; 1,945 s before each step had a process of its own): the vmlinux made at the prompt is the host's byte for byte, the one gcc and ld made; the kernel that then takes the place of the running one names itself by the changed word.
Alpine's kernel runs first, for it can `kexec`; from the machine's kernel there is no way on.

- **Made in the machine**: 548 files by Arbace, 6 programs of the build that Arbace's C interpreter runs, 4 files these make; nothing is refused by our tools. **Copied from the record**: 810, of
  them 807 objects, gcc's machine code of the C units. The changed unit alone is our compiler's.
- **What it takes**: 3.25 GiB for the machine, the most our monitor gave one with a disk until 2026-12-31 (5 GiB with the monitor and its disks). The first link 520 s with the start of the first tools before it, the unit 166 s,
  the second link 1,180 s for 25 files. Since each has a process of its own (2026-12-29): 478 s, 160 s and 285 s.
- **Why the second is slower: the collector.** Measured on the host with one processor, as the machine has (2026-12-28): the session's three steps in one process, the collector's own trace read. Both times it is the
  same 25 files, the whole kernel's links among them; the other 1,344 files of the first link are the small ones.

  | the 25 files | heap's limit | took | collections | processor time of the collector |
  |---|---|---|---|---|
  | in the first link | 2,560 MiB | 290 s | 17 | 28 s |
  | in the second, the back end loaded and one unit compiled by it | 2,560 MiB | 903 s | 150 | 630 s |
  | in the first link | 4,096 MiB | 274 s | 8 | 14 s |
  | in the second, as before | 4,096 MiB | 600 s | 51 | 225 s |
  | in a process of its own that never loaded the back end | 1,500 MiB | 462 s | 108 | 139 s |

  With the back end loaded 1.3 to 1.8 GB of the heap are in use for good, and at 2,560 MiB nothing is left between that and the limit: one collection after another. The limit now follows the machine's memory (768 MiB below
  it), but that is what it was: the machine had the most it could have then. With 1.5 GiB more a third of the time goes, and the process then held 4.8 GB. A process of its own
  for `(unit ...)`, whose heap goes with it, promises more: below.
- **A link broken off** (Ctrl-C, or its process killed): what it had begun counts as changed, so the next `(kernel)` makes that again; a first link that was broken off begins from the start. Tried in a machine with a unit's process ended by Ctrl-C and links ended for want of memory (`apart`); going on after half a link was not.
- **A source edited by hand on the disk is seen**: `(kernel)` asks of each file whether a source of it was written since (`arbace.asm.recorded/touched`; the record says which the compiler read). What Arbace makes of it is made again;
  gcc's object of such a unit isn't copied, and `(kernel)` stops and names the unit, the source and the way on, `(unit ...)`. An object made here before the edit is named so too. The question goes by the files' times: the disk's own
  have 1970's. 6.5 s on the host for the smallest kernel's 1,087 files, 9 for the machine's kernel's 1,343.
- The bzImage around the vmlinux is not the host's: our gzip packs the same bytes into some KB less.

#### `(kernel)`, `(unit ...)` and `(units ...)` in processes of their own

Written 2026-12-28, judged in the machine on 2026-12-29: `klink` (686 s in all, where the way before took 2,070 on a more loaded host: the first link 208 s, a unit 74 s, a link after a change 104 and 98 s) and `apart`. What is measured below was measured on the host.

- **The cause sat in process 1.** Whatever a namespace loaded holds stays held as long as its process lives: nothing unloads the back end. After the first link 0.95 GB of the heap are in use, with the back end 1.3 to 1.8 GB.
  So each of the three words starts `/arbace` anew, one at a time, and waits (`init/klink.ae`); that process loads the linker or the back end, does the work and ends (`init/relink.ae`). The prompt holds what a prompt holds.
- **In**: `number` and `argument` only search a text, so the prompt applies them, puts the changed text in the unit's place, and after the wait the old one again with its own date, also after Ctrl-C. To `(kernel)` go the files changed
  since the last link.
- **Out**: the object and its `.by` in `/objects`, and what the word answers, a form in a file. No pipe: the lines go to the console as they come.
- **A process that doesn't end by itself.** It says of itself that it goes first when memory is short (`oom_score_adj` 1000). No answer in the file, and the kernel's count of processes it killed for memory has risen: the word says
  so, and the prompt lives. Where memory is short but not gone the kernel kills nobody: it drops the running programs' pages and reads them from the disk again (seen on 2026-12-29 in a machine of 1 GiB: half an hour, 280 million sectors read, no end); so the prompt asks once a
  second how many pages were read again (`workingset_refault_file`), and after twenty seconds of 2,000 a second it ends the process itself and says the same. Of `(units ...)` the unit it died of is refused by name, and a new process goes on with the rest. Ctrl-C ends the process and what it started, and only then the prompt comes back.
- **The guard** is asked twice. The prompt's words ask for process 1 of a kernel started for `/init.ae`; the process they start asks for such a kernel and for a parent that is process 1. `kexload.ae` keeps its own question: `kexec`
  is process 1's alone. `test/guest-only-test` reads the two questions word for word, and that each word that writes asks first; seven of its planted faults are of these. No host runs the refusal.
- **Judged by** `bin/boot-user klink` and `next`, as before, and `apart` (`init/apart.session`): in a machine of 1,280 MiB both a link and a unit are killed, the prompt goes on, and after Ctrl-C the text and its date are the old ones.
  (1 GiB no longer does: Arbace's executable is 979 MB, and the process is killed before it can say a word. On a slow host the prompt may go on before the process has ended, a second after Ctrl-C; the record has it ended by then.)
- **Memory to expect**, in the 3,328 MiB: the prompt 0.2 GB of heap; a unit 1.76 GB at the most (measured in the machine by `made`, limit 1,500 MiB); a link 1.97 GB with the limit at 1,500 MiB (measured on the host). The limit of such
  a process is the prompt's less 256 MiB: 2,304 MiB in `next`, 2,144 in `klink`.
- **Time to expect**: the second link's 25 files 290 to 462 s on the host instead of 903 (in the machine the 903 were 1,180), and 20 s more each time to load the linker. Each `(unit ...)` loads the back end again, about a minute on the
  host: give several units to one `(units ...)`.
- **What is lost**: what someone redefines of the linker or the back end at the prompt; a new process has the disk's `/src`.

## On the kernel by Arbace's own tools

    KERNEL=own bin/boot-user run words control kernel made look kexec kept klink
    bin/boot-user tty                                         # takes that kernel by itself, where it is built

`bin/own-kernel` makes it from its configuration file, no other program in the build (`plan/OWN.md`); it takes hours. The sessions and their records are those of gcc's kernel. Only
answers that tell of the image itself differ: where a function stands, how large it is, who compiled the unit. `bin/lib/usersaid.ae` holds each of those to the image's own symbols and objects and then puts the
recorded answer in its place, and the judge compares the rest byte for byte. Its controls: `test/usersaid-test`, fifteen changes, each told. A unit without a compiler's name in it is Arbace's: gcc writes its own.
Where our kernel has a function of ours that gcc's has not (`__ffs64` in `lib/clz_ctz`), its size is held to the host's own object of the recorded sum.

Judged on 2026-12-29, and again on 2026-12-31 for `kernel`, `look`, `made`, `kexec` and `klink`, `results/user/own-b4-own.txt`. `klink` ran there on the 29th with the monitor from its forms: 768 s for the 686 on gcc's kernel with Go's monitor (one run each, another load), the `bzImage` made inside the host's byte for byte.
Not tried on it: `apart`, `inside`; `serve` needs sockets, which it has not; `module` and `next` start on Alpine's configuration. `(init/kernel)` names gcc 15.2.0: that is the configuration file's word, not the compiler's.

A kernel from elsewhere, of the same configuration, can be tried too: `KERNEL=FILE` (the head of `bin/boot-user`). Alpine's configuration by gcc has its own records of the first seven steps, `results/user/alp/`. Its kernel lies
at another address each time; for `kernel`, `look` and `made` these machines have `nokaslr`.

## From one kernel into the next

The machine's kernel has no KEXEC, so from it the prompt can't replace its own kernel. It gets none: another option would be another reference, and every session again. Alpine's configuration has KEXEC, and the way goes on from there.

## What it does not do

- Users and logins, a network that leaves the machine: none, but for one trial (`bin/boot-user internet`, `plan/SERVE.md`) and the machine for Claude Code (`plan/CLAUDE.md`). A program started by `(run ...)` gets no keys; `(sh ...)`, on a disk with a shell, gives it the terminal (`plan/CLAUDE.md`). (A second prompt, services and a network inside: `plan/SERVE.md`.)
- The init waited for orphans by looking at `/proc` four times a second; since 2026-12-28 it looks when the kernel says that a child ended: over ten idle seconds not once.
- The runtime writes a small cache at the root (`/.cache/arbace`), `HOME` being `/`.
