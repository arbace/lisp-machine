# One counter for both: each hands the other what it has read, 1000 times there and back, and none may be smaller than the last. How many were, on each.
# with: lib/virt.s lib/two.s
# section-start: .text=0x40200000
# smp: 2
# stdout: "back 0000000000000000 0000000000000000\n"
# stdout: "end\n"
	.globl	_start
	.text
_start:	bl	v_init
	bl	gic
	adr	x2, second
	bl	turnon
	mov	w21, #0
	bl	hand
	adr	x9, told
	str	x22, [x9, #8]
	mov	w0, #2001
	bl	await
	adr	x0, 9f
	bl	say
	adr	x9, told
	ldr	x0, [x9, #8]
	bl	hex
	adr	x9, told
	ldr	x0, [x9, #16]
	bl	hex
	bl	nl
	b	finish
second:	bl	init2
	mov	w21, #1
	bl	hand
	adr	x9, told
	str	x22, [x9, #16]
	mov	w0, #2001
	bl	post
	b	.
	// hand: each second step from w21 on is this one's; x22 how often the time went back
hand:	mov	x27, x30
	mov	x22, #0
1:	mov	w0, w21
	bl	await
	adr	x9, told
	ldr	x1, [x9]
	isb
	mrs	x0, cntvct_el0
	cmp	x0, x1
	b.hs	2f
	add	x22, x22, #1
2:	str	x0, [x9]
	add	w0, w21, #1
	bl	post
	add	w21, w21, #2
	cmp	w21, #2000
	b.lo	1b
	mov	x30, x27
	ret
9:	.asciz	"back"
	.balign	16
told:	.quad	0, 0, 0
