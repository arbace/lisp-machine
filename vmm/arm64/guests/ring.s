# Two processors that wake each other: an interrupt there and one back, 1000 times, each asleep until it comes. There is no timer that could hide one that isn't told.
# with: lib/virt.s lib/two.s
# section-start: .text=0x40200000
# smp: 2
# stdout: "rounds 0000000000000000 00000000000003e8\n"
# stdout: "end\n"
	.globl	_start
	.text
_start:	bl	v_init
	bl	gic
	adr	x0, came
	adr	x1, hook
	str	x0, [x1]
	mov	x20, #0
	mov	x21, #0
	mov	x22, #1000
	adr	x2, second
	bl	turnon
	mov	x23, x0
1:	ldr	w0, =0x00020001
	str	w0, [x25, #0xf00]
	add	x21, x21, #1
	bl	till
	subs	x22, x22, #1
	b.ne	1b
	adr	x0, 9f
	bl	say
	mov	x0, x23
	bl	hex
	mov	x0, x20
	bl	hex
	bl	nl
	b	finish
second:	bl	init2
	bl	gic
	mov	x20, #0
	mov	x21, #0
2:	add	x21, x21, #1
	bl	till
	ldr	w0, =0x00010002
	str	w0, [x25, #0xf00]
	b	2b
	.ltorg
9:	.asciz	"rounds"
