/* The answers of the C library's own regcomp and regexec, for test/regex-test: regex-oracle CASES reads records that end in byte 30, their parts apart by byte 31: letters (E extended, i any case, N newline ends a line, B not at a
   line's beginning, C the C locale), pattern, text; a line for each: the error's words, or how many groups and where each is. regex-oracle CASES classes: every character with its classes and cases. A search
   that takes a second is given up. */
#include <locale.h>
#include <regex.h>
#include <setjmp.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <wctype.h>
static sigjmp_buf late;
static void ring(int s) { siglongjmp(late, 1); }
int main(int n, char **v) {
  static const char *names[] = {"alnum", "alpha", "blank", "cntrl", "digit", "graph", "lower", "print", "punct", "space", "upper", "xdigit"};
  setlocale(LC_ALL, "C.UTF-8");
  if (n > 2) {
    for (int c = 0; c <= 0x10ffff; c++) {
      int m = 0;
      for (int k = 0; k < 12; k++) m |= !!iswctype(c, wctype(names[k])) << k;
      if (m || towupper(c) != c || towlower(c) != c) printf("%x %x %x %x\n", c, m, towupper(c), towlower(c));
    }
    return 0;
  }
  FILE *f = fopen(v[1], "r");
  fseek(f, 0, SEEK_END);
  long size = ftell(f);
  rewind(f);
  char *s = malloc(size + 1), *end = s + size;
  if (fread(s, 1, size, f) != size) return 1;
  *end = 0;
  int bytes = 0;
  signal(SIGALRM, ring);
  while (s < end) {
    char *flags = s, *pattern = strchr(s, 31) + 1, *text = strchr(pattern, 31) + 1, *stop = strchr(text, 30), why[200];
    pattern[-1] = text[-1] = *stop = 0;
    s = stop + 1;
    if (!!strchr(flags, 'C') != bytes) setlocale(LC_ALL, (bytes = !bytes) ? "C" : "C.UTF-8");
    regex_t r;
    regmatch_t at[10];
    int e = regcomp(&r, pattern, (strchr(flags, 'E') ? REG_EXTENDED : 0) | (strchr(flags, 'i') ? REG_ICASE : 0) | (strchr(flags, 'N') ? REG_NEWLINE : 0));
    if (e) {
      regerror(e, &r, why, sizeof why);
      puts(why);
      continue;
    }
    printf("%zu", r.re_nsub);
    if (sigsetjmp(late, 1)) {
      puts(" too long");
      continue;
    }
    alarm(1);
    e = regexec(&r, text, 10, at, strchr(flags, 'B') ? REG_NOTBOL : 0);
    alarm(0);
    if (e) regerror(e, &r, why, sizeof why), printf(" %s", e == REG_NOMATCH ? "no" : why);
    else for (int i = 0; i < 10; i++) if (at[i].rm_so >= 0) printf(" %d:%d-%d", i, (int)at[i].rm_so, (int)at[i].rm_eo);
    putchar('\n');
    regfree(&r);
  }
  return 0;
}
