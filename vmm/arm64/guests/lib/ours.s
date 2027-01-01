# For the programs of a Linux that would do harm on any other one: `ours` comes back only as the first process of a kernel whose command line ends in `-- vmm64-guest-one`, which
# hands that word to it. Process 1 alone is not enough, for a container's is too. Anywhere else the program ends with 77, and has asked for its own number and nothing else.
# It is a program's first instruction, with the stack as the kernel left it.
	.text
	.globl	ours
ours:	ldr	x0, [sp]			// two words: its name and ours
	cmp	x0, #2
	b.ne	1f
	ldr	x1, [sp, #16]
	ldp	x2, x3, [x1]
	adr	x4, 2f
	ldp	x5, x6, [x4]
	cmp	x2, x5
	b.ne	1f
	cmp	x3, x6
	b.ne	1f
	mov	x8, #172			// getpid
	svc	#0
	cmp	x0, #1
	b.ne	1f
	ret
1:	mov	x0, #77
	mov	x8, #93				// exit
	svc	#0
	brk	#1
	.balign	8
2:	.asciz	"vmm64-guest-one"
