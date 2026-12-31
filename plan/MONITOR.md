# The monitor, and how to change it

The monitor (`kdvmm`) is what the kernel sees as its machine: processor, memory, serial line, disks, network card, clock. It is a Go program written as Arbace's forms, in
`vmm/go/kdvmm/`, 25 files that each say at their head what they are, and their tests. Begin with `main.ae`'s head; `virtio.ae`, `disk.ae` and `store.ae` show how a device is made.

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

So two are worth it for work that runs side by side, and not for one program. Another cost is larger, with either: memory that the guest touches for the first time comes at some 60 MB/s on this host, which is most of a program's first
start. Asking Linux for big pages (`MADV_HUGEPAGE`) made it slower in the one trial there was.

## The cycle

    edit vmm/go/kdvmm/disk.ae
    bin/kdvmm --test                    the tests                                          6 s
    bin/kdvmm --build                   Go's executable of it                              2 s
    MONITOR=forms bin/boot-user run     a machine on it, run by Arbace: nothing is built   3 to 9 s more at the start

`bin/boot-user` and `bin/kdvmm` see a change by themselves. A mistake is told by the forms' file and line, whoever finds it:

    vmm/go/kdvmm/virtio.ae:69:12: m.isrr undefined (type *mmio has no field or method isrr)
    vmm/go/kdvmm/virtio.ae: java.lang.RuntimeException: EOF while reading, starting at line 47      a bracket is missing in the form that begins there

`bin/kdvmm --go DIR` writes the whole as Go, laid out as gofmt does, for who reads that more easily. Nobody edits that text: it is printed anew each time.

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
- **A new file** is named twice in `vmm/go/kdvmm.ae`, in `:files` and in a `load` (`test/forms-test` holds that).
- **A device's rule**: what comes from the guest is never believed; what it does wrong ends the run by name, with exit 4. An address of the guest's is no index: `ram` (`memory.ae`) gives the bytes that are there,
  or says that none are.
- **The tests** stand beside what they test, `*_test.ae`, and are in no list: `bin/kdvmm --test` takes all there are, `bin/kdvmm --test -run TestWindow` the one of that name.
  `test/net-mutants` puts 95 faults in and wants each told, some eight minutes; after a change of `acpi.ae`: `test/acpi-test --record`.
