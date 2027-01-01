# Try it: a machine whose only program is Arbace

A Linux kernel starts, and then there is a Lisp prompt and nothing else: no shell, no other program. Type the commands from this repository's directory, in a terminal.

| type | and you have |
|---|---|
| `bin/boot-user tty` | 1: the prompt; its disk is kept |
| `bin/boot-user tty-kernel`, `tty-module` | 2, 3: the prompt reads its kernel's functions; it puts yours into the running kernel |
| `bin/boot-user tty-klink`, `tty-kexec`, `tty-next` | 4, 5, 6: a kernel is linked in the machine; the machine goes on in another; both together |
| `bin/boot-user tty-cc` | 7: a C program is compiled in the machine |

The first line says which kernel it is: the machine's own, by Arbace's tools alone, where `bin/own-kernel` has built it, else gcc's build of the same. `KERNEL=b4 bin/boot-user tty` takes gcc's in any case.

What the editor saves on a kept disk is there again at the next start, whatever ends the machine; other files after `(keep)` or `(halt)`. Under 2 to 7 all is gone at the end. Nothing reaches your own files.
**To leave:** `(halt)`. If nothing answers any more, Ctrl-] pulls the plug: then your disk is as last kept. Ctrl-C stops what runs. An open editor is left by Ctrl-Q.

**1. The prompt: `bin/boot-user tty`.** There in 10 to 30 seconds; the machine has 1.5 GiB of memory, the monitor takes 1.1 GiB more (`MONITOR=go` before the command: less memory, some seconds sooner). Tab completes names, the arrows bring back earlier lines.

    (help)                                  ; every word there is; (help "ls") tells all of one
    (commands)                              ; Alpine's commands as functions: their names by kind; (commands/wc "-l" "/words.ae") gives its text, the first of a kind after some seconds
    (ls "/")                                ; the files, as a table; (map :name (ls "/")): the same list is data
    (defn twice [n] (* 2 n)) (twice 21)     ; a function of yours: 42
    (edit "/my.ae")                         ; the editor: brackets come in pairs, Ctrl-T evaluates the whole form at the cursor, Ctrl-S saves, Ctrl-O shows all keys
    (halt)                                  ; start it again, and (show "/my.ae") has your text

Two prompts share the line: **Ctrl-X** goes to the other and back. What you define at one is there at the other, and a long form at one runs on while you type at the other. Programs run beside them, too:

    (serve "clock" "/arbace" "-e" "(while true (println (java.util.Date.)) (flush) (Thread/sleep 1000))") ; started now, again when it ends, and at each start of the machine
    (services) (log "clock" 3)              ; what runs, and its last lines; (stop "clock"), (start "clock"); (serve "clock") takes it out

With `KERNEL=b4c bin/boot-user tty`, the kernel with sockets, the machine has a network too, all of it inside:

    (serve "web" "/arbace" "/web.ae")       ; a small server for this machine's own files
    (fetch "/")                             ; some seconds later: the names on the disk; (ports): who listens; (net)

A line at the start says where your disk lies. A fresh one, yours untouched: `KEPT=0 bin/boot-user tty`. To forget yours: `bin/boot-user kept-reset`.

**2. It knows its own kernel: `bin/boot-user tty-kernel`.** The running kernel's sources are on the disk; takes 2 GiB.

    (load-file "/src/kernel.ae") (refer 'kernel) (where "hex_to_bin") ; the file a function comes from, and its address in the running kernel
    (look "own" "ones")                     ; one small C function as Arbace's forms, as C again, and as Rust; the first time takes minutes; (look "hex_to_bin"): of a function of the running kernel

**3. Your C in the running kernel: `bin/boot-user tty-module`.** Alpine's kernel this time; takes 3 GiB.

    (load-file "/src/module.ae") (refer 'module) (define "sq" "int sq(int n) { return n * n; }")      ; compiled here, loaded into the kernel; the first waits for the headers: five minutes
    (ask "sq" 7)                                         ; 49, computed by the kernel; define it again, otherwise: ten seconds

**4. A kernel linked in the machine: `bin/boot-user tty-klink`.** Takes 3.2 GiB and patience. The compiled C units are gcc's, the rest is made here.

    (load-file "/src/klink.ae") (refer 'klink) (kernel)  ; four to six minutes: the bootable kernel, from 1,113 files

**5. Another kernel from the prompt: `bin/boot-user tty-kexec`.** `kexec` is a word of the machine's alone: it replaces the kernel of the machine you type in, never this computer's, and refuses anywhere else. Takes 1.5 GiB.

    (spit "/note" "from before") (load-file "/src/kexec.ae") (kexec/kexec "/boot/b4") ; the disk is written; in five seconds: (init/kernel) says another, (slurp "/note") is there

**6. The machine makes its own next kernel: `bin/boot-user tty-next`.** It needs 5 GiB of this computer's memory and 20 to 40 minutes, nearly all of it waiting. 807 of the kernel's compiled C units are gcc's, one is ours. Broken off? Start it anew.

    (load-file "/src/klink.ae") (refer 'klink) (kernel)  ; the machine's kernel linked here: eight to fifteen minutes. Then one word of it changed and linked again, 8 to 15:
    (unit "fs/proc/version" (argument "version_proc_show" "seq_printf" 2) "\"Arbace\"") (kernel)
    (load-file "/src/kexec.ae") (kexec/kexec (str "/out/" goal)) ; the machine goes on in it, half a minute: (init/kernel) says "Arbace version"

**7. A C program at the prompt: `bin/boot-user tty-cc`.** Takes 3.3 GiB and the C library's sources (`MUSL=DIR`, [SELF.md](SELF.md)). The first program waits some seven minutes: the compiler is loaded, and the units of the library are made, a line for each.

    (spit "hello.c" "#include <stdio.h>\nint main(void) { printf(\"%d\\n\", 6 * 7); return 0; }\n")
    (cc "hello.c") (run "./hello")                       ; change it and make it again: some seconds

**If it doesn't start:** `no .../bzImage` means a kernel isn't built yet: `bin/gcc-kernel b4 config build`, for 3, 5 and 6 `bin/gcc-kernel alp config build`, for 4 `bin/gcc-kernel k0 config build` too; the disks of 4 and 6 are made once ([USER.md](USER.md)). The machine needs `/dev/kvm`.
