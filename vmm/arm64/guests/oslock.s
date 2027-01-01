# The OS lock and the double lock as a kernel finds and leaves them: Hypervisor.framework asks the monitor for these, a64i answers itself, and both must say the same.
# with: lib/virt.s
# section-start: .text=0x40200000
# stdout: " 0000000000000008 0000000000000000\n"
# stdout: " 000000000000000a 0000000000000001\n"
# stdout: " 0000000000000008 0000000000000000\n"
# stdout: "end\n"
	.globl	_start
	.text
_start:	bl	v_init
	mov	x20, #0
	mov	x21, #0
1:	mrs	x0, oslsr_el1
	bl	hex
	mrs	x0, osdlr_el1
	bl	hex
	bl	nl
	eor	x20, x20, #1
	msr	oslar_el1, x20
	msr	osdlr_el1, x20
	isb
	add	x21, x21, #1
	cmp	x21, #3
	b.ne	1b
	msr	oslar_el1, xzr
	msr	osdlr_el1, xzr
	b	finish
