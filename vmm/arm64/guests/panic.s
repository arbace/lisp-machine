# A panic with panic=-1, as Linux makes it: no word of a restart is its last, and the machine is reset (PSCI). A program has said that word just before.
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
	.ascii	"reboot: Restarting system\r\n"
	.ascii	"[    1.500000] Kernel panic - not syncing: Attempted to kill init! exitcode=0x00000100\r\n"
	.ascii	"[    1.600000] Memory Limit: none\r\n"
	.byte	0
	.balign	4
