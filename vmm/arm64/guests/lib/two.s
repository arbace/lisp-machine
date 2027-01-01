# What the guests with two processors have in common, linked by those that name it (`# with: lib/virt.s lib/two.s`). Translation stays off, so no exclusive is used:
# the two go by steps. x25 is the distributor, x26 the processor's interface, for each processor the same.
#   gic                the controller on, the software's interrupts and the virtual timer's enabled, every priority let pass; for each processor its own call
#   turnon(x2, x3)     processor 1 on, at x2 with x3 as its x0; x0 the firmware's answer
#   init2              processor 1's vectors and stack
#   post(w0)           the step reached; await(w0): until it is, without a wait for an event
#   came               a hook: the interrupt taken is kept in x24 and counted in x20
#   till               asleep until x20 is x21; behind it interrupts are masked
#   dopen(x19, x20)    the disk, the page of zeros for its queue; dsend(w22, x23): a request, 0 to read and 1 to write a sector, sent and not waited for (w28 counts)
	.text
	.globl	gic, turnon, init2, post, await, came, till, dopen, dsend
gic:	mov	x25, #0x08000000
	add	x26, x25, #0x10000
	mov	w9, #1
	str	w9, [x25]
	ldr	w9, =0x0800ffff
	str	w9, [x25, #0x100]
	mov	w9, #0xf0
	str	w9, [x26, #4]
	mov	w9, #1
	str	w9, [x26]
	ret

turnon:	mov	x0, #0x0003
	movk	x0, #0xc400, lsl #16
	mov	x1, #1
	hvc	#0
	ret

init2:	adr	x9, vectors
	msr	vbar_el1, x9
	adr	x9, stack2
	mov	sp, x9
	isb
	ret

post:	adr	x9, step
	stlr	w0, [x9]
	ret
await:	adr	x9, step
1:	ldar	w10, [x9]
	cmp	w10, w0
	b.hs	2f
	yield
	b	1b
2:	ret

came:	ldr	w9, [x26, #0xc]
	and	w10, w9, #0x3ff
	cmp	w10, #1020
	b.hs	1f
	str	w9, [x26, #0x10]
	mov	w24, w9
	add	x20, x20, #1
1:	ret

till:	msr	daifset, #2			// masked from the look to the wfi, which a masked interrupt ends too
	cmp	x20, x21
	b.hs	1f
	wfi
	msr	daifclr, #2			// taken here
	isb
	b	till
1:	ret

dopen:	str	wzr, [x19, #0x70]		// as disk.s
	mov	w0, #1
	str	w0, [x19, #0x70]
	mov	w0, #3
	str	w0, [x19, #0x70]
	mov	w0, #1
	str	w0, [x19, #0x24]
	str	w0, [x19, #0x20]
	mov	w0, #0xb
	str	w0, [x19, #0x70]
	str	wzr, [x19, #0x30]
	mov	w0, #8
	str	w0, [x19, #0x38]
	str	w20, [x19, #0x80]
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
	mov	x27, x20			// the page; x20 is free from here on
	mov	w28, #0
	ret

dsend:	str	w22, [x27, #0x300]
	str	wzr, [x27, #0x304]
	str	x23, [x27, #0x308]
	add	x0, x27, #0x300
	str	x0, [x27]
	mov	w0, #16
	str	w0, [x27, #8]
	movz	w0, #1
	movk	w0, #1, lsl #16
	str	w0, [x27, #12]
	add	x0, x27, #0x400
	str	x0, [x27, #16]
	mov	w0, #512
	str	w0, [x27, #24]
	movz	w0, #1
	movk	w0, #2, lsl #16
	cbnz	w22, 1f
	orr	w0, w0, #2
1:	str	w0, [x27, #28]
	add	x0, x27, #0x700
	str	x0, [x27, #32]
	mov	w0, #1
	str	w0, [x27, #40]
	mov	w0, #2
	str	w0, [x27, #44]
	add	w28, w28, #1
	and	w28, w28, #0xffff
	lsl	w0, w28, #16
	dmb	sy
	str	w0, [x27, #0x100]
	dmb	sy
	str	wzr, [x19, #0x50]
	ret
	.ltorg
	.balign	16
step:	.word	0
	.balign	16
	.space	4096
stack2:
