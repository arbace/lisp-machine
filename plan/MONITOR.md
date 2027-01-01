# The monitor, and how to change it

The monitor (`kdvmm`) is what the kernel sees as its machine: processor, memory, serial line, disks, network card, clock. It is a Go program written as Arbace's forms, in
`vmm/go/kdvmm/`, 33 files that each say at their head what they are, and their tests. Begin with `main.ae`'s head; `virtio.ae`, `disk.ae` and `store.ae` show how a device is made.

## Processors

`newMachine` opens KVM and gives a `machine`, which has the memory; the machine gives a `processor` by number; a processor has `run` and `kick`. Each belongs to one thread of the host, and its exits are served one processor's at a
time, so a device needs no lock of its own. How one processor starts another and what they send each other is KVM's.

`-cpus N`, 1 to 4, needs `-acpi`; 1 is the default. Measured on 2026-12-31 with Alpine's kernel, on a busy host that is itself a guest, without the hardware's help for messages between processors:

| | one | two |
|---|---|---|
| two loops of the shell at once (one alone: 9 to 10 s) | 22.4 s | 11.1 s |
| a byte there and back between two threads, by pipes, median | 8 us | 48 us across the two; 8 us when Linux may choose |
| `claude --help`, medians of 30 | 0.05 to 0.06 s | 0.05 to 0.06 s |
| to the prompt | 4.1 to 4.6 s | 4.3 to 4.8 s |

So two are worth it for work that runs side by side, and not for one program. (These starts were before what follows.)

## Memory ahead of the guest

A page that the guest touches for the first time is an exit to KVM. On this host, itself a guest, one takes some 60 us, so memory came at 60 MB/s; and Alpine's kernel touches each page as it takes it, to clear it. That was most of every
start. Since 2026-12-31 a thread of the monitor looks which blocks of 2 MiB have been begun and gives them whole, and up to four more behind blocks in a row (`ahead.ae`; `-ahead=false` leaves it out). Measured in turns:

| | without | with |
|---|---|---|
| Alpine's kernel to the shell's prompt, 4 GiB | 3.8 to 5.5 s | 0.6 to 2.1 s |
| the first `claude --help`, a program of 317 MB | 3.6 to 4.0 s | 0.51 to 0.52 s |
| our own disk to Arbace's prompt | 18.3 to 22.9 s | 5.5 to 6.5 s |
| this host's memory at the most: a machine of 4 GiB that does nothing | 284 MiB | 295 to 299 MiB |
| the same after `claude --help` | 503 MiB | 497 to 522 MiB |

So it costs some 15 MiB here, for a Linux fills the blocks it begins. A guest that touched one page in each block would take all of its memory. A guest that takes no memory costs one short call every 10 ms. It needs Linux 6.11 on this
host; without it all is as before.

What a page costs, tried with a guest that writes one byte in each page of 512 MiB:

| | us a page |
|---|---|
| as it was; the same with memory not at a multiple of 2 MiB | 59 to 67; 65 |
| the host's pages there before (`MADV_POPULATE_WRITE`, 2 us a page) | 64 |
| `MADV_HUGEPAGE`, memory at a multiple of 2 MiB: the host found big pages for 61 of 256 blocks | 78 |
| the same, all populated before: 148 of 256 | 28 |
| KVM's entries made before (`KVM_PRE_FAULT_MEMORY`, 0.6 us a page), the host's pages not written before: each comes back at its first write | 129 |
| both before | 3 |
| the thread: the block begun alone; and up to 4 more; up to 16 | 5.6; 3.5; 3.4 |

So neither the host's own page nor the alignment is what costs, but the exit. All before the start would take 4 GiB of this host in some 3 s. To close memory and open it at a touch (`mprotect`) doesn't go: KVM doesn't say which address it was.

## The cycle

    edit vmm/go/kdvmm/disk.ae
    bin/kdvmm --test                    the tests                                          6 s
    bin/kdvmm --build                   Go's executable of it                              2 s
    MONITOR=forms bin/boot-user run     a machine on it, run by Arbace: nothing is built   3 to 9 s more at the start

`bin/boot-user` and `bin/kdvmm` see a change by themselves. A mistake is told by the forms' file and line, whoever finds it:

    vmm/go/kdvmm/virtio.ae:69:12: m.isrr undefined (type *mmio has no field or method isrr)
    vmm/go/kdvmm/virtio.ae: java.lang.RuntimeException: EOF while reading, starting at line 47      a bracket is missing in the form that begins there

`bin/kdvmm --go DIR` writes the whole as Go, laid out as gofmt does, for who reads that more easily. Nobody edits that text: it is printed anew each time.

## Files that two programs share

The monitor for arm64 is a program of its own. What isn't a PC's in this one, it takes from here: the files of `vmm/go/kdvmm/` without an `in-ns`, eighteen of the devices, the network and the session, a
flush and the cage for Linux with the calls' numbers on x86-64 and arm64, and twelve of their tests. Each program lists and loads them where they lie, `(load "../../go/kdvmm/disk")` from `vmm/arm64/go/`. Such a file belongs to whichever package loads it.
Arbace's printer and `bin/kdvmm --forms` go by the package's head and pass over an `in-ns`; a `(require 'go.vmm64)` at Arbace's prompt doesn't, and with one would put the declarations into `go.kdvmm`. No name is exported for it, and nothing moved.

The shared files take from their program: `fail`, `started`. That is `(fail format ...)`, which ends the program before there is a guest, and the time of the start. What they say on stderr themselves they say as `program` (`disk.ae`), which is "kdvmm" until a program sets its own name. And the program gives `show`, `typist` and `windows` (with a terminal, the window's size for a guest that asks) its serial line as a `serial` (`session.ae`): `said`, `typed`, `left`. A machine that waits is woken in `typed`
and `left`: here by the interrupt's line, for KVM waits in the kernel (`uart.ae`); a machine that waits in Go changes the state under its lock, then puts a token into a channel of one place, and kicks its processor. The
devices get their memory (`mapMemory`), place and interrupt line as arguments. `test/shared-test` holds all this with a small program, `test/shared/go/`, whose guests' memory begins at 0x40000000.

What is a PC's or Linux's alone stays out: `pcmemory.ae`; and what macOS lacks is built for Linux alone: `Fdatasync` (`datasync.ae`; elsewhere Go's own `Sync` is taken) and `cage.ae`, seccomp's (on a Mac `vmm/arm64` has a wall of macOS's, `wall.ae`).

## arm64's machine: how much memory, and its first chance

More than 3 GB of memory, and random numbers from the host at the guest's start, both since 31 December 2026.

**Memory** (`-mem`, 4 to 64512 MiB, 128 by default). It begins at 1 GiB, behind the devices, and nothing stands behind it. The most is 63 GiB: Hypervisor.framework gives a guest addresses of 36 bits unless more are asked for,
as far as we know, and some Macs have no more; no Mac has been asked yet, and one that refuses does it by the name `hv_vm_map`. Only what the guest touches is taken from the host, so at the start the host's caches are flushed
of what was written and no further. Linux itself takes a sixty-fourth of its memory for its list of pages: 1.4 GiB of this host at 63 GiB, 0.4 at 8.

**Chance** (`-seed host`, `fixed` or `none`; `vmm/arm64/go/vmm64/chance.ae`). An M2 shows its guest no random instruction, and there is no device for it here, so a Linux made its first keys of the timer's jitter, and said
`random: crng init done` 1.4 to 3.6 seconds after its start. Now the device tree has 32 bytes for it, `/chosen/rng-seed`, and that line is the kernel's third, at the time 0. Linux 7.3.11 counts them, eight bits a byte and
256 wanted (on arm64 it comes to them before it reads its command line, so `random.trust_bootloader=off` changes nothing), and overwrites them in the tree at once: `/sys/firmware/fdt` shows words of nothing there, and `/sys/firmware/devicetree` no such name.

The bytes are the host's (Go's `crypto/rand`), new at each start, wherever the machine sleeps by the clock, so on a Mac always but with `-seed fixed` or `none`. Where a run is the same each time (`-on soft` without `-real`, `-tty` or `-net`) they are a text that stands
in `chance.ae`: a line on stderr says that nothing made of it is fit for a secret, and `-seed host` gives such a run the host's. The program says the bytes nowhere, and forgets them when they are in the guest's memory. A registers' report
of a kernel that dies in its first moments could still have some of them, as it could have any key.

There is no `kaslr-seed`: our kernel is built without `CONFIG_RANDOMIZE_BASE` and doesn't look for one.

## Several processors on arm64

`bin/vmm64 -cpus N`, 1 to 4, with `-on hvf` alone; one is the default until several are measured on a Mac. The processor in software refuses a second: its exclusives go in two steps. Repeatable runs of several are Arbace's a64m's.

- **Two values.** `monitor` is the machine: board, memory, disks, serial line, its end. `cpu` is what each processor has for itself, and what its backend asks. One goroutine tied to one thread makes, runs, reads and closes it. All are made, one after the other, before the first
  runs, so each has the first one's counter; they wait at a gate that `run` opens. The network's wall is put on before that, over threads that exist and those to come (seccomp's TSYNC, macOS's sandbox for the whole program).
- **One lock**, over the board. Whoever has it may touch the board, with the asker's number, and pokes under it.
- **`look`**, behind every question to a device and every line or key from outside: each other processor that is on and has an interrupt waiting is poked, once: `told` is set, and that one's own look sets it anew. Nobody sleeps through it, for whoever goes to sleep has looked under the
  same lock, and the token in `wake` stays.
- **PSCI.** CPU_ON leaves entry and x0, and the target's own thread sets them. CPU_OFF ends the caller's Run before its next instruction, and its thread waits. Switched on again, the processor is destroyed and made anew: of vectors, tables, debug registers and a ringing timer nothing is left.
- **The end** is the first one's. From then on no question of any processor reaches a device (`enter`): that keeps the disk still, for the kick comes late. Each owner notes where its processor stands and closes it; then the disk's end, the report, the machine, the memory. One that isn't back
  after two seconds is named, and machine and memory stay until the program ends.
- **The imitation** (`hvf_test.ae`) has several too: one of them goes on at a time, in turns of 1 to 4096 instructions, drawn from a seed that `--test -v` prints (`VMM64_SEED=N` gives it again; the host's own threads are not repeated by it). The monitor's code runs side by side in truth, on four threads of Go's at least: the imitation sees to it, whatever GOMAXPROCS says (until 1 January 2027 a run under a limit of 1 had it one after the other). So **no test here finds
  a missing barrier**, and a64i passes over the guest's own.
- **The status** is 6 when the guest ended well and a processor didn't come back or couldn't be closed: a lost kick on a Mac looks like that, and is no success. The report says `not back` for that one, and how many kicks the framework refused.
- The guests: Arbace's `smp`, and `ring`, `aimed`, `masked`, `clocks`, `locks`, `last`, `again` in `vmm/arm64/guests`, each with a planted fault in `faults.tsv` that turns it red when it runs alone
  (`bin/vmm64 --faults '\(ring\)' -run 'HVFSeveral/^ring$'`); and `four` (four at work), `nobody` (-loose) and `left` (the whole program), which have no such fault of their own. A Mac is still to come.
- **Linux on two** (`TestHVFLinuxSeveral`, `guests/cpus.s` its only program): both are there, processor 1 goes off and comes again, and the machine ends, within five seconds of this host's (the kernel waits ten for one that doesn't stop) and without a word of warning from the kernel. Without `VMM64_LINUX` it isn't run, and `--test` says so. (Under a limit of addresses, `ulimit -v`, `TestTree` skips its guests of 8 and 63 GiB, and its line says that: it needs a run without one.) The counter goes ten times slower there than the guest is told. At full speed two interpreted processors on a busy host
  do little but take the 1000 ticks a second, and the kernel then speaks of a soft lockup; its pauses are this host's work, for they shrink with the clock.

- **Guests that end their kernel** (`init.s`, `cpus.s`) do so to whatever kernel they run on, and root is enough. So they begin with `lib/ours.s`: process 1, and handed the word behind `--` of our command line, or they end with 77 and have asked for nothing but their own number.
  `TestOurs` holds them to it on this host, with the power off, the mount and the directory replaced by an exit before they start.

What is known and stays:

- **A flush holds the lock.** Another processor's timer rings so much later, and its every exit waits. Without the lock, the board would be entered by a second processor in the middle of the first one's store (the bank, `asker`, the time of the question), the disk's ring served twice at once, for Linux notifies outside its own lock, a reset of the disk
  would take the ring from under the flush, and the layers' tables change while they are written out; and disk.ae is shared with kdvmm, whose disk is complete before the guest's next instruction. That is a second lock for each disk, to be built when it is worth it: the report has the longest flush (`the disk's longest flush`), for a Mac to say. A sleep
  isn't made longer by it any more: the counter is read behind the wait for the lock.
- **Another processor's line behind the restart's.** `wanted` takes the last line alone, so a restart that was asked for is a status 1 when another processor of the kernel's has a word behind it. It errs to the safe side; to look further back would let a program's words pass for the kernel's.
- **With `-tty` nothing ends a call of the framework's that never returns under the lock:** the limit is far, and Ctrl-] wants the lock, as does any key before it. Closing the terminal's window ends the program (SIGHUP, by reading; not tried). A limit of its own for Ctrl-] would also cut off a slow last flush.
- **Two that lie in Arbace's board** are cured there, on its branch board-cpus-0102, and come with the next pin: what an interrupt is looked up by was worked out anew for 256 interrupts at each change from one processor to another, under the lock; and a processor that went off inside a handler got no interrupt when it was on again. With that pin come the guest
  `reborn` and two faults of a64m's.

**A lost kick, and who sees it** (proposed on 1 January 2027, not built). The status 6 is not enough. It tells of a kick that was lost at the machine's end, when the processor then doesn't come back. One lost in the middle of a run leaves no trace today:

- The processor goes on in the guest and hears of its interrupt at its next exit, whatever that is for; `told` is set, so nobody kicks it again meanwhile. An idle one is not concerned, for it waits here and not in the framework. The person sees a pause, or a machine that stands, leaves by Ctrl-], and the kick of the end may well arrive: status 0.
- So the report wants a line, and with several processors always, good or bad, else its absence says nothing: how many kicks there were, the longest time from a kick to the processor's own look, and how many are still without one at the end. `poke` notes the time when it has none noted, `looks` takes it back; both have the lock already. It doesn't depend
  on what the guest masks, for a processor that is called back looks before it goes on.
- The line is a measurement and no verdict: a Mac that is busy, asleep or has its lid closed makes the time long too, and so does a flush. So no status for it, and the first Mac's numbers say from when on a script speaks to the person. Then one sentence: a processor was told late, N times, the longest T; please send the report. Below that the line stays in the log.
- The scripts show the person a few lines of the monitor's alone: `claude.sh` the first six, and behind them those that say that something went wrong, found by their words. They say in words what 3, 5, 6 and 124 mean, and put the longest flush into the report. The new line would have to be looked for by its words too.
- Kicking again after a while would heal a lost one, and hide it. If it is wanted, then only with that count, and after the Mac has been asked (`-ask two`: none lost is what all this rests on).

**The question `two`** (`-on hvf -ask two`, two.ae) asks a Mac what the above rests on. No Mac has answered it yet. What the answers would mean:

- *How many there may be:* 4 or more, or `mostCPUs` comes down. "No function of that name": it isn't known beforehand, and the making of each says it.
- *`mpidr_el1`* 0x80000000 and 0x80000001: each is who it was made as. Anything else: the interrupt controller and CPU_ON, which go by that number, would mean another processor.
- *A word from one's thread to the other:* none lost, and the last in well under a millisecond: interrupts between processors may go by `hv_vcpus_exit` as they do now. One lost when "about to run": a kick before the run isn't remembered, and `look` must ask again.
- *Pending and mask:* "it took none" and 0: both belong to one processor. Else the timer's mask and the pending interrupt have to be set for each before every run.
- *The counter:* 0 and 0: one counter for both by the first's offset. Any other number: Linux's clock would go back between processors, and there is no second one until that is solved.
- *`wfe`:* "syndrome 0x5a000063, at the instruction 3": it comes out by itself or never sleeps; a spin lock's waiter is no exit. Class 1 (0x04000000 to 0x07ffffff): each wait is an exit that the backend has to take for a short one. Called back, reason 0: it sleeps until an event, and the end still gets through.
- *The ring, the index last:* 0 places: what the monitor writes is seen in the order that Go's atomics promise, so the disk's and the network's rings hold for a processor that polls them. Any other number: a barrier is missing, and that is a silent fault. *The control* ought to give more than 0; if it gives 0, the
  line above it has proven nothing. (The imitation's control does give 0: there one goes on at a time.)
- *Made again:* 100 times: CPU_OFF and CPU_ON may go by making anew. An error there names the call; then a processor that is off has to be kept and its registers set back one by one.

## Go in forms

The meaning is Go's, and so are the names, the types, the goroutines and the library. The writing differs:

| Go | forms |
|---|---|
| `func (d *disk) size() uint64 { ... }` | `(go/method size "doc" ^uint64 [^{:tag (* disk)} d] ...)` |
| `func f(n int) ([]byte, error)` | `(go/func f "doc" [^int n] :results [(slice byte) error] ...)` |
| `b, err := g(x)` and what follows it | `(let [(values b err) (g x)] ...)` |
| `if err := g(); err != nil { ... }` | `(when [err (g)] (!= err nil) ...)` |
| `d.at = 3`, `n++`, `m[k] = v` | `(set! (.-at d) 3)`, `(inc! n)`, `(aset m k v)` |
| `d.size()`, `d.at`, `fmt.Sprintf(...)` | `(.size d)`, `(.-at d)`, `(fmt/Sprintf ...)` |
| `b[4:8]`, `uint32(n)`, `&d`, `*p` | `(subslice b 4 8)`, `(conv uint32 n)`, `(addr d)`, `@p` |
| `disk{size: 4}`, `[]byte{1, 2}`, `var n int` | `(lit disk :size 4)`, `(lit (slice byte) 1 2)`, `(let [^int n (zero int)] ...)` |
| `for i := 0; i < n; i++`, `for _, x := range l` | `(for [i 0] (< i n) (inc! i) ...)`, `(range [_ x l] ...)` |
| `switch x { case 1: ... }` | `(switch x (case [1] ...) (default ...))` |

The last form of a function is what it returns; `(return ...)` leaves it before. The whole language: Arbace's `doc/go/SPEC.md`.

- **A declaration opens a `let`** that reaches to the end of the block. A long function with many of them drifts to the right: cut it into functions.
- **A new file** is named twice in `vmm/go/kdvmm.ae`, in `:files` and in a `load` (`test/forms-test` holds that), and begins with `(in-ns 'go.kdvmm)`, unless arm64's program shares it.
- **A device's rule**: what comes from the guest is never believed; what it does wrong ends the run by name, with exit 4. An address of the guest's is no index: `ram` (`memory.ae`) gives the bytes that are there,
  or says that none are.
- **The tests** stand beside what they test, `*_test.ae`, and are in no list: `bin/kdvmm --test` takes all there are, `bin/kdvmm --test -run TestWindow` the one of that name.
  `test/net-mutants` puts 121 faults in and wants each told, eight minutes or more (half an hour on a busy host), and with `--arm64` 75 into the way out of arm64's monitor; after a change of `acpi.ae`: `test/acpi-test --record`.
