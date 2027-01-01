# A virtio disk of four sectors, by its registers alone (Virtual I/O Device 1.2, 4.2 and 5.2): found, a queue made, the second sector read, the third written and
# read again, a flush, the end passed; each time the interrupt 48, a level that falls when it is acknowledged. Then the second disk, of the same four sectors,
# that is only read, with the interrupt 49: read, and a write refused; and the card, its kind and its address. Translation is off, so on a processor in hardware
# the host's writes might not be seen: it is for the one in software and for the framework's stand-in.
# with: lib/virt.s
# section-start: .text=0x40200000
# run: --slots two disks, whose sectors begin with 1111, 2222, 3333 and 4444, and a card
# stdout: "device 0000000074726976 0000000000000002 0000000000000002 0000000000000080 0000000000000004\n"
# stdout: "read 0000000000000030 0000000000000001 0000000000000000 0000000000000201 0000000000002222 00000000000003ff\n"
# stdout: "written 0000000000000030 0000000000000001 0000000000000000 0000000000000001 000000000000abcd 00000000000003ff\n"
# stdout: "again 0000000000000030 0000000000000001 0000000000000000 0000000000000201 000000000000abcd 00000000000003ff\n"
# stdout: "flushed 0000000000000030 0000000000000001 0000000000000000 0000000000000001 000000000000abcd 00000000000003ff\n"
# stdout: "behind 0000000000000030 0000000000000001 0000000000000001 0000000000000001 0000000000000000 00000000000003ff\n"
# stdout: "device 0000000074726976 0000000000000002 0000000000000002 0000000000000080 0000000000000004\n"
# stdout: "read 0000000000000031 0000000000000001 0000000000000000 0000000000000201 0000000000002222 00000000000003ff\n"
# stdout: "refused 0000000000000031 0000000000000001 0000000000000001 0000000000000001 0000000000002222 00000000000003ff\n"
# stdout: "card 0000000000000001 0000000076646b02 000000000000016d\n"
# stdout: "end\n"
	.globl	_start
	.text
	// x19 the disk, x20 the queue's page, x25 the distributor, x26 the processor's interface, x28 how many requests went out
_start:	bl	v_init
	mov	x19, #0x0a000000
	movz	x20, #0x4030, lsl #16
	mov	x25, #0x08000000
	add	x26, x25, #0x10000
	mov	x28, #0
	mov	w0, #1
	str	w0, [x25]
	str	w0, [x26]
	strb	w0, [x25, #0x830]		// 48 and 49 to this processor
	strb	w0, [x25, #0x831]
	mov	w0, #0xf0
	str	w0, [x26, #4]
	mov	w0, #0x30000
	str	w0, [x25, #0x104]
	bl	open
	b	7f

	// open: x19 the disk, x20 a page of zeros for its queue: its line, and the queue made
open:	mov	x27, x30
	adr	x0, 1f
	bl	say
	ldr	w0, [x19]
	bl	hex
	ldr	w0, [x19, #4]
	bl	hex
	ldr	w0, [x19, #8]
	bl	hex
	str	wzr, [x19, #0x70]		// reset, seen, driven
	mov	w0, #1
	str	w0, [x19, #0x70]
	mov	w0, #3
	str	w0, [x19, #0x70]
	mov	w0, #1				// VERSION_1 and nothing else
	str	w0, [x19, #0x24]
	str	w0, [x19, #0x20]
	mov	w0, #0xb
	str	w0, [x19, #0x70]
	str	wzr, [x19, #0x30]
	ldr	w0, [x19, #0x34]
	bl	hex
	mov	w0, #8
	str	w0, [x19, #0x38]
	str	w20, [x19, #0x80]		// the descriptors, the available ring, the used one
	str	wzr, [x19, #0x84]
	add	w0, w20, #0x100
	str	w0, [x19, #0x90]
	str	wzr, [x19, #0x94]
	add	w0, w20, #0x200
	str	w0, [x19, #0xa0]
	str	wzr, [x19, #0xa4]
	mov	w0, #1
	str	w0, [x19, #0x44]
	mov	w0, #0xf
	str	w0, [x19, #0x70]
	ldr	w0, [x19, #0x100]
	bl	hex
	bl	nl
	mov	x30, x27
	ret

7:	adr	x21, 2f
	mov	x22, #0
	mov	x23, #1
	bl	ask
	mov	w0, #0xabcd
	str	w0, [x20, #0x400]
	adr	x21, 3f
	mov	x22, #1
	mov	x23, #2
	bl	ask
	str	wzr, [x20, #0x400]
	adr	x21, 4f
	mov	x22, #0
	bl	ask
	adr	x21, 8f
	mov	x22, #4
	mov	x23, #0
	bl	ask
	mov	x22, #0
	str	wzr, [x20, #0x400]
	adr	x21, 5f
	mov	x23, #4
	bl	ask
	add	x19, x19, #0x1000		// the second
	add	x20, x20, #0x1000
	mov	x28, #0
	bl	open
	adr	x21, 2f
	mov	x23, #1
	bl	ask
	adr	x21, 9f
	mov	x22, #1
	bl	ask
	adr	x0, 10f
	bl	say
	add	x19, x19, #0x1000		// the card
	ldr	w0, [x19, #8]
	bl	hex
	ldr	w0, [x19, #0x100]
	bl	hex
	ldrh	w0, [x19, #0x104]
	bl	hex
	bl	nl
	b	finish
1:	.asciz	"device"
2:	.asciz	"read"
3:	.asciz	"written"
4:	.asciz	"again"
5:	.asciz	"behind"
8:	.asciz	"flushed"
9:	.asciz	"refused"
10:	.asciz	"card"
	.balign	4

	// ask: x21 the line's name, x22 0 to read, 1 to write or 4 to flush, x23 the sector: the header at 0x300, the data at 0x400, the status at 0x700
ask:	mov	x27, x30
	str	w22, [x20, #0x300]
	str	wzr, [x20, #0x304]
	str	x23, [x20, #0x308]
	mov	w0, #0xff
	strb	w0, [x20, #0x700]
	add	x0, x20, #0x300
	str	x0, [x20]
	mov	w0, #16
	str	w0, [x20, #8]
	movz	w0, #1
	movk	w0, #1, lsl #16			// goes on at 1, a flush at 2
	cmp	x22, #4
	b.ne	11f
	movk	w0, #2, lsl #16
11:	str	w0, [x20, #12]
	add	x0, x20, #0x400
	str	x0, [x20, #16]
	mov	w0, #512
	str	w0, [x20, #24]
	movz	w0, #1
	movk	w0, #2, lsl #16
	cbnz	x22, 6f
	orr	w0, w0, #2			// the disk writes it
6:	str	w0, [x20, #28]
	add	x0, x20, #0x700
	str	x0, [x20, #32]
	mov	w0, #1
	str	w0, [x20, #40]
	mov	w0, #2
	str	w0, [x20, #44]
	add	x28, x28, #1			// the head is 0 each time, and so is the ring
	lsl	w0, w28, #16
	dmb	sy
	str	w0, [x20, #0x100]
	dmb	sy
	str	wzr, [x19, #0x50]
	wfi					// masked, it ends all the same
	ldr	w24, [x26, #12]
	mov	x0, x21
	bl	say
	mov	x0, x24
	bl	hex
	ldr	w0, [x19, #0x60]
	bl	hex
	ldrb	w0, [x20, #0x700]
	bl	hex
	sub	w1, w28, #1
	add	x1, x20, w1, uxtw #3
	ldr	w0, [x1, #0x208]
	bl	hex
	ldr	w0, [x20, #0x400]
	bl	hex
	mov	w0, #1
	str	w0, [x19, #0x64]
	str	w24, [x26, #16]
	ldr	w0, [x26, #12]			// and nothing more
	bl	hex
	bl	nl
	mov	x30, x27
	ret
