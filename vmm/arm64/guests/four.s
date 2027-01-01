# Four processors with one interrupt, which goes round: 0 to 1, 1 to 2, 2 to 3, 3 to 0, 400 times; each sleeps until it comes. In the round 200 processor 3 hands it on no more but
# switches itself off; 2 waits for that and switches it on again, and the new one hands it on. Each counts what it took: 3's count ends at its first life's.
# with: lib/virt.s lib/two.s
# section-start: .text=0x40200000
# smp: 4
# stdout: "taken 0000000000000190 0000000000000190 0000000000000190 00000000000000c8 00000000000000c8\n"
# stdout: "end\n"
	.globl	_start
	.text
	// x19 who this is, x20 what it has taken, x23 where the counts are
_start:	bl	v_init
	bl	gic
	adr	x23, counts
	adr	x0, came
	adr	x1, hook
	str	x0, [x1]
	mov	x19, #1
1:	mov	x1, x19				// 1, 2, 3, each waited for
	mov	x3, x19
	bl	begin
	mov	w0, w19
	bl	await
	add	x19, x19, #1
	cmp	x19, #4
	b.ne	1b
	mov	x19, #0
	mov	x20, #0
	mov	x21, #0
2:	bl	pass
	add	x21, x21, #1
	bl	till
	cmp	x21, #400
	b.ne	2b
	str	x20, [x23]
	adr	x0, 9f
	bl	say
	mov	x22, #0
3:	ldr	x0, [x23, x22, lsl #3]
	bl	hex
	add	x22, x22, #1
	cmp	x22, #5
	b.ne	3b
	bl	nl
	b	finish

begin:	mov	x0, #0x0003			// CPU_ON: x1 who, x3 its x0
	movk	x0, #0xc400, lsl #16
	adr	x2, other
	hvc	#0
	ret
pass:	add	w1, w19, #1			// to the next one
	and	w1, w1, #3
	mov	w0, #0x10000
	lsl	w0, w0, w1
	orr	w0, w0, #1
	str	w0, [x25, #0xf00]
	ret

other:	and	x19, x0, #3			// 4 and more: 3's second life
	lsr	x24, x0, #2
	mov	x22, x24
	adr	x9, vectors
	msr	vbar_el1, x9
	adr	x9, stacks
	add	x9, x9, x19, lsl #12
	mov	sp, x9
	isb
	adr	x23, counts
	bl	gic
	mov	x20, #0
	mov	x21, #0
	add	x28, x23, x19, lsl #3
	cbz	x22, 4f
	add	x28, x28, #8
	bl	pass				// what the first life left
	b	5f
4:	mov	w0, w19
	bl	post
5:	add	x21, x21, #1
	bl	till
	str	x20, [x28]
	cbnz	x22, 6f
	cmp	x21, #200
	b.ne	6f
	cmp	x19, #3
	b.eq	8f
	cmp	x19, #2
	b.ne	6f
	bl	pass				// 3 takes it and goes; then it is switched on again
7:	mov	x0, #0x0004			// AFFINITY_INFO
	movk	x0, #0xc400, lsl #16
	mov	x1, #3
	mov	x2, #0
	hvc	#0
	cmp	x0, #1
	b.ne	7b
	mov	x1, #3
	mov	x3, #7
	bl	begin
	b	5b
6:	bl	pass
	b	5b
8:	mov	x0, #0x0002			// CPU_OFF
	movk	x0, #0x8400, lsl #16
	hvc	#0
	b	.
	.ltorg
9:	.asciz	"taken"
	.balign	8
counts:	.quad	0, 0, 0, 0, 0
	.balign	16
	.space	4096
stacks:	.space	16384
