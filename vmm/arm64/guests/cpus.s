# The first program of a Linux with two processors: which are there, one switched off, and on again; then the power off. The kernel's own file system /sys does it.
# It ends by the power off of whatever kernel it runs on, so it does nothing at all but in this monitor's guest (lib/ours.s).
# with: lib/ours.s
# smp: 2
# stdout: "online: 0-1\n"
# stdout: "online: 0\n"
# stdout: "online: 0-1\n"
# stdout: "cpus: end\n"
	.globl	_start
	.text
_start:	bl	ours
	sub	sp, sp, #64
	mov	x0, #-100
	adr	x1, sys
	mov	x2, #0755
	mov	x8, #34				// mkdirat
	svc	#0
	adr	x0, kind
	adr	x1, sys
	adr	x2, kind
	mov	x3, #0
	mov	x4, #0
	mov	x8, #40				// mount
	svc	#0
	bl	online
	adr	x19, off
	bl	switch
	bl	online
	adr	x19, on
	bl	switch
	bl	online
	mov	x0, #1
	adr	x1, end
	mov	x2, #10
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
online:	mov	x0, #1
	adr	x1, word
	mov	x2, #8
	mov	x8, #64
	svc	#0
	mov	x0, #-100
	adr	x1, which
	mov	x2, #0
	mov	x3, #0
	mov	x8, #56				// openat
	svc	#0
	mov	x20, x0
	mov	x1, sp
	mov	x2, #64
	mov	x8, #63				// read
	svc	#0
	mov	x2, x0
	mov	x0, #1
	mov	x1, sp
	mov	x8, #64
	svc	#0
	mov	x0, x20
	mov	x8, #57				// close
	svc	#0
	ret
switch:	mov	x0, #-100
	adr	x1, one
	mov	x2, #1
	mov	x3, #0
	mov	x8, #56
	svc	#0
	mov	x20, x0
	mov	x1, x19
	mov	x2, #1
	mov	x8, #64
	svc	#0
	mov	x0, x20
	mov	x8, #57
	svc	#0
	ret
sys:	.asciz	"/sys"
kind:	.asciz	"sysfs"
which:	.asciz	"/sys/devices/system/cpu/online"
one:	.asciz	"/sys/devices/system/cpu/cpu1/online"
off:	.ascii	"0"
on:	.ascii	"1"
word:	.ascii	"online: "
end:	.ascii	"cpus: end\n"
