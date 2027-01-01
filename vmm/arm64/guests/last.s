# Processor 1 writes a sector without end; when a hundred went out, processor 0 switches the machine off. That nothing reaches the disk after it, the test sees.
# with: lib/virt.s lib/two.s
# section-start: .text=0x40200000
# smp: 2
# stdout: "end\n"
	.globl	_start
	.text
_start:	bl	v_init
	bl	gic
	mov	x19, #0x0a000000
	movz	x20, #0x4030, lsl #16
	bl	dopen
	mov	x3, x27
	adr	x2, second
	bl	turnon
	mov	w0, #1
	bl	await
	b	finish
second:	mov	x27, x0
	bl	init2
	mov	x19, #0x0a000000
	mov	w28, #0
	mov	w22, #1
	mov	x23, #2
1:	bl	dsend
	cmp	w28, #100
	b.ne	1b
	mov	w0, #1
	bl	post
	b	1b
