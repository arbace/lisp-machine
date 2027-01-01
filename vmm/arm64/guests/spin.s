# A guest that waits for the interrupt 40, which only somebody outside can raise: without a rest, without a timer and without a word to any device. It says who came.
# with: lib/virt.s
# section-start: .text=0x40200000
# stdout: "ready\n"
# stdout: "came 0000000000000028\n"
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
	mov	w0, #1
	strb	w0, [x25, #0x828]		// 40 to this processor
	mov	w0, #0x100
	str	w0, [x25, #0x104]
	adr	x0, came
	adr	x1, hook
	str	x0, [x1]
	mov	x20, #0
	adr	x0, 8f
	bl	say
	msr	daifclr, #2
1:	cbnz	x20, 2f
	b	1b
2:	msr	daifset, #2
	adr	x0, 9f
	bl	say
	mov	x0, x20
	bl	hex
	bl	nl
	b	finish
8:	.asciz	"ready\n"
9:	.asciz	"came"
	.balign	4
came:	ldr	w20, [x26, #0xc]
	mov	w9, #0x100
	str	w9, [x25, #0x184]		// not again
	str	w20, [x26, #0x10]
	ret
