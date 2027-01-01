# Two processors that ask at the same time for a register nobody has (-loose): what is counted for the report is one thing of both.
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
	mov	x22, #5000
1:	mrs	x0, s3_4_c13_c0_5
	subs	x22, x22, #1
	b.ne	1b
	b	finish
second:	mov	w0, #1
	bl	post
2:	mrs	x0, s3_4_c13_c0_5
	b	2b
