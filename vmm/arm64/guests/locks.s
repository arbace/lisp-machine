# What belongs to each processor: the OS lock, and a debug register that the monitor holds. Both write their own, then each reads it back.
# with: lib/virt.s lib/two.s
# section-start: .text=0x40200000
# smp: 2
# stdout: "first 0000000000000008 0000000000001110\n"
# stdout: "second 000000000000000a 0000000000002220\n"
# stdout: "end\n"
	.globl	_start
	.text
_start:	bl	v_init
	bl	gic
	msr	oslar_el1, xzr
	mov	x0, #0x1110
	msr	dbgbvr0_el1, x0
	adr	x2, second
	bl	turnon
	mov	w0, #1
	bl	await
	mrs	x21, oslsr_el1
	mrs	x22, dbgbvr0_el1
	adr	x0, 8f
	bl	say
	mov	x0, x21
	bl	hex
	mov	x0, x22
	bl	hex
	bl	nl
	mov	w0, #2
	bl	post
	mov	w0, #3
	bl	await
	adr	x0, 9f
	bl	say
	adr	x9, told
	ldp	x0, x1, [x9]
	bl	hex
	mov	x0, x1
	bl	hex
	bl	nl
	b	finish
second:	bl	init2
	mov	x0, #1
	msr	oslar_el1, x0
	mov	x0, #0x2220
	msr	dbgbvr0_el1, x0
	mov	w0, #1
	bl	post
	mov	w0, #2
	bl	await
	mrs	x21, oslsr_el1
	mrs	x22, dbgbvr0_el1
	adr	x9, told
	stp	x21, x22, [x9]
	mov	w0, #3
	bl	post
	b	.
8:	.asciz	"first"
9:	.asciz	"second"
	.balign	16
told:	.quad	0, 0
