# The first program of a Linux that looks at what its random source began with: whether random bytes are to be had at once, without waiting; whether the
# tree that the kernel shows still names a seed (and names the command line, so that it is the tree); and the tree's bytes, as the kernel got them, in hexadecimal.
# run: --linux by TestChanceLinux
	.globl	_start
	.text
_start:	sub	sp, sp, #0x20000
	mov	x19, sp
	mov	x0, x19
	mov	x1, #32
	mov	x2, #1				// GRND_NONBLOCK
	mov	x8, #278			// getrandom
	svc	#0
	cmp	x0, #32
	adr	x1, ready
	adr	x2, waits
	csel	x1, x1, x2, eq
	bl	line
	mov	x0, #-100			// AT_FDCWD
	adr	x1, sys
	mov	x2, #0755
	mov	x8, #34				// mkdirat
	svc	#0
	adr	x0, sysfs
	adr	x1, sys
	adr	x2, sysfs
	mov	x3, #0
	mov	x4, #0
	mov	x8, #40				// mount
	svc	#0
	adr	x1, args
	bl	open
	adr	x1, hasargs
	adr	x2, noargs
	csel	x1, x1, x2, pl
	bl	line
	adr	x1, seed
	bl	open
	adr	x1, hasseed
	adr	x2, noseed
	csel	x1, x1, x2, pl
	bl	line
	adr	x1, blob
	bl	open
	mov	x20, x0
	mov	x21, x19			// where the next bytes go
1:	mov	x0, x20
	mov	x1, x21
	mov	x2, #0x1000
	mov	x8, #63				// read
	svc	#0
	cmp	x0, #0
	b.le	2f
	add	x21, x21, x0
	add	x1, x19, #0x8000
	cmp	x21, x1
	b.lo	1b
2:	add	x22, x19, #0x10000		// the digits
	mov	x23, x22
	mov	x24, x19
3:	cmp	x24, x21
	b.eq	4f
	ldrb	w0, [x24], #1
	lsr	w1, w0, #4
	bl	digit
	and	w1, w0, #15
	bl	digit
	b	3b
4:	mov	w1, #10
	strb	w1, [x23], #1
	mov	x0, #1
	adr	x1, tree
	mov	x2, #6
	mov	x8, #64				// write
	svc	#0
5:	mov	x0, #1
	mov	x1, x22
	sub	x2, x23, x22
	svc	#0
	cmp	x0, #0
	b.le	6f
	add	x22, x22, x0
	cmp	x22, x23
	b.lo	5b
6:	movz	x0, #0xdead			// reboot, its two numbers and POWER_OFF
	movk	x0, #0xfee1, lsl #16
	movz	x1, #0x1969
	movk	x1, #0x2812, lsl #16
	movz	x2, #0xfedc
	movk	x2, #0x4321, lsl #16
	mov	x3, #0
	mov	x8, #142
	svc	#0
	brk	#1

	// digit: w1's, at x23
digit:	cmp	w1, #10
	add	w1, w1, #48
	b.lo	1f
	add	w1, w1, #39
1:	strb	w1, [x23], #1
	ret
	// open: the file named at x1, to read; its number, the flags as of it against 0
open:	mov	x0, #-100
	mov	x2, #0
	mov	x3, #0
	mov	x8, #56				// openat
	svc	#0
	cmp	x0, #0
	ret
	// line: the string at x1, up to its 0
line:	mov	x2, #0
1:	ldrb	w3, [x1, x2]
	add	x2, x2, #1
	cbnz	w3, 1b
	sub	x2, x2, #1
	mov	x0, #1
	mov	x8, #64
	svc	#0
	ret
ready:	.asciz	"chance: at once\n"
waits:	.asciz	"chance: not yet\n"
hasargs: .asciz	"tree: a command line\n"
noargs:	.asciz	"tree: no command line\n"
hasseed: .asciz	"tree: a seed\n"
noseed:	.asciz	"tree: no seed\n"
tree:	.ascii	"tree: "
sys:	.asciz	"/sys"
sysfs:	.asciz	"sysfs"
args:	.asciz	"/sys/firmware/devicetree/base/chosen/bootargs"
seed:	.asciz	"/sys/firmware/devicetree/base/chosen/rng-seed"
blob:	.asciz	"/sys/firmware/fdt"
