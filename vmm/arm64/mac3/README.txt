A third test for a Mac with an Apple processor
==============================================

What to do
----------
1. Copy the file "mac-third.tar" (about SIZE MB) to the Mac, for example into the folder Downloads. It needs ROOM GB of room there, unpacked and running.
2. Open the program Terminal and type this one line (with another folder than Downloads if the file is elsewhere):

       cd ~/Downloads && tar -xf mac-third.tar && bash mac-third/third.sh

3. Wait. We expect one to three minutes; the longest possible test takes about fifteen. Please leave the lid open meanwhile, and the Mac plugged in or charged.
4. Paste or send the whole file "third.txt" from the directory "mac-third", also after a failure:

       cat ~/Downloads/mac-third/third.txt | pbcopy

If the script says that macOS has marked the files as downloaded, it tells the two lines to type.
If Safari has already unpacked the file, type "cd ~/Downloads && xattr -dr com.apple.quarantine mac-third; bash mac-third/third.sh".

Start it only once at a time. To stop it, press Ctrl-C or close the window: it then ends its own program too. In that case the machine's disk, the file "disk.img" (1 GB),
stays in the directory "mac-third" until you start the test again or delete the directory.

What the test does
------------------
It starts a Linux in a virtual machine of macOS, with Arbace as the first program, six times:
1. from a disk that lasts: it writes files and switches the machine off, starts again and finds them;
2. with a network that the program itself invents: two names, web pages, 64 megabytes, some of it by https. No connection leaves the program;
3. then it asks macOS whether a word from another thread reaches the virtual processor at any time;
4. it ends its own program by force in the middle of writing, starts the machine again and looks whether every finished file is whole;
5. it measures how long the parts of a start take.

The test installs nothing, needs no password and opens no network connection: nothing leaves the Mac, until you send third.txt yourself. It writes only into its own directory "mac-third".
The one program that it ends by force is the one it has started itself. Every step has a time limit, so the test ends by itself in every case.
The Linux machine takes up to 1 GB of memory while it runs.
If a step fails, the script goes on with the next one that still makes sense, and says at the end "FAIL: the whole test". A good test ends with "PASS: the whole test".
After a good test the largest file, the machine's disk, is deleted again. The machine's own words stay in the directory "logs"; we would ask for them only after a failure.
The file third.txt holds the version of macOS, the processor, the number of cores, the size of the memory, the free room, and the results.
The test does not write your name or the name of your Mac into it.

What is in the package
----------------------
The package is meant for you alone, not for passing on as it is: for others the kernel's sources would have to go along.

third                the monitor, ours; third.sh is its script, SHA256SUMS the files' checksums
disk.img.gz          the machine's disk: Arbace (arbace.txt says which) and the machine's start programs, all ours.
                     The licenses of what Arbace contains are in the file "arbace-LICENSE.md"
first.cpio           the small file system from which the machine starts: a start program of ours, written in Go (Go's license is in arbace-LICENSE.md too), and nine modules of
                     the Linux kernel, not ours: ext4, jbd2, mbcache, crc16, virtio_mmio, virtio_blk, failover, net_failover, virtio_net
session, expected    what is typed at the machine's prompt, and what it is to answer
Image                the Linux kernel, not ours: Linux 7.3.11, built by us without a change of our own in its sources; the modules above are of the same build,
                     and only what a debugger wants was taken out of them.
                     Kernel and modules are free software and come without any warranty.
                     Their license is the GNU General Public License, version 2: the directory "kernel" holds the text (GPL-2.0, and COPYING),
                     the configuration that we built them with (config) and the changes that Alpine Linux makes to the sources (*.patch).
                     The sources: https://cdn.kernel.org/pub/linux/kernel/v7.x/linux-7.3.11.tar.xz
                     (SHA-256 8113b22d40f3b971283e134e5c666b3ad7f3874d9c1e9bbc0356ca3ff6cfc65e), then the changes in "kernel".
                     The changes, and what the configuration was made from, are from https://gitlab.alpinelinux.org/alpine/aports,
                     directory main/linux-lts, commit b7f209a994e2100d5d28be1281808fe03608c1e7.

Afterwards
----------
Everything that the test made is in the directory "mac-third". These two lines remove it and the package (with another folder than Downloads if they are elsewhere):

       cd ~/Downloads
       rm -rf mac-third mac-third.tar

Nothing else is left of the test.
