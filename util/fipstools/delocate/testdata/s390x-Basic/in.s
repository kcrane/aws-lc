.text
.globl foo
.type foo, @function
foo:
.Ltmp0:
	larl %r5, .L286
	ng %r1, .L287-.L286(%r5)
	brasl %r14, memcpy@PLT
	lgrl %r1, OPENSSL_cleanse@GOTENT
	br %r14

.section .rodata
.L286:
.L287:
	.quad 0xf000f000f000f000
