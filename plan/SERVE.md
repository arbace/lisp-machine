# More than one thing at a time: a second prompt, services, orphans, a network inside

Design of 2026-12-28 for the machine whose first program is Arbace (`plan/USER.md`); a choice made while working and not yet decided is marked (o). No users, no logins. Nothing listens on the host, and nothing leaves the guest but in the step at the end of the page that is about it, and in the machine of `plan/CLAUDE.md`, by the same list.
Judged in the machine on 2026-12-29: `bin/boot-user serve`, three boots each on the kernel with sockets (`b4c`) and on Alpine's configuration, both by gcc; the sessions are the same line for line.

## A second prompt

- **One terminal, two prompts.** Ctrl-X exchanges them (o), as Alt-F2 does on a screen: the keys and the picture are the other's. The second starts at the first Ctrl-X. What a prompt writes while the other is in front is kept, the last
  64 K characters, and shown when it comes back; an editor is drawn again.
- **Both are in one world** (o): threads of process 1. What is defined at one is there at the other; each has its line, its history and its namespace, and Ctrl-C is for the one in front. So one compiles while the other looks on.
- Not a second serial line: that would need a second terminal of the host and a change of the monitor. It can come later; the code knows terminals by number.
- **Limit**: a program that `(run ...)` starts writes to the line itself, whoever is in front.
- **Files**: `init/prompt.ae`, the terminal's part of `init/user.ae` moved out; it makes no call that changes a system, so a host can try it at a pseudo-terminal.

    (def x 1)  Ctrl-X  2 user=> (inc x)  →  2      Ctrl-X  user=>

## Services

What OpenRC does for Alpine's few, from a table in forms, `/services.ae` on the disk: `[{:name "web" :run ["/arbace" "/web.ae"] :again true}]`, started from the top at the start of the machine. No order beyond that, no runlevels (o).

| word | what it does |
|---|---|
| `(serve "web" "/arbace" "/web.ae")` | puts a row into the table, on the disk, and starts it; `(serve "web")` stops it and takes the row out |
| `(services)` | each: its state (runs, waits, stopped, ended, gave-up), process, how often started, its last status |
| `(stop "web")`, `(start "web")` | asks it to end, and ends it after two seconds; starts it again |
| `(log "web")` | the last lines it wrote; kept in memory, 500 of each |

**Watched**: one that ends by itself is started again after a second; after five ends in a minute it is given up, and the table says so. At `(halt)` none is started again. `init/serve.ae`; a host can try it with programs of the test's own.

## Orphans by SIGCHLD

The kernel says when a child of process 1 ended. Then, and only then, the init looks through `/proc`, and again a quarter of a second later while a zombie stands there; one seen twice is an orphan and is waited for, as now, so a child that somebody here waits for
is never taken from them. A signal that falls together with another is no loss: each look sees all. An idle machine looks no more. `noreap` stays the control.

## A network inside the guest

- At the start `lo` is set up, when the kernel has a network (the kernel with sockets, Alpine's configuration; the machine's kernel has none). The kernel gives it 127.0.0.1 by itself. There is no other device but in a machine that is started with a network card (below).
- `init/web.ae` is a server, a program of its own: files of this disk by HTTP, to be read only, on 127.0.0.1:8000. `init/net.ae` has the client and two lists: `(fetch "/init.ae")`, `(net)`, `(ports)`.
- The one call that changes the network (a flag of `lo`) stands in `init/user.ae` behind its question for a kernel started for `/init.ae`; `test/guest-only-test` reads that.

## A network card, and an outside that is invented

A step towards one machine that may open connections (Claude Code needs them). **In it nothing leaves the guest either**: the outside is a few hundred lines in the monitor, and the real one, `vmm/go/kdvmm/outside.ae` (all of the monitor's files named here stand there), is closed
in the monitor that every other step has (below). `bin/boot-user outside` is the step that tries the card.

    guest: program, its TCP, eth0 (virtio_net)  <->  nic.ae  <->  wire.ae: ARP, names, echo; tcp.ae: the other end of each connection  <->  inside.ae or outside.ae

- **No part of the host's network is used**: no interface, no root, no other program. The monitor is the gateway (10.0.2.2) and the name server (10.0.2.3); the guest is 10.0.2.15, set by `init/user.ae` when the word `outside` stands behind `--`.
- **A connection** begins with the guest's SYN. `policy.ae` is asked: is the port the list's, did a listed name lead to this address in this run, is the address public? Refused, the program is told at once that the host is unreachable. Else the outside is connected to, and only then the SYN answered, so
  a refusal by the other side stays one. The policy is asked again just before the connection is made.
- **A name that isn't on the list** has no address, and nobody is asked. No datagrams but to the name server, no IPv6.
- **Nothing can come in.** There is no code that begins anything towards the guest, and each frame to it passes one door (`emit` in `wire.ae`) that ends the run when the guest is no cause of it. Before the guest's first instruction the monitor gives up `listen`, `accept`, `bind`,
  `io_uring`, starting programs and, with the invented outside, sockets altogether (`cage.ae`, seccomp; it needs no root). The monitor for arm64 has the same cage on Linux, and on macOS a wall (`plan/CLAUDE.md`).
- **A connection that the guest has ended and the outside never does** goes after four minutes in which nothing moved.
- **Words**: `(lookup "web.test")`, `(fetch "http://web.test/")`, `(digest "http://web.test/64m")`; https too, by Arbace's own `arbace.tls`, which has Mozilla's roots in it. `(trust PEM)` puts others in their place: the invented outside
  makes a root and a certificate for itself at each start (`secret.ae`), so no key is kept anywhere.
- **DHCP** (`dhcp.ae`) for Alpine's `udhcpc`: always the one address. Our own first program sets it without asking. `bin/boot-user dhcp` tries it with the host's busybox on the disk.

What tries it: Go's tests of each file, without a guest and without a socket; `test/net-mutants`, faults put into them one at a time, each told; `test/net-outgoing-test`, the monitor's forms read for anything that listens, 134 faults planted; the session
`init/outside.session`; and beside that session `bin/net-watch`, which looks from the host at the monitor's sockets: there must be none. On 2026-12-30 the whole step also ran once under `strace -f -e trace=%network,io_uring_setup`: not one such call, by the monitor or by any
program beside it. The 64 MiB came whole, in 0.5 to 1.3 s by Go's executable of the monitor and in 31 s by the forms: the session is the same by both, but such a step stays with Go's (the first thing to try: leave the sums
to the monitor's trust, VIRTIO_NET_F_GUEST_CSUM, and larger frames).

**What it isn't**: a wall against a hostile program. What a real outside's list can and can't do is said below.

## The real outside, for one step and five names

`bin/boot-user internet` was the first step that connects to the internet; `bin/boot-claude` (`plan/CLAUDE.md`) is the only other script that may, by the same monitor and the same five names. **It ran once, on 2026-12-31**, and passed. It is a first trial: one small public file, the manifest of a release of Claude Code, some kilobytes, fetched by TLS with Mozilla's roots. No sign-in,
nothing installed; what is sent is the request alone, `GET`, `Host` and `User-Agent: fetch/1.0`.

- **Where to**: `vmm/outside.names`, five names, each by port 443: `downloads.claude.ai`, `api.anthropic.com`, `claude.ai`, `claude.com`, `platform.claude.com`. All else is refused, as above: another name, another port, a private address behind an allowed name.
- **By name, not by address alone**: `hello.ae` holds back what the guest sends until its first message is whole. It must be TLS's ClientHello, and the server it names one of the five, and one that led to this very address. Plain text, another name, no name, two
  names, half a message or none within ten seconds: both sides get a reset, nothing has gone out but the connection itself, and the log says why. Where the greeting has an encrypted part beside a listed name, the log notes it: nobody here can read what name it holds, and many programs send an empty one. The invented outside has the same rule for its port 443.
- **At most 64 connections and questions for names at once, then 20 a second**; the rest is left unanswered, and the guest asks again. After 100,000 connections there are no more, so the log stays small. Each has a line before it is made, `begins`, and one at its end, with how it ended and how much went each way; one that is still open when the machine ends, or a monitor that is ended by force, leaves at the least the first. A log that can't be written closes the way out and ends the run. Of each kind of refusal there are at most 1,024 lines, and then one that says so. An address counts for an hour after
  its name was asked for.
- **One monitor can**: `-net outside` is refused by every executable but the one that `bin/kdvmm --outside` links; the linker puts the SHA-256 of that list into it, and it takes no other list. No source has it, and Arbace's interpreter of the forms can't have it.
  `test/net-outgoing-test` holds that one step of `bin/boot-user` and two of `bin/boot-claude` ask for it, and of the scripts for a Mac the fourth package's second command alone, and that the list is these five.
- **Names** are asked of the servers in the host's `resolv.conf`, in the clear as names are, and only the five; the guest's other questions are answered by the monitor, "no such name".
- **Watched from the host**: strace has every call of the monitor that touches a network, and `bin/lib/net-calls.ae` holds each to the list: the name in each question, the place of each connection, nothing bound, nothing that listens. `bin/net-watch` looks at its sockets meanwhile, ten
  times a second. The step starts nothing before both have told their planted faults. One thing they see that is no connection: where a name has several addresses Go's resolver joins a datagram socket to each, port 53, to learn the way there, and closes it; that nothing is sent on it is held too.
- **The transcript** (`init/internet.session`) shows no address: a name has one or it hasn't, a place is refused, the manifest is of the version asked for. The addresses are in the log of that run, which is not recorded.

**The run of 2026-12-31** (`results/user/internet.txt`): one name asked for, `downloads.claude.ai`; one connection, to it, 1,743 bytes out and 8,451 in; the manifest came, of the version asked for. Everything else that the session tries was refused, seven times by the monitor's count: another name,
port 80, an address that no name led to, the gateway, a cloud's metadata. strace's record of the calls shows that one question and that one connection, and nothing that listens. `bin/net-watch` saw no socket at all: the connection was over in about a tenth of a second,
which is the time between two of its looks. So that run rests on strace, and what net-watch says of a machine that does have a connection rests on its controls.
The raw trace and log of that run were lost on the same day, overwritten by a trial of the command; what the judges said of them stands, above, and the session's record. The run of Claude Code's installer, later that day, has its own trace and log, which are kept, though not in this repository.

### What the list can't do

- **It can't see inside the encryption.** The first message says which server the guest wants, and that is all that is checked. A large provider answers for many sites at one address; a request inside the connection for another of them (HTTP's `Host`) looks the same from here,
  and whether it is answered is the provider's doing. So "five hosts" means: their addresses, and connections that begin by asking for one of them.
- **An encrypted name (ECH)**: the message then has an outer name, which is checked, and may have an inner one, which can't be. An outer name that isn't one of the five is refused, the usual ones of providers among them. A listed outer name proves only itself. Arbace's own client sends none.
- **It doesn't judge what is sent** to the five: an allowed connection carries bytes both ways. Nor does it look at anything after the first message.
- **It isn't a jail for the monitor.** `cage.ae` forbids what is known to be harmful, listening, other programs, mounts, modules, others' memory, and allows the rest; and the monitor runs as whoever started it. To come: a list of the calls that are allowed in place of
  those that aren't, and a user of its own without rights.

## What judges it

`init/serve.session` on the kernel with sockets, and on Alpine's configuration. In it, typed: `(ports)` is empty; `(serve "web" ...)`; `(= (fetch "/init.ae") (slurp "/init.ae"))` is true; a file that isn't there is 404 by name; its process killed by
`(stop PID)`, it runs again and has been started twice; `(stop "web")`, and `(fetch ...)` is refused by the kernel; `(start "web")`, and it answers. A row whose program always fails is given up. Ctrl-X, a definition used at the second prompt, a
long form running at the first meanwhile and its value there on return. An orphan's status in `@reaped`, no zombie left, and how often the init looked over ten idle seconds: never. `(halt)` with a service running, the disk clean.
**Controls**: `noreap` leaves the orphan; with `lo` left down (`nonet`) `(fetch ...)` fails, `Network unreachable`; a table with a fault in it is named (on the host, `bin/user-serve`).

A second start of the same disk (its table on it) has `web` running before anything is typed.
