/* The start of a program, measured: as the first program of a machine it starts /starts itself a thousand times, one after the other, each of which ends at once, and says how many nanoseconds that took;
   five times over, then it waits: who started the monitor ends it. With the word `twice` it starts two each time and counts one: the control, which has to look twice as slow. For bin/first-impression; no C library. */
static long sys(long n, long a, long b, long c, long d)
{
	register long fourth __asm__("r10") = d;
	long answer;

	__asm__ volatile("syscall" : "=a"(answer) : "a"(n), "D"(a), "S"(b), "d"(c), "r"(fourth) : "rcx", "r11", "memory");
	return answer;
}

static void say(const char *s)
{
	long n = 0;

	while (s[n])
		n++;
	sys(1, 1, (long)s, n, 0);
}

static void number(long n)
{
	char b[24];
	int i = 23;

	b[i] = 0;
	do
		b[--i] = '0' + n % 10;
	while (n /= 10);
	say(b + i);
}

static long now(void)
{
	long t[2];

	sys(228, 1, (long)t, 0, 0);	/* clock_gettime, the monotonic one */
	return t[0] * 1000000000 + t[1];
}

static char *words[] = { "/starts", "x", 0 };
static char *none[] = { 0 };

/* one program from its fork to its end */
static int start(void)
{
	int status = 0;
	long pid = sys(57, 0, 0, 0, 0);	/* fork */

	if (pid == 0) {
		sys(59, (long)words[0], (long)words, (long)none, 0);
		sys(231, 1, 0, 0, 0);
	}
	if (pid < 0 || sys(61, pid, (long)&status, 0, 0) != pid)
		return -1;
	return status;
}

void run(long *stack)
{
	long count = stack[0];
	char **given = (char **)(stack + 1);
	int round, i, twice = 0;

	if (count == 2 && given[1][0] == 'x')
		sys(231, 0, 0, 0, 0);
	if (sys(39, 0, 0, 0, 0) != 1)	/* in a guest alone */
		sys(231, 2, 0, 0, 0);
	for (i = 1; i < count; i++)
		if (given[i][0] == 't')
			twice = 1;
	say("starts: begin\n");
	for (round = 0; round < 5; round++) {
		long from = now();

		for (i = 0; i < 1000; i++)
			if (start() || (twice && start())) {
				say("starts: failed\n");
				round = 9;
				break;
			}
		if (round < 9) {
			from = now() - from;
			say("starts: ");
			number(from);
			say(" ns\n");
		}
	}
	say("starts: end\n");
	for (;;)	/* the monitor is ended from outside: this program can't end a machine */
		sys(34, 0, 0, 0, 0);
}

__asm__(".globl _start\n_start:\n\tmov %rsp, %rdi\n\tand $-16, %rsp\n\tcall run\n");
