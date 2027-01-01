# wfi by the clock: five sleeps of a hundredth of a second each, ended by the virtual timer's interrupt; each is at least as long as was asked.
# with: lib/virt.s
# section-start: .text=0x40200000
# stdout: "slept 0000000000000005\n"
# stdout: "end\n"
	.globl	_start
	.text
_start:	bl	v_init
	mov	x25, #0x08000000
	add	x26, x25, #0x10000
	mov	w0, #1
	str	w0, [x25]
	str	w0, [x26]
	mov	w0, #0xf0
	str	w0, [x26, #4]
	mov	w0, #0x08000000			// 27
	str	w0, [x25, #0x100]
	adr	x0, rung
	adr	x1, hook
	str	x0, [x1]
	mrs	x22, cntfrq_el0
	mov	x0, #100
	udiv	x22, x22, x0
	mov	x20, #0				// how many came
	mov	x23, #0				// how many were long enough
	mov	x24, #5
	msr	daifclr, #2
1:	mrs	x21, cntvct_el0
	msr	cntv_tval_el0, x22
	mov	x0, #1
	msr	cntv_ctl_el0, x0
	isb
	mov	x19, x20
2:	msr	daifset, #2			// asked with interrupts off, as a kernel does
	cmp	x19, x20
	b.ne	3f
	wfi
	msr	daifclr, #2
	isb
	b	2b
3:	msr	daifclr, #2
	mrs	x0, cntvct_el0
	sub	x0, x0, x21
	cmp	x0, x22
	cinc	x23, x23, hs
	subs	x24, x24, #1
	b.ne	1b
	adr	x0, 9f
	bl	say
	mov	x0, x23
	bl	hex
	bl	nl
	b	finish
9:	.asciz	"slept"
	.balign	4
rung:	ldr	w9, [x26, #0xc]
	msr	cntv_ctl_el0, xzr
	isb
	add	x20, x20, #1
	str	w9, [x26, #0x10]
	ret
