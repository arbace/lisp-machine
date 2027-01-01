# The disk's interrupt is aimed at processor 1, which sleeps; processor 0 gives the requests, 50, and asks for nothing between them. Which interrupt came last, and how many.
# with: lib/virt.s lib/two.s
# section-start: .text=0x40200000
# smp: 2
# stdout: "came 0000000000000030 0000000000000032\n"
# stdout: "end\n"
	.globl	_start
	.text
_start:	bl	v_init
	bl	gic
	mov	x19, #0x0a000000
	movz	x20, #0x4030, lsl #16
	bl	dopen
	mov	w0, #2
	strb	w0, [x25, #0x830]
	mov	w0, #0x10000
	str	w0, [x25, #0x104]
	adr	x0, taken
	adr	x1, hook
	str	x0, [x1]
	adr	x2, second
	bl	turnon
	mov	w0, #1
	bl	await
	mov	x21, #1
1:	mov	w22, #0
	mov	x23, #1
	bl	dsend
	add	w0, w21, #1
	bl	await
	add	x21, x21, #1
	cmp	x21, #51
	b.ne	1b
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
	bl	gic
	mov	x19, #0x0a000000
	mov	x20, #0
	mov	x21, #0
2:	add	w0, w20, #1
	bl	post
	add	x21, x21, #1
	bl	till
	adr	x9, told
	stp	x24, x20, [x9]
	b	2b
taken:	ldr	w9, [x26, #0xc]			// taken first: a line that is down again is nothing to take
	and	w10, w9, #0x3ff
	cmp	w10, #1020
	b.hs	3f
	mov	w10, #1				// the device's line down
	str	w10, [x19, #0x64]
	str	w9, [x26, #0x10]
	mov	w24, w9
	add	x20, x20, #1
3:	ret
9:	.asciz	"came"
	.balign	16
told:	.quad	0, 0
