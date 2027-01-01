# The first of two ends the machine while the second goes round and never asks anything: it comes back by a kick alone.
# with: lib/virt.s lib/two.s
# section-start: .text=0x40200000
# smp: 2
# stdout: "end\n"
	.globl	_start
	.text
_start:	bl	v_init
	adr	x2, second
	bl	turnon
	mov	w0, #1
	bl	await
	b	finish
second:	mov	w0, #1
	bl	post
1:	b	1b
