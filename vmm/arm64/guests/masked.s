# Processor 1 works with its interrupts masked and one of them waiting; processor 0 stores to a device 5,000 times meanwhile. How often processor 1 is called out
# of its work for that, the test counts (hvf_test.ae): once is right.
# with: lib/virt.s lib/two.s
# section-start: .text=0x40200000
# smp: 2
# stdout: "came 0000000000000001\n"
# stdout: "end\n"
	.globl	_start
	.text
_start:	bl	v_init
	bl	gic
	adr	x2, second
	bl	turnon
	mov	w0, #1
	bl	await
	ldr	w0, =0x00020001
	str	w0, [x25, #0xf00]
	mov	w1, #5000
	mov	w0, #0xf0
1:	str	w0, [x26, #4]
	subs	w1, w1, #1
	b.ne	1b
	mov	w0, #2
	bl	post
	mov	w0, #3
	bl	await
	adr	x0, 9f
	bl	say
	adr	x9, told
	ldr	x0, [x9]
	bl	hex
	bl	nl
	b	finish
second:	bl	init2
	bl	gic
	mov	w0, #1
	bl	post
	mov	w0, #2
	bl	await
	ldr	w0, [x26, #0xc]
	adr	x9, told
	str	x0, [x9]
	str	w0, [x26, #0x10]
	mov	w0, #3
	bl	post
	b	.
	.ltorg
9:	.asciz	"came"
	.balign	16
told:	.quad	0
