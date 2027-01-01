# A disk that lasts, and more memory

The machines of `bin/boot-user` but for `claude`, `lasting` and `plug` start from a file that is read whole and never written; your own disk (`tty`) is written out as a whole. That is right for 16 MiB and for boots that repeat. A machine that installs
programs and keeps a repository needs a disk that is read and written in place, can be set back, and has a journal, for nobody is there to run a check. This page is that disk; Claude's machine has one ([CLAUDE.md](CLAUDE.md)), Arbace's own not yet.

    kdvmm -disk-file FILE ...        the file is the disk, read and written in place        (vmm/go/kdvmm/store.ae)
    kdvmm -disk-layers TOP ...       the same in layers, for snapshots                      (vmm/go/kdvmm/layers.ae)
    kdvmm layers snap TOP NAME       what TOP is now stays as NAME beside it: an instant, whatever its size
    kdvmm layers back TOP NAME       TOP is again what NAME is; what came after is lost
    kdvmm layers list | join | raw | from | new ...

- **A flush is a flush**: when the guest's `sync` comes back, the bytes are on this host's disk (`fdatasync`). In layers first the data, then the map that says where data is, each waited for. After a flush that failed nothing more is written.
- **One machine at a time** has a disk, and no snapshot is taken while it runs. A snapshot is sealed: nothing writes it again, and any number of tops may stand on it.
- **Which kind a file is, only the option says**, never the file: its contents are the guest's, who could else name another of this host's files as the layer below. A layer's parent is a name in the same directory, held to its digest. Devices and links are refused.
- **What isn't provided for**: this host's stop in the middle of writing a layer's first page (4 KiB, at `snap` and `join` alone).
- **ext4**: `init/disk.ae` makes an ext2, and the host's `tune2fs` lays a journal on it (for arm64's machine, `bin/boot-user64`, our own `init/journal.ae` does, as large as `tune2fs`'s smallest, 1,024 blocks; our own check of such a disk is to come); the modules are built by `bin/gcc-kernel alp disk-modules`. The first program takes ext4 when the kernel has it.

**Memory**: more than 3,328 MiB is given in two pieces, the second from 4 GiB on, for the devices' registers stand between them (`vmm/go/kdvmm/pcmemory.ae`).

## What tries it

- `bin/boot-user lasting`: a machine with 6 GiB fills and reads 3.25 GiB, writes 40 MiB and halts; a snapshot; a second machine goes on; back to the snapshot, and a third finds what the first left; a fourth runs in place on one file. `e2fsck` after each. `results/user/lasting*.txt`.
- `bin/boot-user plug N`: N times the monitor is killed while the guest writes. Each file that a `sync` came back behind is whole in the next machine, which replays its journal; `e2fsck` replays a copy and finds nothing.
- Go's tests: layers against an array in memory; and this host's stop at any of its own writes, 2,400 times, any part of what wasn't waited for lost: a sector then holds what it held at the last flush, or something written since. `test/net-mutants` has the faults, the two of the order among them.
