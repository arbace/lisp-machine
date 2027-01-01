## Try it without building anything

    curl -fsSLO https://github.com/arbace/lisp-machine/releases/latest/download/lisp-machine.sh && sh lisp-machine.sh

(or `wget` the same address, then `sh lisp-machine.sh`.) It fetches {MB} MB and ends at a Lisp prompt; `(halt)` leaves it, and what you made is there the next time. Its kernel is Linux, {kernel-by}.

It needs x86-64 and a `/dev/kvm` that you may open, {memory} GB of free memory and {room} GB of disk; no root, and nothing installed but curl or wget. It says in a sentence what is missing. It was tried on Alpine Linux alone.

Everything lies in `~/.local/share/lisp-machine`; `sh lisp-machine.sh remove` deletes it. No service, nothing listens, and no network card, unless you start it with the word `claude`: then it says what that opens, and asks.

The machine has one processor, however many your computer has. Its kernel has no protections against processor faults of the Spectre kind: a program running in the machine might read the memory of the machine's own kernel, and with it what other programs there hold, a sign-in among them. Your computer is guarded by its own kernel, as against any program you run.

The sources of what is under the GPL lie beside the file, `lisp-machine-sources.tar`.
