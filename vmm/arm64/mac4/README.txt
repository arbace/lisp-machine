A fourth package for a Mac with an Apple processor: a machine for Claude Code
============================================================================

It has two commands. The first makes no connection and tries whether this Mac can hold the program in. The second you start when you like: it opens a way out to five names,
has Claude Code put into a small Linux machine by its own installer, and gives you that machine's prompt.

First: fourth.sh
----------------
1. Copy the file "mac-fourth.tar" (about SIZE MB) to the Mac, for example into the folder Downloads. It needs ROOM GB of room there, unpacked and running.
2. Open the program Terminal and type this one line (with another folder than Downloads if the file is elsewhere):

       cd ~/Downloads && tar -xf mac-fourth.tar && bash mac-fourth/fourth.sh

3. Wait. We expect one to three minutes; the longest possible test takes about twenty. Please leave the lid open meanwhile, and the Mac plugged in or charged.
4. Paste or send the whole file "fourth.txt" from the directory "mac-fourth", also after a failure:

       cat ~/Downloads/mac-fourth/fourth.txt | pbcopy

If the script says that macOS has marked the files as downloaded, it tells the two lines to type.
If Safari has already unpacked the file, type "cd ~/Downloads && xattr -dr com.apple.quarantine mac-fourth; bash mac-fourth/fourth.sh".

The Mac has to be connected to a network all the same: one test wants to know which server the Mac asks for names, and asks it nothing. The script says so first if there is none.
It installs nothing, needs no password, opens no connection to another machine and writes only into its own directory "mac-fourth". What it asks of the Mac:
- whether a machine can be given up to 63 GB of memory of which it takes only what it touches;
- whether macOS's sandbox can be put around our program: then the program may take no connection, start no other program, and connect to nothing but ports 443 and 53. To see that this holds, the
  program tries three forbidden things on the Mac itself (to take a port, to start a program that does nothing, to connect to the Mac's own port 9). Each must be "not permitted".
  Then it asks the same of an address that belongs to nobody, in a way that sends nothing, and whether a machine would also run within a stricter wall. These answers are only written down;
- whether a whole Linux runs within that wall, and what in it an ordinary user may do;
- whether every finished file is whole when the program is ended by force while it writes. The one program that is ended by force is the one that the script has started itself.
To see that macOS's command lsof would show a connection, the script makes one socket of its own, to this Mac itself, and sends nothing by it.

Second: claude.sh
-----------------
It starts only after fourth.sh has ended with "PASS: the whole test", on this Mac and with these very files. It wants 4,000 MB of free room in your home directory for the machine's disk, which at first takes some 30 MB.

       cd ~/Downloads/mac-fourth && bash claude.sh

1. It asks whether the program may connect to five names (api.anthropic.com, claude.ai, claude.com, downloads.claude.ai, platform.claude.com), port 443, and goes on when you type yes. Nobody can connect to it.
2. At its first start it fetches one small file, and tries seven things that must be refused. If one isn't, it stops.
3. It fetches the text of Claude Code's installer, shows it to you and says how much the installer will fetch, some 340 MB. It goes on when you type install.
4. Then the machine starts with its prompt, "user=> ". Type (sh "claude"). It shows an address: open it in the Mac's browser, sign in there, and paste the code back into Terminal.
   You sign in yourself; the scripts neither see nor write down what you type. Claude Code itself does, in the machine: see "Good to know".

To stop: type (halt) at the prompt. If the prompt is hidden by a program, Ctrl-X brings it. Ctrl-] ends the machine at once, like a pulled plug; the disk survives that, but the last seconds may be missing.
To start again: the same line, bash claude.sh. It asks the question again, and goes straight to the prompt.
To delete everything: type /logout in claude, end the machine, then

       cd ~/Downloads/mac-fourth && bash claude.sh delete
       cd ~/Downloads && rm -rf mac-fourth mac-fourth.tar

Good to know
------------
- What lies where: the machine's disk is the one file "claude.img" in the folder "claude-machine" in your home directory, readable by you alone. On it are your sign-in, your conversations with Claude (Claude
  Code keeps them), what was typed at a shell, and your work. Please never send that folder to anybody. If you keep backups with Time Machine, all of that is in them too, unless you leave the folder out
  in Time Machine's settings before the first backup. No script sends or deletes it, but for "bash claude.sh delete"; what a backup has of it you take away in the backup.
- That folder also has a log of the program's connections, net.log: times, names, addresses, how many bytes, never what was in them.
- claude.txt, in the directory mac-fourth, is the report that you may send: versions, counts and sizes. No name, address or token is in it, and nothing of what you typed. fourth.txt has the
  version of macOS, the processor, the number of cores, the size of the memory, the free room, and the results.
- What you type to Claude, and what it reads of the files in the machine, goes to Anthropic. It can't read the Mac's own files: the machine has none of them.
- The wall keeps the program from other machines and from starting programs. It doesn't keep it from writing files, as any program that you start may: it writes only into the folders named here.
- The list of names is held by our program; macOS's sandbox knows ports only. An address of a listed name may serve other names too, and the program looks at the name that a connection asks for before it lets a byte out.
- When the Mac changes its network (another Wi-Fi, a VPN), end the machine and start it again: it reads once where the Mac asks for names. With some VPNs and proxies the names lead to places that the program refuses.
- After the lid was closed the machine's clock is behind by that long. If a sign-in or a connection then fails, end the machine and start it again.
- If macOS asks whether Terminal may find devices in the local network, that is for the server that the Mac asks for names. Allow it, or no name is found.
- Start each command only once at a time. Closing the window ends the machine like a pulled plug, and so does anything else that ends the script: the program never goes on without it.
- fourth.txt and claude.txt are looked over by the scripts before they say that you may send them: for your account's name and the Mac's, for places on its disk, addresses and keys.
  If a script says "PLEASE DON'T SEND", send nothing but that one sentence, which has only the numbers of the lines. Nothing is wrong with the test then: when it has passed, claude.sh starts all the same.

What is in the package
----------------------
The package is meant for you alone, not for passing on as it is: for others the sources of the free programs would have to go along,
and the notices of each author: of the short licenses (MIT, BSD, X11, zlib) the directory "licences" has the general text, and for curl only where its license stands.

fourth               the monitor, ours; fourth.sh, claude.sh and words.sh are its scripts, disk-unpack puts the disk together, SHA256SUMS has the files' checksums
outside.names        the five names; the program takes this list alone
arbace.img.gz        a disk with Arbace (arbace.txt says which), ours. The licenses of what Arbace contains are in the file "arbace-LICENSE.md".
                     In Arbace's own texts stand names of directories of the computer that built it; they are no secret
claude.gz, .list     the machine's disk: files of 27 packages of Alpine Linux (busybox, bash, git, curl, certificates, and what they need), and our own scripts. Claude Code is not on it.
                     packages.txt names each package, its version, its license, and where its sources are; the texts of the licenses are in the directory "licences"
claude.cpio          the small file system from which the machine starts: busybox and musl, of the same packages, our script, and nine modules of the Linux kernel
tree                 a small program of ours that looks at a machine's memory
session, expected    what is typed at the machine's prompt, and what it is to answer
Image                the Linux kernel, not ours: Linux 7.3.11, built by us without a change of our own in its sources; the modules are of the same build,
                     and only what a debugger wants was taken out of them.
                     Kernel and modules are free software and come without any warranty.
                     Their license is the GNU General Public License, version 2: the directory "kernel" holds the text (GPL-2.0, and COPYING),
                     the configuration that we built them with (config) and the changes that Alpine Linux makes to the sources (*.patch).
                     The sources: https://cdn.kernel.org/pub/linux/kernel/v7.x/linux-7.3.11.tar.xz
                     (SHA-256 8113b22d40f3b971283e134e5c666b3ad7f3874d9c1e9bbc0356ca3ff6cfc65e), then the changes in "kernel".
                     The changes, and what the configuration was made from, are from https://gitlab.alpinelinux.org/alpine/aports,
                     directory main/linux-lts, commit b7f209a994e2100d5d28be1281808fe03608c1e7.
