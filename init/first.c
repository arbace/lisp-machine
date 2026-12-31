/* The first program (plan/USER.md): it mounts the disk that holds Arbace's executable alone, /dev/vdb, and becomes it, with the words the kernel was
 * given for it. /dev/vda is an ext4's when the kernel has that (it takes an ext2 as well), else an ext2's. On a kernel whose disk is a module it is in the initramfs, beside /m/1.ko and so on to /m/9.ko at most, and loads as many as there are, in that order, and mounts /dev/vda before.
 * Arbace's native back end and linker make it: no libc. */

/* A Linux system call on x86-64 with up to five arguments, for a program without a C library. The answer is rax's: from -4095 to -1 it is
   an error's number, negated. */
static long sys(long n, long a, long b, long c, long d, long e)
{
	register long fourth __asm__("r10") = d;
	register long fifth __asm__("r8") = e;
	long answer;

	__asm__ volatile("syscall"
			 : "=a"(answer)
			 : "a"(n), "D"(a), "S"(b), "d"(c), "r"(fourth), "r"(fifth)
			 : "rcx", "r11", "memory");
	return answer;
}

static void say(const char *s)
{
	long n = 0;
	while (s[n])
		n++;
	sys(1, 1, (long)s, n, 0, 0);
}

static void need(long r, const char *what)
{
	if (r >= 0)
		return;
	say("first: failed: ");
	say(what);
	say("\n");
	for (;;)
		sys(34, 0, 0, 0, 0, 0);
}

static char ko[] = "/m/1.ko";

/* the initramfs of a kernel whose disk is a module: its modules, then its disk in the initramfs's place */
static void modules(long fd)
{
	long r;

	for (;;) {
		need(sys(313, fd, (long)"", 0, 0, 0), ko);
		sys(3, fd, 0, 0, 0, 0);
		if (++ko[3] > '9' || (fd = sys(2, (long)ko, 0, 0, 0, 0)) == -2)
			break;
		need(fd, ko);
	}
	need(sys(165, (long)"dev", (long)"/dev", (long)"devtmpfs", 0, 0), "/dev");
	r = sys(165, (long)"/dev/vda", (long)"/new", (long)"ext4", 0, 0);
	if (r == -19)
		r = sys(165, (long)"/dev/vda", (long)"/new", (long)"ext2", 0, 0);
	need(r, "the disk");
	need(sys(80, (long)"/new", 0, 0, 0, 0), "/new");
	need(sys(165, (long)".", (long)"/", 0, 0x2000, 0), "the move of the root");
	need(sys(161, (long)".", 0, 0, 0, 0), "the root");
	ko[4] = 0;
	ko[3]--;
	say("first: ");
	say(ko + 3);
	say(" modules in, the disk mounted\n");
}

void first(long *sp)
{
	char **argv = (char **)(sp + 1), **envp = argv + sp[0] + 1;
	long r = sys(2, (long)ko, 0, 0, 0, 0);
	if (r >= 0)
		modules(r);
	/* the executable is on a disk of its own, only read (1), and stands at /arbace as if it were on this one (0x1000, a bind) */
	r = sys(165, (long)"dev", (long)"/dev", (long)"devtmpfs", 0, 0);
	need(r == -16 ? 0 : r, "/dev");
	need(sys(165, (long)"/dev/vdb", (long)"/exe", (long)"ext2", 1, 0), "the executable's disk");
	need(sys(165, (long)"/exe/arbace", (long)"/arbace", 0, 0x1000, 0), "/arbace");
	if (!r)
		sys(166, (long)"/dev", 0, 0, 0, 0);
	argv[0] = "/arbace";
	need(sys(59, (long)"/arbace", (long)argv, (long)envp, 0, 0), "/arbace");
}

asm(".globl _start\n_start:\n\tmovq %rsp, %rdi\n\tandq $-16, %rsp\n\tcall first\n");
