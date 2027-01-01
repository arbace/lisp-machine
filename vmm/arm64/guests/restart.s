# A restart that was asked for, as Linux makes it: its last line is said, then the machine is reset (PSCI). Before that the date, by the clock of the wall (PL031).
# with: lib/virt.s
# section-start: .text=0x40200000
	.globl	_start
	.text
_start:	bl	v_init
	adr	x0, 1f
	bl	say
	mov	x1, #0x09010000
	ldr	w0, [x1]
	bl	hex
	bl	nl
	adr	x0, 2f
	bl	say
	mov	x0, #0x0009
	movk	x0, #0x8400, lsl #16		// SYSTEM_RESET
	hvc	#0
	b	.
1:	.asciz	"the date"
2:
	.ascii	"[    1.500000] reboot: Restarting system\r\n"
	.byte	0
	.balign	4
