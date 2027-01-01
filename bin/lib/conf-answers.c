/* What stands in the place of the C library's popen and pclose in the kernel's own program conf, as bin/lib/conf.ae builds it. conf asks a shell some hundred questions, whether the
 * compiler takes an option, what the assembler is called; a shell would start gcc, as and ld for them. Here nothing is started: the answers are read from the file CONF_ANSWERS,
 * a line each, `KEY TAB ANSWER TAB ...`, KEY the number that `key` makes of the question. A question without an answer ends the program with status 9, the question said after a
 * mark, so that bin/lib/conf.ae can name it. The place of the kernel's sources, $srctree, is left out of a question: it is another one on each machine.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static char question[8192], line[8192];

/* The question with $srctree's value written as @. */
static void take(const char *command)
{
	const char *tree = getenv("srctree");
	size_t n = tree ? strlen(tree) : 0, at = 0;

	while (*command) {
		if (at + 1 == sizeof question) {
			fputs("conf: a question that is too long\n", stderr);
			exit(1);
		}
		if (n && !strncmp(command, tree, n)) {
			question[at++] = '@';
			command += n;
		} else
			question[at++] = *command++;
	}
	question[at] = 0;
}

/* FNV-1a of 64 bits. */
static unsigned long long key(const char *s)
{
	unsigned long long h = 0xcbf29ce484222325ull;

	while (*s)
		h = (h ^ (unsigned char) *s++) * 0x100000001b3ull;
	return h;
}

FILE *popen(const char *command, const char *mode)
{
	const char *place = getenv("CONF_ANSWERS");
	FILE *answers = place ? fopen(place, "r") : NULL;
	char wanted[24], *end;
	int ends[2];

	(void) mode;
	if (!answers) {
		fputs("conf: no file CONF_ANSWERS\n", stderr);
		exit(1);
	}
	take(command);
	snprintf(wanted, sizeof wanted, "%016llx\t", key(question));
	while (fgets(line, sizeof line, answers)) {
		if (strncmp(line, wanted, 17))
			continue;
		fclose(answers);
		end = line + 17 + strcspn(line + 17, "\t\n");
		if (pipe(ends) || write(ends[1], line + 17, end - line - 17) != end - line - 17)
			return NULL;
		close(ends[1]);
		return fdopen(ends[0], "r");
	}
	fprintf(stderr, "conf: a question without an answer: %.16s: %s\n", wanted, question);
	exit(9);
}

int pclose(FILE *answer)
{
	return fclose(answer);
}
