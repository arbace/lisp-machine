# More than one thing at a time: a second prompt, services, orphans, a network inside

Design of 2026-12-28 for the machine whose first program is Arbace (`plan/USER.md`); a choice made while working and not yet decided is marked (o). No users, no logins. Nothing leaves the guest and nothing listens on the host.
Judged in the machine on 2026-12-29: `bin/boot-user serve`, three boots each on the kernel with sockets (`b4c`) and on Alpine's configuration, both by gcc; the sessions are the same line for line.

## A second prompt

- **One terminal, two prompts.** Ctrl-X exchanges them (o), as Alt-F2 does on a screen: the keys and the picture are the other's. The second starts at the first Ctrl-X. What a prompt writes while the other is in front is kept, the last
  64 K characters, and shown when it comes back; an editor is drawn again.
- **Both are in one world** (o): threads of process 1. What is defined at one is there at the other; each has its line, its history and its namespace, and Ctrl-C is for the one in front. So one compiles while the other looks on.
- Not a second serial line: that would need a second terminal of the host and a change of the monitor in both its languages. It can come later; the code knows terminals by number.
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

- At the start `lo` is set up, when the kernel has a network (the kernel with sockets, Alpine's configuration; the machine's kernel has none). The kernel gives it 127.0.0.1 by itself. There is no other device: the monitor has no network card.
- `init/web.ae` is a server, a program of its own: files of this disk by HTTP, to be read only, on 127.0.0.1:8000. `init/net.ae` has the client and two lists: `(fetch "/init.ae")`, `(net)`, `(ports)`.
- The one call that changes the network (a flag of `lo`) stands in `init/user.ae` behind its question for a kernel started for `/init.ae`; `test/guest-only-test` reads that.

## What judges it

`init/serve.session` on the kernel with sockets, and on Alpine's configuration. In it, typed: `(ports)` is empty; `(serve "web" ...)`; `(= (fetch "/init.ae") (slurp "/init.ae"))` is true; a file that isn't there is 404 by name; its process killed by
`(stop PID)`, it runs again and has been started twice; `(stop "web")`, and `(fetch ...)` is refused by the kernel; `(start "web")`, and it answers. A row whose program always fails is given up. Ctrl-X, a definition used at the second prompt, a
long form running at the first meanwhile and its value there on return. An orphan's status in `@reaped`, no zombie left, and how often the init looked over ten idle seconds: never. `(halt)` with a service running, the disk clean.
**Controls**: `noreap` leaves the orphan; with `lo` left down (`nonet`) `(fetch ...)` fails, `Network unreachable`; a table with a fault in it is named (on the host, `bin/user-serve`).

A second start of the same disk (its table on it) has `web` running before anything is typed.
