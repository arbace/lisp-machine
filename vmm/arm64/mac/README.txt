A second test for a Mac with an Apple processor
===============================================

What the test does
------------------
The program "second" asks macOS for a virtual machine with one virtual processor, as the first test did.
1. In that machine the program runs the two tiny guests of the first test once more, "hello" and "idregs".
2. Then the program puts thirteen questions to macOS's virtual processor. Each question is a few instructions.
3. At last the program starts a Linux kernel with Arbace as the only program, types nine lines at Arbace's prompt and
   switches the machine off. If that does not go as expected, the program tries three more ways, so that one run tells us enough.
The script "second.sh" prints everything that happens and keeps a copy in the file "second.txt".

The test installs nothing, needs no password and opens no network connection. The Linux in the machine has no network and no disk.
The script writes only into its own directory "mac-second".
Every step has a time limit, so the test ends by itself in every case. A good test should take about a minute; the longest possible one about twelve.
Please leave the lid open meanwhile, and the Mac plugged in or charged.
If a step fails, the script goes on with the next one.
If macOS itself ends the program by force, macOS may keep a crash report in its own log folder. We do not expect that.
macOS may check a new program in its own way before the first start. That check belongs to macOS, not to the test.

The file "mac-second.tar.gz" has about SIZE MB, the unpacked directory about 210 MB. The Linux machine takes up to 1 GB of memory while it runs.

How to run the test
-------------------
Open the program Terminal. Go to the folder that holds the file "mac-second.tar.gz". Then type three commands:

    tar -xzf mac-second.tar.gz
    cd mac-second
    bash second.sh

If the file came by a browser, by mail or by AirDrop, macOS has marked the file as "downloaded".
Then type one command more before the three. The answer "No such xattr" is fine:

    xattr -d com.apple.quarantine mac-second.tar.gz

If the file is called "mac-second.tar" there, type "mac-second.tar" in that command, and "tar -xf mac-second.tar" in place of the first one.
If Safari has already unpacked the file, these commands replace all others:

    cd ~/Downloads/mac-second
    xattr -dr com.apple.quarantine .
    bash second.sh

What you should see
-------------------
Many lines, most of them for us. The lines that begin with INFO are never a failure. During the start of Linux nothing is printed for a while.
At the end the most important lines come once more. After a good test they are:

    PASS: hello, line for line
    PASS: idregs, 20 registers
    INFO: linux: from the start to Arbace's prompt: (a time)
    INFO: linux: the sum over a million squares: (a time)
    PASS: linux, and Arbace at its prompt
    PASS: the whole test

If you like: at the prompt yourself
-----------------------------------
After a good test you can start the machine once more and type at Arbace's prompt yourself. This command is not part of the test:

    bash sit.sh

The machine ends with the keys Ctrl and ] together, or when you type (halt). Nothing that you make in the machine is kept.
The script gives the terminal back as it was. Should a terminal ever not show what you type, type these two words and Return:

    stty sane

What to send back
-----------------
Please send back the file "second.txt" from the directory "mac-second", also after a failure.
If you start the script again, the earlier file stays as "second-1.txt".
The file holds the version of macOS, the processor, the number of cores, the size of the memory and the lines above.
The test does not write your name or the name of your Mac into the file.

What is in the package
----------------------
The package is meant for you alone, not for passing on as it is: for others the kernel's sources would have to go along.

second               the monitor, ours; second.sh and sit.sh are its scripts, SHA256SUMS the files' checksums
hello, idregs        the two tiny guests, ours
init.cpio            the machine's files: Arbace and its small start program, ours.
                     It is an earlier Arbace, of 29 October.
                     The licenses of what Arbace contains are in the file "arbace-LICENSE.md"; one mail address is left out of the copy.
prompt.session       the nine lines to be typed; prompt.txt: what Arbace answers; hello.want: what hello prints
Image                the Linux kernel, not ours: Linux 7.3.11, built by us without a change of our own in its sources.
                     The kernel is free software and comes without any warranty.
                     Its license is the GNU General Public License, version 2: the directory "kernel" holds the text (GPL-2.0, and COPYING),
                     the configuration that we built it with (config) and the changes that Alpine Linux makes to the sources (*.patch).
                     Its sources: https://cdn.kernel.org/pub/linux/kernel/v7.x/linux-7.3.11.tar.xz
                     (SHA-256 8113b22d40f3b971283e134e5c666b3ad7f3874d9c1e9bbc0356ca3ff6cfc65e), then the changes in "kernel".
                     The changes, and what the configuration was made from, are from https://gitlab.alpinelinux.org/alpine/aports,
                     directory main/linux-lts, commit b7f209a994e2100d5d28be1281808fe03608c1e7.

Afterwards
----------
You can delete the directory "mac-second" and the file "mac-second.tar.gz". Nothing else is left of the test.
