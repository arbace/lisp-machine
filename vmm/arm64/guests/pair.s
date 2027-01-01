# A pair loaded from the interrupt controller: a processor in software can, one in hardware doesn't say to its monitor what was asked.
# with: lib/virt.s
# section-start: .text=0x40200000
# stdout: "before\n"
# stdout: "pair 0000000000000000 0000000000000008\n"
# stdout: "end\n"
	.globl	_start, pair
	.text
_start:	bl	v_init
	adr	x0, 8f
	bl	say
	mov	x25, #0x08000000
pair:	ldp	w21, w22, [x25]
	adr	x0, 9f
	bl	say
	mov	x0, x21
	bl	hex
	and	x0, x22, #0x1f
	bl	hex
	bl	nl
	b	finish
8:	.asciz	"before\n"
9:	.asciz	"pair"
	.balign	4
