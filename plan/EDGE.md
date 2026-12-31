# Alpine edge, and the pins

The machine follows **Alpine edge's kernel, `linux-virt`**. Edge moves; the pins name one state of it: Linux 7.3.11 (`pin/linux.edn`), with the patches and the configuration of the recipe's commit `b7f209a994e2` (`pin/alpine.edn`).
`bin/fetch` takes nothing whose digest is another, and checks the whole source tree at the end.

**No command moves the pins today.** They are edited by hand: the version, the digests, the recipe's commit, its patches. Then everything that rests on them is made again, in this order:

1. `bin/fetch`; 2. `bin/gcc-kernel` for the smallest kernel and the machine's, with new references; 3. `bin/own-kernel all`; 4. every session, `bin/boot-user STEP-record`, each read before it is committed.

What it costs is known of one move, 7.3.8 to 7.3.11 on 2026-12-25: 3.5 hours from the pin to a judged reference by gcc, of the smallest kernel alone. The machine's own kernel took 37 job-hours.

**To come:** a command that writes both pins from a version and a commit, and says which options and which units' texts have changed.

Edge also drops old packages, so a pinned gcc or binutils may be gone one day. That hits the kernel by gcc, which ours is compared with, and not our own tools.
The kernel's signature isn't checked: the pin is the archive's SHA-256, equal to kernel.org's list of 2026-12-25.
