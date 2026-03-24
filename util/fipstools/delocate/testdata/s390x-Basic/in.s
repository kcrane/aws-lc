.text
.globl foo
.type foo, @function
foo:
.Ltmp0:
	larl %r5, .L286
	ng %r1, .L287-.L286(%r5)
	brasl %r14, memcpy@PLT
	lgrl %r1, OPENSSL_cleanse@GOTENT
	lgrl %r2, free@GOT
	clgrl %r2, free@GOT
	larl %r3, free@GOT
	lgrl %r4, bar@GOT
	larl %r5, bar@GOT
	lgrl %r0, bar@GOT
	clgrl %r0, bar@GOT
	br %r14

.globl bar
.type bar, @function
bar:
	br %r14

.globl chooser
.type chooser, @function
chooser:
	larl %r2, bar@GOT
	lgrl %r1, baz@GOT
	locge %r1, 0(%r2)
	br %r1

.globl baz
.type baz, @function
baz:
	br %r14

.section .rodata
.L286:
.L287:
	.quad 0xf000f000f000f000
