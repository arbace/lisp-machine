# A guest that waits for the interrupt 40, which only somebody outside can raise: asleep, with nothing else that could wake it. It says who came.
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
	isb
1:	msr	daifset, #2			// masked from the look at x20 to the wfi, which a masked interrupt ends too: none comes between
	cbnz	x20, 2f
	wfi
	msr	daifclr, #2			// taken here
	isb
	b	1b
2:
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
