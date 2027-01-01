# The monitor, and how to change it

The monitor (`kdvmm`) is what the kernel sees as its machine: processor, memory, serial line, disks, network card, clock. It is a Go program written as Arbace's forms, in
`vmm/go/kdvmm/`, 29 files that each say at their head what they are, and their tests. Begin with `main.ae`'s head; `virtio.ae`, `disk.ae` and `store.ae` show how a device is made.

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

The monitor for arm64 is a program of its own. What isn't a PC's in this one, it takes from here: the files of `vmm/go/kdvmm/` without an `in-ns`, sixteen of the devices, the network and the session, a
flush for Linux, and twelve of their tests. Each program lists and loads them where they lie, `(load "../../go/kdvmm/disk")` from `vmm/arm64/go/`. Such a file belongs to whichever package loads it.
Arbace's printer and `bin/kdvmm --forms` go by the package's head and pass over an `in-ns`; a `(require 'go.vmm64)` at Arbace's prompt doesn't, and with one would put the declarations into `go.kdvmm`. No name is exported for it, and nothing moved.

The shared files take from their program: `fail`, `started`. That is `(fail format ...)`, which ends the program before there is a guest, and the time of the start. What they say on stderr themselves they say as `program` (`disk.ae`), which is "kdvmm" until a program sets its own name. And the program gives `show`, `typist` and `windows` (with a terminal, the window's size for a guest that asks) its serial line as a `serial` (`session.ae`): `said`, `typed`, `left`. A machine that waits is woken in `typed`
and `left`: here by the interrupt's line, for KVM waits in the kernel (`uart.ae`); a machine that waits in Go changes the state under its lock, then puts a token into a channel of one place, and kicks its processor. The
devices get their memory (`mapMemory`), place and interrupt line as arguments. `test/shared-test` holds all this with a small program, `test/shared/go/`, whose guests' memory begins at 0x40000000.

What is a PC's or Linux's alone stays out: `pcmemory.ae`, `cage.ae` (seccomp, by x86-64's call numbers), and `Fdatasync`, which macOS lacks (`datasync.ae`, built for Linux; elsewhere Go's own `Sync` is taken).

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
  `test/net-mutants` puts 109 faults in and wants each told, some eight minutes; after a change of `acpi.ae`: `test/acpi-test --record`.
