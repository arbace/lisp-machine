# The first program of a Linux without anything else: a word on the console, a second's sleep, a word, power off.
# It ends by the power off of whatever kernel it runs on, so it does nothing at all but in this monitor's guest (lib/ours.s).
# with: lib/ours.s
# stdout: "init: here\n"
# stdout: "init: slept\n"
	.globl	_start
	.text
_start:	bl	ours
	mov	x0, #1
	adr	x1, 1f
	mov	x2, #11
	mov	x8, #64				// write
	svc	#0
	adr	x0, 3f
	mov	x1, #0
	mov	x8, #101			// nanosleep
	svc	#0
	mov	x0, #1
	adr	x1, 2f
	mov	x2, #12
	mov	x8, #64
	svc	#0
	movz	x0, #0xdead			// reboot, its two numbers and POWER_OFF
	movk	x0, #0xfee1, lsl #16
	movz	x1, #0x1969
	movk	x1, #0x2812, lsl #16
	movz	x2, #0xfedc
	movk	x2, #0x4321, lsl #16
	mov	x3, #0
	mov	x8, #142
	svc	#0
	brk	#1
1:	.ascii	"init: here\n"
2:	.ascii	"init: slept\n"
	.balign	8
3:	.quad	1, 0
