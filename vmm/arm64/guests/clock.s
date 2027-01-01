# The clock of the wall (PL031) goes with the counter: read, two seconds slept by the virtual timer without taking its interrupt, read again. It says by how many seconds the
# clock went another way than the counter: one more, where a second began on the way, is none.
# with: lib/virt.s
# section-start: .text=0x40200000
# stdout: "apart 0000000000000000\n"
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
	mov	x24, #0x09010000
	ldr	w20, [x24]
	isb
	mrs	x22, cntvct_el0
	mrs	x0, cntfrq_el0
	lsl	x0, x0, #1
	msr	cntv_tval_el0, x0
	mov	x0, #1
	msr	cntv_ctl_el0, x0
	isb
1:	wfi					// interrupts stay off: it only wakes
	mrs	x0, cntv_ctl_el0
	tbz	x0, #2, 1b
	isb
	mrs	x23, cntvct_el0
	ldr	w21, [x24]
	msr	cntv_ctl_el0, xzr
	adr	x0, 9f
	bl	say
	mrs	x0, cntfrq_el0
	sub	x23, x23, x22
	udiv	x23, x23, x0			// 2, or more when the sleep ended late
	sub	w0, w21, w20
	sub	x0, x0, x23
	cmp	x0, #1
	csel	x0, xzr, x0, eq
	bl	hex
	bl	nl
	b	finish
9:	.asciz	"apart"
	.balign	4
