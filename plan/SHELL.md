# The shell, written anew in Arbace's forms

`sh` is the largest of Alpine's commands that is still missing among our own ([COMMANDS.md](COMMANDS.md)): OpenRC's scripts, `/etc/profile`, the scripts of packages and every `sh -c` hang on it. Here is how ours is made. The measure is the busybox installed on the host, asked from outside: what it writes, its status, the files it leaves. Its source was not opened, nor another shell's.

What of it is built stands at the end of the page.

## A script is read into forms, and printed back

The text of a script is read into forms, the forms are walked, and they can be printed as shell text again. `sh --forms FILE` writes them, `sh --text FILE` prints the script anew, `sh --script FILE` prints one out of its forms.

    if [ -f "$x" ]; then echo "at $(pwd)"; fi    # for now

    (if (cmd "[" "-f" (q (var "x")) "]") (cmd "echo" (q "at " (out (cmd "pwd"))))) (aside "# for now")

- **One kind of node** for all: a kind, a text, the parts, a line. So the forms have one printer and one reader, the same few lines for every kind, and Arbace's own reader reads them as lists.
- **Commands**: `cmd` (assignments `set`, words, redirections `to`, in their order), `pipe`, `not`, `and`, `or`, `bg`, `list`, `sub`, `group`, `if` with `elif` and `else`, `while`, `until`, `for`, `case` with `on`, `fn`; a compound command with redirections is `with`.
- **Words**: a text is a text without quotes; `w` is a word of several pieces; `raw` `'...'`, `q` `"..."`, `esc` `\c`, `ansi` `$'...'`, `var` `$x`, `param` `${x:-...}`, `out` `$(...)`, `math` `$((...))`, `from` and `into` `<(...)` and `>(...)`. What was quoted stays known, for that decides the splitting and the matching later.
- **Comments and empty lines** are forms too, `note` and `aside`. A here-document is part of its redirection, `here` or, with a quoted end, `here-raw`. Backquotes become `$(...)`, several empty lines one, a line's continuation disappears: the text printed is another layout of the same script. Printing and reading again gives the same forms; that is the rule and the test.
- A script runs while it is read, a complete command at a time, as everywhere: what stands before a mistake has been done when the mistake is told.

## The walk

A function goes over the forms. Words are expanded into fields, where each byte knows whether it was quoted. `break`, `continue` and `return` are a mark the walk looks at; `exit` and a fatal mistake unwind to the nearest subshell.

A here-document is a file without a name, in memory. The shell's descriptors are a table of its own: number 1 of the script is whatever the table says, and the process's own 1 stays. A redirection is a change in the table, undone by forgetting it; no descriptor is copied back and forth. A program that is started gets the table as its real descriptors; `exec PROGRAM` makes them real.

## A subshell without fork

Alpine's shell copies itself for `( )`, `$( )`, `&` and each part of a pipeline, by `fork`. Go's runtime can't go on in such a copy: its threads aren't in it. So:

| | how |
|---|---|
| `( )` | **in the same process**: a copy of the state (variables, functions, options, the table of descriptors, each copied when it is first changed), and afterwards the old one again. The directory and the umask are the process's; the first `cd` in a subshell keeps a handle of the old one, and the end goes back there |
| `$( )` | the same, and its output is collected in memory. Only when a program is started there is a pipe made; the shell empties it while it waits |
| a pipeline | a part that is a program is started. One part that is the shell's own work, the last such, is done **in the same process**, as `( )`. An `echo` or `printf` before it has written all it has to say into the pipe before the next part begins. Any other part is a new process |
| `&`, a further part of a pipeline, `<( )` | a program is started; anything else is **a new process of ourselves**, which is handed the state: variables, functions, options, descriptors, `$$`, and what it is to do. It is handed over as forms, by the same printer and reader |

What can be seen from outside:

| | Alpine's | ours |
|---|---|---|
| `$$` in a subshell | the shell's | the same |
| the number of the process that does the work, `$PPID` of a program started in `( )` or `$( )` | a process of its own | the shell's own, for what is done in the same process |
| `cd`, `umask`, variables, `set`, `exit`, `trap ... EXIT` in `( )` | end with it | the same |
| `ulimit` in `( )` | ends with it | the soft limit is put back; a hard one that an ordinary user has lowered can't be, so there the soft one alone is lowered |
| `exec PROGRAM` in `( )` | the program takes the subshell's place | the program is started and waited for, and the subshell ends with its status |
| `kill $$` in `( )` without a trap | ends the shell, the subshell goes on | ends both, for they are one |
| a trap while `( )` runs | runs when the subshell has ended | the same |
| a signal to one part, `kill $!` | reaches it | the same: what runs in the background is always a process |
| a pipe whose reader has gone | the part ends by SIGPIPE, silently | the same: the write fails, and that ends the subshell alone, with 141 |
| a program of ours, the shell too, that is started with its 0, 1 or 2 closed | says that it can't read or write | has `/dev/null` there: Go's runtime opens it, and what is written is lost without a word |
| `/proc`, a list of processes | a shell for each | fewer of them |

`ps` and `/proc` apart, a script doesn't ask for these numbers; the one that does, `sh -c 'echo $PPID'` as a way to one's own number, gets the shell's.

## Waiting, signals

There is one thread and no helper, until a script sets a trap. Where the shell waits while programs write to it, it asks the kernel (`ppoll`) for the first of: output to collect, the end of a program, a signal. So nothing depends on Go's runtime handing the processor from one thread to another, and the shell works with either runtime.

A trap's signal is caught by Go's package `os/signal`. That tells of it from another thread, a little later; where the order matters (after `kill`, after a program has ended, in `wait`), the shell sends itself one more signal, a number no script uses, and waits for that: what came before it has then been told. What a script sends to its own shell, `kill $$`, goes to the thread that does the script, so that it has had its effect before the next command, as with Alpine's: sent to the process, it waited now and then for another thread, and on a busy host some 6 of 100 `trap - TERM; kill $$` were survived.

While the shell waits for a program in the foreground, Ctrl-C has to wait too, as with Alpine's: the program may have a use for it and go on. Only when the program has ended does the shell end by it, or run its trap. SIGQUIT the shell itself ignores, and what it starts doesn't. A subshell in the same process ends by Ctrl-C where a process of its own would, and the shell around it hears of it as well.

## The one function that starts a program

`cmd/go/lispm/shell/start.ae` has it, and nothing else starts one: a file, words, environment, the table of descriptors, which signals it is to ignore. It is Go's `syscall.ForkExec`, which starts by `vfork`: the memory isn't copied.

**Go's own runtime or the changed one** ([COMMANDS.md](COMMANDS.md)) is a switch of the build: `bin/commands --build`, and `bin/commands --usual --build` with Go's own. Nothing in the shell's forms depends on the choice, but for the signals that Go's own takes over at the start: there the shell gives them back.

Measured on a busy host of 64 threads, 1,000 in turn, two runs:

| | busybox | ours, the changed runtime | ours, Go's own |
|---|---|---|---|
| the start of the program itself, `true`, from a shell | `sh -c :` 0.80 and 0.59 ms | 1.77 and 1.47 ms | 3.71 and 3.27 ms |
| 1,000 programs started and waited for, one by one (`find -exec /bin/true`) | 2.58 and 2.45 s | 2.59 and 2.56 s | 3.01 and 2.58 s |
| what a subshell costs, `(:)` or `x=$(echo a)` | 0.49 and 0.37 ms, `fork` | no process | no process |

Starting others is equally fast with all three. The start of the shell itself is not: twice busybox's time with the changed runtime, five times with Go's own, and `sh -c` is what other programs call most. **So the commands' changed runtime is the one taken.** What it costs: where our own forms follow a pointer to nowhere, a script's shell ends with the kernel's "Segmentation fault" (a person's goes on, see below); any other fault in them, an index too large, is said in a line with the script's line, and the status is 2. And a part of the work that would wait in a second thread isn't possible, which the design above does without. What Go's own would give is threads that wait beside each other; the shell has no use for them.
`--usual` stays as a means to compare, and what it does otherwise is that runtime's doing: with Go's own, which has more threads, Ctrl-C ends the shell at once, before its program has ended; and a signal that was ignored before the shell began is not known as such. `test/shell-start` holds starting, waiting and signals against Alpine's, and tells a planted fault.

## With a person

A shell whose input and output are a terminal shows a prompt, lets a line be typed, does it, and says what has become of its jobs (`cmd/go/lispm/shell/prompt.ae`, `edit.ae`, `job.ae`).

**The line.** The keys are busybox's: the arrows, Home, End and Delete, by character or with Alt or Ctrl by word, Ctrl-A, B, D, E, F, K, L, N, P, U and W, Tab for names, Ctrl-R to look for an earlier line, and vi's orders after `set -o vi`. The earlier lines stand in the file of `HISTFILE`, each written when it is typed. The prompt and the line go to the error output. The terminal is set for the editing of one line and set back after it, in one place, which every way out passes: so a program never finds it otherwise, and nor does who started the shell.

**Jobs.** Each command is a group of processes, which has the terminal until it ends or is stopped; then the shell takes the terminal back. What a subshell or the shell's own part of a pipeline is in a script, a part of our process, can't be stopped by itself; so at a prompt, and only there, each is a new process of ours that is given the state. What stands in `{ }` or a loop is done by the shell itself, as with busybox: Ctrl-Z stops the program in it and the loop goes on.

**The end.** `exit`, Ctrl-D, `-e`, `TMOUT`, another program in its place, a signal: each gives the terminal back, its settings and the group of processes that had it. SIGHUP, SIGUSR1, SIGUSR2 and SIGALRM come to the shell first for that reason; it sets the terminal back and then ends by the signal itself.

**A fault in our own forms** is told a person in one line, `sh: a fault of the shell itself: ...`, the status is 2, and the prompt stays, the terminal and the jobs as they were. For an index too large Go gives that by itself. A pointer to nowhere is a signal, which the changed runtime doesn't take; at a prompt the shell has the kernel hand SIGSEGV, SIGBUS and SIGFPE to Go's runtime as it does SIGINT, and the runtime makes of them what it always does. That takes one variable of the runtime by its name, in `signal.ae`; a script's shell does so only while it does a command in its own process (below), and all other commands are untouched.

On a busy host the first prompt is there after 6 ms, busybox's after 3; from Enter to the next prompt it is 0.8 ms, and 3.7 with a program started between.

What differs from Alpine's on purpose: the terminal is set back also when a signal from elsewhere ends the shell while a line is typed; a name completed within quotes gets no `\`; a job's text is printed as it was typed, where busybox writes `${x}` for `$x`; and it isn't asked of the terminal where its cursor is, so after output without a line's end a line that is longer than the rest of the row is wrapped as if it had begun at the left.

## Under which name

The one program of our commands is this shell when it is called `sh`, `ash` or `lispsh`. On the disk of Claude's machine it is there as `lispsh` only (`bin/commands --install`): who wants to try it types that word, or begins a script with `#!/usr/lib/lispm/bin/lispsh`. `sh` and `ash` stay Alpine's there until ours has done a machine's work for a day.

## Our own commands in the same process

When the file that PATH gives for `sed`, `cut` or `basename` is this very program, the shell calls the command as a function and no process begins (`cmd/go/lispm/shell/within.ae`). It is done only where nobody can tell:

- for 38 commands that read, write and end: `basename` `cat` `chmod` `cksum` `cp` `cut` `date` `dirname` `expr` `grep` `egrep` `fgrep` `head` `id` `ln` `ls` `md5sum` `mkdir` `mktemp` `mv` `readlink` `realpath` `rm` `rmdir` `sed` `seq` `sha1sum` `sha256sum` `sort` `stat` `tac` `tail` `tee` `touch` `tr` `uname` `uniq` `wc`, but not `tail -f` and `tee -i`;
- not at a prompt, where a command is a job; not when a trap waits for a signal, which would end a program and not the shell; not after `ulimit`, which is for what is started; not with a variable set before the command;
- not when a word, or the directory, names something under `/dev` (but `/dev/null`), `/proc` or `/sys`, which may be another thing for another process;
- not while what other programs write has to be collected;
- `sort` and `tac`, which keep all that they read, only when it is known to be 16 MiB at most: a memory that ends is to end them alone.

Everything else, and everything that isn't ours, is a process. In a pipeline the last part is done so; an earlier one when it reads little (64 KiB, what a pipe holds) and all of it is there already: then it is done to its end and its output is handed on.

What a process would do by itself has to be done by hand: the files that a command opened are closed behind it, whatever happened; a write that nobody reads ends the command alone, with 141; what it read of its input and didn't use is given back, so that the next command begins behind it, and that holds for the command as a program as well.

**A fault in a command's own forms**, a pointer to nowhere or an index too large, ends that command alone, as the kernel ends a program: "Segmentation fault" on the error output, status 139, what it had not written yet is lost, what it had open is closed, a file it was making stays, and the script goes on. For the time of the command, and no longer, the kernel hands such a fault to Go's runtime, which makes a panic of it; `cmd/overlay` has a word for that, for the changed runtime takes no signals by itself. Which descriptors are open is asked before the command, in one question to the kernel, and after a fault whatever is new is closed. None of the 38 leaves anything else half done that the next one would meet: they start no thread and hold no lock, they put the umask back in any case, and the few tables they keep for later are put in their place only when they are whole. What can't be outlived is what Go itself gives up at: no memory, or a recursion without end. `test/shell-start --hurt` plants faults in the commands and holds the shell beside Alpine's, whose programs are killed by SIGSEGV.

What it gives, the best of three on a busy host, in milliseconds; the third column is ours with a process for each command:

| | busybox | ours, processes | ours |
|---|---|---|---|
| 1,000 times `$(basename ...)` and `$(dirname ...)` | 3,966 | 5,182 | 71 |
| 500 times `$(echo ... \| sed ...)` and `$(echo ... \| cut ...)` | 3,706 | 2,831 | 132 |
| 300 files written, copied, searched by `grep -q`, moved and removed | 1,586 | 4,051 | 164 |
| 300 times `$(cat ... \| grep ... \| wc -l)` and `$(ls ... \| head ... \| tail ...)` | 3,813 | 3,583 | 228 |
| 100 times a small usual script: a table read by `while read`, five files made by `tr` and changed by `sed -i`, then counted | 6,538 | 8,027 | 662 |

## How it is judged

`test/shell-test` has each script run by busybox's `sh` and by ours, as an ordinary user in a folder of its own in a jail that holds busybox, its C library and our program. Output, error output, status and the files left must be the same. The scripts are made by hand (`test/shell-read.ae`, only read, by `sh -n`; `test/shell-made.ae`) or drawn by the shell's own grammar (`test/shell-drawn.ae`): a few harmless programs, loops that end. Drawn ones with a piece taken out, doubled or moved are only read.
Whatever is right is also printed and read again, which must give the same forms. What differs on purpose stands in `test/shell-known.ae` with its reason; `--controls` plants faults (`test/shell-faults.ae`), and each must be told.

`test/shell-prompt` is a person: it types the sessions of `test/shell-prompt-made.ae` to both shells, each at a pseudo-terminal, and after every step the picture and the cursor's place must be the same; when ours has ended, its terminal must have the settings it was found with, and a shell around it must be able to read from it. Four planted faults must be told, and three, two nils and an index too large, must be survived.

## What is there

- **Reading and printing**: 510 scripts by hand, half of them wrong, and some 10,000 drawn ones, half of those broken: the same answers and the same words as Alpine's, but for some lines and words about wrong scripts with here-documents or with two things left open. 211 scripts of a host's own, services and programs, were read, printed and read again to the same forms, and busybox takes what was printed.
- **Running them**: expansion, arithmetic, redirections, functions, options, traps, `wait`, and all of its builtins: 263 scripts by hand, many of a dozen questions, and some 10,000 drawn ones, answered as by Alpine's, but for what `test/shell-known.ae` lists. The most frequent: `$((0 && 1/0))` leaves out its right side here, and `${x:1:1}` counts characters, not bytes.
- **Starting others, waiting, signals**: `test/shell-start`, 38 questions: what a started program finds (signals, descriptors, limits, environment), a thousand starts, and how the shell ends by Ctrl-C, SIGTERM, SIGHUP and a reader that has gone.
- **With a person**: 61 sessions of some 900 steps: keys, earlier lines, names completed, jobs stopped and continued, a shell in a shell, and 14 ways to end.
- **Thirteen planted faults** in the forms, and three in what starts a program or takes its place, are told; for the prompt see above.
- **Missing**: the word about new mail (`MAIL`).

How long usual things take, the best of three on a busy host, in milliseconds:

| | busybox | ours |
|---|---|---|
| a loop that counts to 100,000 | 293 | 287 |
| 20,000 times three words, `${w%c}` and a `case` | 270 | 228 |
| 30,000 calls of a function with a `local` | 237 | 212 |
| 50,000 lines written by `echo` to a file | 408 | 315 |
| 50,000 lines read by `while read` from a file | 1,805 | 179 |
| 5,000 times `x=$(echo "$i")` | 5,976 | 45 |
| 5,000 times `( )` | 1,802 | 34 |
| 1,000 programs, one after the other | 2,304 | 2,334 |
| 500 pipelines of two programs | 1,850 | 1,687 |
| 300 pipelines of an `echo` and two `while read` | 241 | 614 |
| the start alone, `sh -c :` | 1.0 | 2.0 |
| `sh -c /bin/true` | 2.9 | 4.2 |

Only a pipeline with two parts of the shell's own work is slower than twice: the second is a new process that starts anew.
