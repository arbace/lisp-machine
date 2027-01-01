# Processor 1 is switched on and off 100 times. Each time it sets its vectors, its tables' size, and a timer that rings, and goes with that. At its entry nothing of it
# may be left, nor may the timer's interrupt wait: what of the vectors, TCR_EL1, CNTV_CTL_EL0 and the pending 27 was ever there, and how often x0 was the one given.
# with: lib/virt.s lib/two.s
# section-start: .text=0x40200000
# smp: 2
# stdout: "left 0000000000000000 0000000000000000 0000000000000000 0000000000000000\n"
# stdout: "on 0000000000000064\n"
# stdout: "end\n"
	.globl	_start
	.text
_start:	bl	v_init
	bl	gic
	mov	x22, #100
1:	adr	x2, second
	mov	x3, x22
	bl	turnon
	cbnz	x0, 4f
2:	mov	x0, #0x0004			// AFFINITY_INFO until it is off
	movk	x0, #0xc400, lsl #16
	mov	x1, #1
	mov	x2, #0
	hvc	#0
	cmp	x0, #1
	b.eq	3f
	yield
	b	2b
3:	adr	x9, told
	ldr	x0, [x9, #32]
	cmp	x0, x22
	b.ne	4f
	ldr	x0, [x9, #40]
	add	x0, x0, #1
	str	x0, [x9, #40]
4:	subs	x22, x22, #1
	b.ne	1b
	adr	x0, 8f
	bl	say
	adr	x21, told
	mov	x22, #4
5:	ldr	x0, [x21], #8
	bl	hex
	subs	x22, x22, #1
	b.ne	5b
	bl	nl
	adr	x0, 9f
	bl	say
	ldr	x0, [x21, #8]
	bl	hex
	bl	nl
	b	finish
second:	adr	x9, told
	str	x0, [x9, #32]
	mrs	x1, vbar_el1
	bl	left
	mrs	x1, tcr_el1
	bl	left
	mrs	x1, cntv_ctl_el0
	bl	left
	mov	x25, #0x08000000
	ldr	w1, [x25, #0x200]
	and	w1, w1, #0x08000000
	bl	left
	bl	init2
	bl	gic
	mov	x0, #0x10
	msr	tcr_el1, x0
	msr	cntv_cval_el0, xzr
	mov	x0, #1
	msr	cntv_ctl_el0, x0
	isb
6:	ldr	w0, [x25, #0x200]
	tbz	w0, #27, 6b
	mov	x0, #0x0002			// CPU_OFF
	movk	x0, #0x8400, lsl #16
	hvc	#0
	b	.
left:	ldr	x2, [x9]
	orr	x2, x2, x1
	str	x2, [x9], #8
	ret
8:	.asciz	"left"
9:	.asciz	"on"
	.balign	16
told:	.quad	0, 0, 0, 0, 0, 0
